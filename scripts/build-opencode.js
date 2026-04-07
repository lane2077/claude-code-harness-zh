#!/usr/bin/env node
/**
 * build-opencode.js
 *
 * 将 Harness 命令转换为 opencode.ai 兼容格式的脚本。
 *
 * 转换内容：
 * - 将 commands/ 复制到 opencode/commands/
 * - 从 frontmatter 中删除 description-en / description-zh
 * - 将 CLAUDE.md 生成成 AGENTS.md
 *
 * 用法：
 *   node scripts/build-opencode.js
 */

const fs = require('fs');
const path = require('path');

const ROOT_DIR = path.join(__dirname, '..');
const COMMANDS_DIR = path.join(ROOT_DIR, 'commands');
const SKILLS_DIR = path.join(ROOT_DIR, 'skills');
const OPENCODE_DIR = path.join(ROOT_DIR, 'opencode');
const OPENCODE_COMMANDS_DIR = path.join(OPENCODE_DIR, 'commands');
const OPENCODE_SKILLS_DIR = path.join(OPENCODE_DIR, 'skills');
const OPENCODE_TEMPLATES_DIR = path.join(ROOT_DIR, 'templates', 'opencode', 'commands');
const OPENCODE_PM_DIR = path.join(OPENCODE_COMMANDS_DIR, 'pm');

/**
 * 递归创建目录。
 */
function ensureDir(dir) {
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
}

/**
 * 递归清空目录。
 */
