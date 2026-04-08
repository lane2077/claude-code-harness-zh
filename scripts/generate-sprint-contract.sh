#!/usr/bin/env node

const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');

function usage() {
  console.error('Usage: scripts/generate-sprint-contract.sh <task-id> [plans-file] [output-file]');
  process.exit(1);
}

const taskId = process.argv[2];
if (!taskId) usage();

const repoRoot = process.cwd();
const plansFile = process.argv[3] ? path.resolve(process.argv[3]) : path.join(repoRoot, 'Plans.md');
const defaultOut = path.join(repoRoot, '.claude', 'state', 'contracts', `${taskId}.sprint-contract.json`);
const outputFile = process.argv[4] ? path.resolve(process.argv[4]) : defaultOut;

if (!fs.existsSync(plansFile)) {
  console.error(`Plans.md not found: ${plansFile}`);
  process.exit(2);
}

function parseTaskRow(markdown, targetTaskId) {
  const lines = markdown.split('\n');
  // 先把转义过的 pipe `\|` 替换成占位符，解析后再恢复
  const PIPE_PLACEHOLDER = '\x00PIPE\x00';
  const escapePipes = (s) => s.replace(/\\\|/g, PIPE_PLACEHOLDER);
  const restorePipes = (s) => s.replace(new RegExp(PIPE_PLACEHOLDER, 'g'), '|');

  // 检测表头列位置，用于更准确地拆分
  // Plans.md 预期列: | Task | 内容 | DoD | Depends | Status |
  // 根据表头分隔线 (|---|---|...) 判断物理列数
  let headerColCount = 5; // 默认值
  for (const line of lines) {
    const trimmed = line.trim();
    if (/^\|[\s-]+\|/.test(trimmed)) {
      const sepCols = trimmed.split('|').filter((c) => c.trim().length > 0);
      if (sepCols.length >= 5) headerColCount = sepCols.length;
      break;
    }
  }

  for (const line of lines) {
    const trimmed = line.trim();
    if (!trimmed.startsWith('|')) continue;
    if (/^\|[\s-]+\|/.test(trimmed)) continue; // 跳过分隔行

    // 先保护转义的 `\|`，再执行 split
    const inner = escapePipes(trimmed.replace(/^\|/, '').replace(/\|$/, ''));
    const parts = inner.split('|');
    if (parts.length < 5) continue;

    const taskId = parts[0].trim();
    if (taskId !== targetTaskId) continue;

    // 最右侧 2 列（depends、status）固定，通常是不含 `|` 的短值。
    const status = parts[parts.length - 1].trim();
    const depends = parts[parts.length - 2].trim();

    // 将剩余的 parts[1..n-3] 拆成 title 和 dod。
    // 根据表头列数判断中间列数量（title + dod = headerColCount - 3）
    const middleParts = parts.slice(1, parts.length - 2);
    const expectedMiddle = headerColCount - 3; // title + dod 的列数（通常是 2）

    let title, dod;
    if (expectedMiddle <= 1 || middleParts.length <= 1) {
      // 列数不足，或没有多余的 `|` → 直接简单拆分
      title = middleParts[0] ? middleParts[0].trim() : '';
      dod = '';
    } else {
      // 将 middleParts 拆分：前半 = title，后半 = dod
      // 但在正规表格里，title / dod 之间理论上只会有一个 `|`
      // 多出来的 `|` 全部归到 title 一侧（title 更容易包含 `|`）
      // dod 固定为最后 1 个单元格
      dod = middleParts[middleParts.length - 1].trim();
      title = middleParts.slice(0, middleParts.length - 1).join('|').trim();
    }
    return {
      taskId: restorePipes(taskId),
      title: restorePipes(title),
      dod: restorePipes(dod),
      depends: restorePipes(depends),
      status: restorePipes(status),
    };
  }
  return null;
}

function toList(value) {
  if (!value || value === '-') return [];
  return value.split(',').map((item) => item.trim()).filter(Boolean);
}

function detectProfile(task) {
  const text = `${task.title} ${task.dod}`.toLowerCase();
  if (/(browser|chrome|playwright|\bui\b|layout|responsive|截图|画面|web 应用|web应用)/.test(text)) {
    return 'browser';
  }
  if (/(runtime|typecheck|lint|test|api|probe|integration|e2e|验证命令)/.test(text)) {
    return 'runtime';
  }
  return 'static';
}

function detectBrowserMode(task) {
  const text = `${task.title} ${task.dod}`.toLowerCase();
  if (/(browser_mode\s*:\s*exploratory|\bexploratory\b|探索模式|探索式)/.test(text)) {
    return 'exploratory';
  }
  if (/(browser_mode\s*:\s*scripted|\bscripted\b|固定流程|预设式)/.test(text)) {
    return 'scripted';
  }
  return 'scripted';
}

function detectRiskFlags(task) {
  const text = `${task.title} ${task.dod}`.toLowerCase();
  const flags = [];
  if (/\[needs-spike\]/.test(task.title) || /\[needs-spike\]/.test(task.dod)) flags.push('needs-spike');
  if (/(security|auth|permission|secret|guardrail|安全|权限)/.test(text)) flags.push('security-sensitive');
  if (/(migration|schema|state|resume|session|artifact|迁移|会话|恢复)/.test(text)) flags.push('state-migration');
  if (/(browser|ui|layout|responsive|playwright|chrome|画面|布局)/.test(text)) flags.push('ux-regression');
  return [...new Set(flags)];
}

function hasCommand(command) {
  const result = spawnSync('bash', ['-lc', `command -v ${JSON.stringify(command)} >/dev/null 2>&1`], {
    stdio: 'ignore',
  });
  return result.status === 0;
}

function hasPlaywrightBasis(root) {
  if (process.env.HARNESS_BROWSER_REVIEW_DISABLE_PLAYWRIGHT) {
    return false;
  }
  const packageJsonPath = path.join(root, 'package.json');
  if (fs.existsSync(packageJsonPath)) {
    try {
      const pkg = JSON.parse(fs.readFileSync(packageJsonPath, 'utf8'));
      const scripts = pkg.scripts || {};
      const deps = { ...(pkg.dependencies || {}), ...(pkg.devDependencies || {}) };
      if (scripts['test:e2e'] || deps.playwright || deps['@playwright/test']) {
        return true;
      }
    } catch {
      // ignore parse failures here; runtime command generation reports them separately
    }
  }

  // 不依赖全局 CLI（`command -v playwright`）。
  // 仅根据 repo 内信息（package.json 的依赖）判断。
  return false;
}

function hasAgentBrowser() {
  if (process.env.HARNESS_BROWSER_REVIEW_DISABLE_AGENT_BROWSER) {
    return false;
  }
  // 不依赖全局 CLI（避免因环境差异导致 contract 变化）
  // agent-browser 在执行 generate-browser-review-artifact.sh 时再检测
  return false;
}

function detectExplicitBrowserRoute(task) {
  const text = `${task.title}\n${task.dod}`;
  const match = text.match(/(?:browser_)?route\s*:\s*(playwright|agent-browser|chrome-devtools)/i);
  return match ? match[1].toLowerCase() : null;
}

function detectBrowserRoute(task, root, browserMode) {
  // 仅当任务中显式指定 route 时，才写入 contract。
  // 否则返回 null，由 generate-browser-review-artifact.sh
  // 在运行时根据环境决定 route（消除 contract 的环境依赖）。
  const explicitRoute = detectExplicitBrowserRoute(task);
  if (explicitRoute) {
    return explicitRoute;
  }

  // exploratory 模式会在运行时优先用 agent-browser 解决，因此不写死
  if (browserMode === 'exploratory') return null;

  // scripted 模式下，把 repo-based 检测结果写入 contract
  // （package.json 中的依赖不依赖环境 → deterministic）
  if (hasPlaywrightBasis(root)) return 'playwright';

  // 如果仍无法确定，则返回 null（在生成 artifact 时按运行环境解决）
  return null;
}