function clearDir(dir) {
  if (fs.existsSync(dir)) {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

/**
 * 解析 frontmatter。
 */
function parseFrontmatter(content) {
  const match = content.match(/^---\n([\s\S]*?)\n---\n/);
  if (!match) {
    return { frontmatter: null, body: content };
  }

  const frontmatterStr = match[1];
  const body = content.slice(match[0].length);

  const frontmatter = {};
  const lines = frontmatterStr.split('\n');
  for (const line of lines) {
    const colonIndex = line.indexOf(':');
    if (colonIndex > 0) {
      const key = line.slice(0, colonIndex).trim();
      const value = line.slice(colonIndex + 1).trim();
      frontmatter[key] = value;
    }
  }

  return { frontmatter, body };
}

/**
 * 将 frontmatter 转回字符串。
 */
function stringifyFrontmatter(frontmatter) {
  const lines = Object.entries(frontmatter)
    .map(([key, value]) => `${key}: ${value}`);
  return `---\n${lines.join('\n')}\n---\n`;
}

/**
 * 将 Harness 命令转换为 opencode 格式。
 */
function convertCommand(content) {
  const { frontmatter, body } = parseFrontmatter(content);

  if (!frontmatter) {
    // 没有 frontmatter 时直接原样返回
    return content;
  }

  // 删除 opencode 不需要的字段
  const opencodeFields = ['description-en', 'description-zh', 'name'];
  for (const field of opencodeFields) {
    delete frontmatter[field];
  }

  // 如果 frontmatter 为空
  if (Object.keys(frontmatter).length === 0) {
    return body;
  }

  return stringifyFrontmatter(frontmatter) + body;
}

/**
 * 递归处理目录中的文件。
 */
function processDirectory(srcDir, destDir) {
  ensureDir(destDir);

  const entries = fs.readdirSync(srcDir, { withFileTypes: true });
  let processedCount = 0;

  for (const entry of entries) {
    const srcPath = path.join(srcDir, entry.name);
    const destPath = path.join(destDir, entry.name);

    if (entry.isDirectory()) {
      processedCount += processDirectory(srcPath, destPath);
    } else if (entry.name.endsWith('.md')) {
      const content = fs.readFileSync(srcPath, 'utf8');
      const converted = convertCommand(content);
      fs.writeFileSync(destPath, converted);
      processedCount++;
      console.log(`  ✓ ${path.relative(ROOT_DIR, destPath)}`);
    }
  }

  return processedCount;
}

/**
 * 生成 AGENTS.md（完整复制 CLAUDE.md 内容）。
 *
 * opencode.ai 会把 AGENTS.md 当作规则文件，
 * 同时也支持把 CLAUDE.md 作为后备来源。
 * 这里直接把 CLAUDE.md 的内容原样输出为 AGENTS.md。
 */
function generateAgentsMd() {
  const claudeMdPath = path.join(ROOT_DIR, 'CLAUDE.md');

  if (!fs.existsSync(claudeMdPath)) {
    console.log(`  ⚠ CLAUDE.md not found, skipping AGENTS.md generation`);
    return;
  }

  let claudeMdContent = fs.readFileSync(claudeMdPath, 'utf8');

  // 把标题从 CLAUDE.md 转成 AGENTS.md
  // 兼容 "# CLAUDE.md" 和 "# CLAUDE.md - ..." 两种模式
  claudeMdContent = claudeMdContent.replace(
    /^# CLAUDE\.md(\s*-\s*.*)?$/m,
    (match, suffix) => `# AGENTS.md${suffix || ''}`
  );

  // 添加 opencode 兼容头
  const header = `<!-- Generated from CLAUDE.md by build-opencode.js -->
<!-- opencode.ai compatible version of Claude Code Harness -->

`;

  const agentsMd = header + claudeMdContent;

  const destPath = path.join(OPENCODE_DIR, 'AGENTS.md');
  fs.writeFileSync(destPath, agentsMd);
  console.log(`  ✓ ${path.relative(ROOT_DIR, destPath)} (from CLAUDE.md)`);
}

/**
 * 生成 opencode.json 示例文件。
 */
function generateOpencodeJson() {
  const config = {
    "$schema": "https://opencode.ai/config.json",
    "mcp": {
      "harness": {
        "type": "local",
        "enabled": true,
        "command": ["node", "./path/to/claude-code-harness/mcp-server/dist/index.js"]
      }
    }
  };

  const destPath = path.join(OPENCODE_DIR, 'opencode.json');
  fs.writeFileSync(destPath, JSON.stringify(config, null, 2));
  console.log(`  ✓ ${path.relative(ROOT_DIR, destPath)}`);
}

/**
 * 生成 README.md（如果已存在则跳过）。
 */
function generateReadme() {
  const destPath = path.join(OPENCODE_DIR, 'README.md');

  // 如果 README.md 已存在则跳过
  if (fs.existsSync(destPath)) {
    console.log(`  ⏭ ${path.relative(ROOT_DIR, destPath)} (already exists, skipped)`);
    return;
  }

  const readme = `# Harness for OpenCode

这是 Claude Code Harness 的 opencode.ai 兼容版本。

## 设置

### 1. 将命令和技能复制到你的项目中

\`\`\`bash
# 克隆 Harness
git clone https://github.com/Chachamaru127/claude-code-harness.git

# 复制 opencode 所需文件
cp -r claude-code-harness/opencode/commands/ your-project/.opencode/commands/
cp -r claude-code-harness/opencode/skills/ your-project/.claude/skills/
cp claude-code-harness/opencode/AGENTS.md your-project/AGENTS.md
\`\`\`

### 2. 设置 MCP 服务器（可选）

\`\`\`bash
# 构建 MCP 服务器
cd claude-code-harness/mcp-server
npm install
npm run build

# 复制 opencode.json 到项目中并调整路径
cp claude-code-harness/opencode/opencode.json your-project/
# 将 opencode.json 内的路径改成你的实际路径
\`\`\`

### 3. 开始使用

\`\`\`bash
cd your-project
opencode
\`\`\`

## 可用命令

| 命令 | 说明 |
|------|------|
| \`/harness-init\` | 项目初始化 |
| \`/plan-with-agent\` | 创建开发计划 |
| \`/work\` | 执行任务 |
| \`/harness-review\` | 代码评审 |

## 可用技能

opencode.ai 会自动识别 \`.claude/skills/\` 目录中的技能：

| 技能 | 说明 |
|------|------|
| \`notebookLM\` | 文档生成（NotebookLM YAML、幻灯片） |
| \`impl\` | 功能实现 |
| \`harness-review\` | 代码评审 |
| \`verify\` | 构建验证与错误恢复 |
| \`auth\` | 认证与支付（Clerk、Stripe） |
| \`deploy\` | 部署（Vercel、Netlify） |
| \`ui\` | 生成 UI 组件 |

## MCP 工具

通过 MCP 服务器可使用以下工具：

| 工具 | 说明 |
|------|------|
| \`harness_workflow_plan\` | 创建计划 |
| \`harness_workflow_work\` | 执行任务 |
| \`harness_workflow_review\` | 代码评审 |
| \`harness_session_broadcast\` | 会话间广播通知 |
| \`harness_status\` | 查看状态 |

## 限制事项

- Harness 插件系统（\`.claude-plugin/\`）无法在 opencode 中直接使用
- hooks 需要在 opencode 侧单独配置

## 相关链接

- [Claude Code Harness](https://github.com/Chachamaru127/claude-code-harness)
- [OpenCode Documentation](https://opencode.ai/docs/)
`;

  fs.writeFileSync(destPath, readme);
  console.log(`  ✓ ${path.relative(ROOT_DIR, destPath)}`);
}

/**
 * 复制技能（兼容 `.claude/skills/` 目录结构）。
 *
 * opencode.ai 会识别 `.claude/skills/<name>/SKILL.md`。
 * 这里直接复制 harness 的技能目录。
 */
function copySkills() {
  if (!fs.existsSync(SKILLS_DIR)) {
    console.log(`  ⚠ skills/ directory not found, skipping`);
    return 0;
  }

  // 清理已有的技能目录
  clearDir(OPENCODE_SKILLS_DIR);
  ensureDir(OPENCODE_SKILLS_DIR);

  const entries = fs.readdirSync(SKILLS_DIR, { withFileTypes: true });
  let copiedCount = 0;

  const skipSkills = new Set([
    'allow1',
    'breezing',
    'cc-update-review',
    'claude-codex-upstream-update',
    'zz-review-empty',
    'zz-review-escape',
  ]);

  for (const entry of entries) {
    if (!entry.isDirectory()) continue;

    const skillName = entry.name;
    const srcSkillDir = path.join(SKILLS_DIR, skillName);
    const destSkillDir = path.join(OPENCODE_SKILLS_DIR, skillName);

    // 跳过测试用、开发用或不兼容 opencode 的技能
    if (skillName.startsWith('test-') || skillName.startsWith('x-') || skipSkills.has(skillName)) {
      console.log(`  ⏭ ${skillName}/ (dev/test/unsupported skill, skipped)`);
      continue;
    }

    // 检查是否存在 SKILL.md
    const skillMdPath = path.join(srcSkillDir, 'SKILL.md');
    if (!fs.existsSync(skillMdPath)) {
      console.log(`  ⏭ ${skillName}/ (no SKILL.md, skipped)`);
      continue;
    }

    // 递归复制技能目录
    copyDirectoryRecursive(srcSkillDir, destSkillDir);
    copiedCount++;
    console.log(`  ✓ ${skillName}/`);
  }

  return copiedCount;
}

/**
 * 递归复制目录。
 */
function copyDirectoryRecursive(src, dest) {
  ensureDir(dest);

  const entries = fs.readdirSync(src, { withFileTypes: true });

  // 要排除的目录 / 文件模式
  const excludePatterns = [
    'CLAUDE.md',           // 自动生成的记忆上下文
    'node_modules',        // npm 依赖
    'coverage',            // 测试覆盖率
    '.claude',             // Claude 会话状态
  ];

  // 要排除的文件名前缀
  const excludePrefixes = [
    'IMPLEMENTATION_',     // 开发过程文档
    'TASK_',               // 任务相关文档
  ];

  for (const entry of entries) {
    const srcPath = path.join(src, entry.name);
    const destPath = path.join(dest, entry.name);

    // 完全匹配时排除
    if (excludePatterns.includes(entry.name)) {
      continue;
    }

    // 前缀匹配时排除
    if (excludePrefixes.some(prefix => entry.name.startsWith(prefix))) {
      continue;
    }

    if (entry.isDirectory()) {
      copyDirectoryRecursive(srcPath, destPath);
    } else {
      fs.copyFileSync(srcPath, destPath);
    }
  }
}

/**
 * 主流程。
 */
function main() {
  console.log('🔄 Building opencode version...\n');

  // 清理 opencode 目录
  clearDir(OPENCODE_COMMANDS_DIR);
  clearDir(OPENCODE_SKILLS_DIR);
  ensureDir(OPENCODE_DIR);

  // 转换命令（v2.17.0+ 之后 commands/ 已迁移到 Skills，因此只在存在时处理）
  console.log('📁 Converting commands:');
  let commandCount = 0;
  if (fs.existsSync(COMMANDS_DIR)) {
    const commandEntries = fs.readdirSync(COMMANDS_DIR);
    if (commandEntries.length === 0) {
      console.log('  ⏭ commands/ is empty (migrated to skills in v2.17.0+)');
    } else {
      commandCount = processDirectory(COMMANDS_DIR, OPENCODE_COMMANDS_DIR);
    }
  } else {
    console.log('  ⏭ commands/ not found (migrated to skills in v2.17.0+)');
  }

  // 转换 PM 命令（来自 templates/opencode/commands/）
  console.log('\n📁 Processing PM commands (from templates/opencode/):');
  let pmCount = 0;
  if (fs.existsSync(OPENCODE_TEMPLATES_DIR)) {
    pmCount = processDirectory(OPENCODE_TEMPLATES_DIR, OPENCODE_PM_DIR);
    console.log(`   PM Commands: ${pmCount} files`);
  } else {
    console.log('   ⚠ templates/opencode/commands/ not found, skipping PM commands');
  }

  // 复制技能
  console.log('\n📁 Copying skills:');
  const skillCount = copySkills();

  // 生成附加文件
  console.log('\n📄 Generating additional files:');
  generateAgentsMd();
  generateOpencodeJson();
  generateReadme();

  console.log(`\n✅ Done!`);
  console.log(`   Commands: ${commandCount} files`);
  console.log(`   PM Commands: ${pmCount} files`);
  console.log(`   Skills: ${skillCount} directories`);
  console.log(`   Output: ${path.relative(process.cwd(), OPENCODE_DIR)}/`);
}

main();