function pickRuntimeCommands(root) {
  const commands = [];
  const packageJsonPath = path.join(root, 'package.json');
  if (fs.existsSync(packageJsonPath)) {
    try {
      const pkg = JSON.parse(fs.readFileSync(packageJsonPath, 'utf8'));
      const scripts = pkg.scripts || {};
      // 通过 CI=true 抑制 watch mode（兼容 Jest / Vitest）
      if (scripts.test) commands.push({ label: 'package-test', command: 'CI=true npm test' });
      if (scripts.lint) commands.push({ label: 'package-lint', command: 'npm run lint' });
      if (scripts.typecheck) commands.push({ label: 'package-typecheck', command: 'npm run typecheck' });
      if (scripts['test:e2e']) commands.push({ label: 'package-e2e', command: 'npm run test:e2e' });
    } catch (error) {
      // 解析失败时显式 exit 1（避免绕过 runtime gate）
      commands.push({ label: 'package-parse-error', command: `echo "ERROR: package.json parse failed: ${error.message.replace(/"/g, '\\"')}" >&2; exit 1` });
    }
  }

  const fallbackChecks = [
    { marker: 'pnpm-lock.yaml', label: 'pnpm-test', command: 'pnpm test' },
    { marker: 'bun.lock', label: 'bun-test', command: 'bun test' },
    { marker: 'go.mod', label: 'go-test', command: 'go test ./...' },
    { marker: 'Cargo.toml', label: 'cargo-test', command: 'cargo test' },
  ];

  for (const check of fallbackChecks) {
    if (commands.length > 0) break;
    if (fs.existsSync(path.join(root, check.marker))) {
      commands.push({ label: check.label, command: check.command });
    }
  }

  // shell-repo 回退：即便没有 package.json，只要有 validate-plugin.sh / check-consistency.sh 也可以使用
  if (commands.length === 0) {
    const shellFallbacks = [
      { path: 'tests/validate-plugin.sh', label: 'validate-plugin', command: './tests/validate-plugin.sh' },
      { path: 'scripts/ci/check-consistency.sh', label: 'check-consistency', command: './scripts/ci/check-consistency.sh' },
    ];
    for (const fb of shellFallbacks) {
      if (fs.existsSync(path.join(root, fb.path))) {
        commands.push({ label: fb.label, command: fb.command });
      }
    }
  }

  return commands;
}

const markdown = fs.readFileSync(plansFile, 'utf8');
const row = parseTaskRow(markdown, taskId);
if (!row) {
  console.error(`Task row not found in Plans.md: ${taskId}`);
  process.exit(3);
}

const reviewerProfile = detectProfile(row);
const browserMode = reviewerProfile === 'browser' ? detectBrowserMode(row) : null;
const browserRoute = reviewerProfile === 'browser' ? detectBrowserRoute(row, repoRoot, browserMode) : null;
const runtimeValidation = reviewerProfile === 'runtime' ? pickRuntimeCommands(repoRoot) : [];
const riskFlags = detectRiskFlags(row);

const contract = {
  schema_version: 'sprint-contract.v1',
  generated_at: new Date().toISOString(),
  source: {
    plans_file: path.relative(repoRoot, plansFile) || 'Plans.md',
    task_id: row.taskId,
  },
  task: {
    id: row.taskId,
    title: row.title,
    definition_of_done: row.dod,
    depends_on: toList(row.depends),
    status_at_generation: row.status,
  },
  contract: {
    checks: [
      {
        id: 'dod-primary',
        source: 'Plans.md.DoD',
        description: row.dod,
      },
    ],
    non_goals: [],
    runtime_validation: runtimeValidation,
    browser_validation: reviewerProfile === 'browser'
      ? [
          {
            id: 'browser-smoke',
            description: row.dod,
            required_artifacts: browserMode === 'exploratory'
              ? ['snapshot', 'ui-flow-log']
              : ['trace', 'screenshot', 'ui-flow-log'],
          },
        ]
      : [],
    risk_flags: riskFlags,
  },
  review: {
    status: 'draft',
    reviewer_profile: reviewerProfile,
    browser_mode: browserMode,
    route: browserRoute,
    reviewer_notes: [],
    approved_at: null,
    gaps: [],
    followups: [],
  },
};

fs.mkdirSync(path.dirname(outputFile), { recursive: true });
fs.writeFileSync(outputFile, `${JSON.stringify(contract, null, 2)}\n`);
console.log(outputFile);
