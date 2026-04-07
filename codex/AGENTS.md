<!-- Generated from CLAUDE.md by build-opencode.js -->
<!-- codex compatible version of Claude Code Harness -->

# AGENTS.md - Codex Harness 开发指南

本文件说明 Codex CLI 在这个仓库中工作时应遵循的规则。

## 项目概览

**Harness** 是一套帮助 Codex CLI 按“Plan → Work → Review”流程运作的指南。

**特殊之处**：这个项目本身会使用 Harness 来改进 Harness，属于自引用结构。

## Codex CLI 前提

- Codex 会读取 `${CODEX_HOME:-~/.codex}/skills/<skill-name>/SKILL.md`（用户级）以及 `.codex/skills/...`（项目覆盖），并通过 `$skill-name` 显式调用
- Codex 会优先读取 `AGENTS.override.md`，其次读取 `AGENTS.md`，必要时再读取配置中的 fallback 名称
- 由于 Hooks 目前未支持，临时防护通过 `.codex/rules/*.rules` 中的 `prefix_rule()` 实现

## 开发规则

### Commit Message

[Conventional Commits](https://www.conventionalcommits.org/) 规范：

- `feat:` - 新功能
- `fix:` - Bug 修复
- `docs:` - 文档变更
- `refactor:` - 重构
- `test:` - 测试新增 / 更新
- `chore:` - 维护性修改

### 版本管理

版本以 `VERSION` 作为单一事实来源。
常规功能新增、文档更新、CI 修复不应修改 `VERSION` 和 `.claude-plugin/plugin.json`。
变更记录写入 `CHANGELOG.md` 的 `[Unreleased]`，只有正式发版时才使用 `./scripts/sync-version.sh bump`。

### CHANGELOG 记录规则（必需）

**遵循 [Keep a Changelog](https://keepachangelog.com/ja/1.0.0/) 格式**

每个版本条目使用以下分区：

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- 新功能

### Changed
- 现有功能变更

### Deprecated
- 即将废弃的功能

### Removed
- 已移除的功能

### Fixed
- Bug 修复

### Security
- 安全相关修复

#### Before/After（仅在重大变更时）

| Before | After |
|--------|-------|
| 变更前状态 | 变更后状态 |
```

**分区使用方式**：

| 分区 | 适用场景 |
|------------|----------|
| Added | 新增全新功能时 |
| Changed | 修改现有功能行为或体验时 |
| Deprecated | 宣告未来将移除的功能时 |
| Removed | 删除功能或命令时 |
| Fixed | 修复 Bug 或缺陷时 |
| Security | 处理安全相关修复时 |

**Before/After 表格**：只在体验变化很大的场景下使用，例如命令废弃 / 合并、工作流变更、破坏性修改。小修可以省略。

**版本比较链接**：在 `CHANGELOG.md` 末尾添加 `[X.Y.Z]: https://github.com/.../compare/vPREV...vX.Y.Z` 形式的链接

### 代码风格

- 使用清晰且有说明性的命名
- 为复杂逻辑补充注释
- 命令 / agent / skill 保持单一职责

## 仓库结构

```
claude-code-harness/
├── codex/              # Codex CLI 分发产物
├── commands/           # 面向 Claude Code 的命令
├── agents/             # 子 agent 定义（可通过 Task tool 并行启动）
├── skills/             # agent 技能
├── scripts/            # Shell 脚本（防护 / 自动化）
├── templates/          # 模板文件
├── docs/               # 文档
└── tests/              # 校验脚本
```

## 技能使用（重要）

### 技能评估流程

> 💡 对于重任务（并行评审、CI 修复循环），技能会通过 Task tool 并行启动 `agents/` 下的子 agent。

**开始工作前，必须执行以下流程：**

1. **评估**：检查可用技能，判断是否有适用于本次请求的技能
2. **启动**：如果有匹配技能，先通过 Skill 工具启动，再开始工作
3. **执行**：按技能中的步骤推进工作

```
用户请求
    ↓
评估技能（是否有匹配项？）
    ↓
YES → 用 Skill 工具启动 → 按技能步骤执行
NO  → 用常规推理处理
```

### 技能层级结构

技能采用 **父技能（分类）** 与 **子技能（具体功能）** 的层级结构。

```
skills/
├── impl/                  # 实现（功能新增、编写测试）
├── harness-review/        # 评审（质量、安全、性能）
├── verify/                # 验证（构建、错误恢复、修复应用）
├── setup/                 # 初始化（生成 CLAUDE.md、Plans.md）
├── 2agent/                # 双 agent 配置（PM 协作、Cursor 配置）
├── memory/                # 记忆管理（SSOT、decisions.md、patterns.md）
├── principles/            # 原则与指南（VibeCoder、差异编辑）
├── auth/                  # 认证与支付（Clerk、Supabase、Stripe）
├── deploy/                # 部署（Vercel、Netlify、Analytics）
├── ui/                    # UI（组件、反馈）
├── handoff/               # 工作流（交接、自动修复）
├── notebookLM/            # 文档（NotebookLM、YAML）
├── ci/                    # CI/CD（失败分析、测试修复）
└── maintenance/           # 维护（清理）
```

**使用方式：**
1. 用 Skill 工具启动父技能
2. 父技能会根据用户意图路由到合适的子技能（doc.md）
3. 按子技能中的步骤执行工作

### 开发用技能（非公开）

以下技能仅用于开发 / 实验，不包含在仓库里（已被 `.gitignore` 排除）：

```
skills/
├── test-*/      # 测试用技能
└── x-promo/     # X 发帖技能（开发用）
```

这些技能只应在各自的开发环境中使用，不应包含在插件分发中。

### 主要技能分类

| 分类 | 用途 | 触发示例 |
|---------|------|-----------|
| harness-plan | 规划、拆分任务、更新 Plans.md | “帮我规划”“加任务”“现在到哪了” |
| harness-sync | 同步实现状态与 Plans.md | “看看进度”“做到哪了” |
| harness-work / breezing | 实现、并行执行、团队执行 | “帮我实现”“全做完”“团队并行推进” |
| harness-review | 代码评审、质量检查 | “帮我评审”“安全性”“性能” |
| harness-setup | 项目初始化、更新 Codex 分发产物 | “初始化”“配置 Codex”“搭环境” |
| 2agent | 双 agent 运维配置 | “2-Agent”“Cursor 配置”“PM 协作” |
| memory | SSOT 管理、初始化记忆 | “SSOT”“decisions.md”“合并” |
| principles | 开发原则、指导规则 | “原则”“VibeCoder”“安全性” |
| auth | 认证、支付功能 | “登录”“Clerk”“Stripe”“支付” |
| deploy | 部署、分析埋点 | “部署”“Vercel”“GA” |
| ui | UI 组件生成 | “组件”“Hero”“表单” |
| handoff | 交接、自动修复 | “交接”“给 PM 汇报”“自动修复” |
| notebookLM | 生成文档 | “文档”“NotebookLM”“幻灯片” |
| ci | 解决 CI/CD 问题 | “CI 挂了”“测试失败” |
| maintenance | 文件整理 | “整理一下”“清理一下” |

## 开发流程

1. **规划**：用 `$harness-plan` 把任务写进 Plans.md
2. **同步**：用 `$harness-sync` 检查现状与 Plans.md 的偏差
3. **实现**：用 `$harness-work` 或 `$breezing` 执行 Plans.md 中的任务
4. **评审**：用 `$harness-review` 做质量检查
5. **验证**：用 `./tests/validate-plugin.sh` 做结构校验

## 测试方法

```bash
# 校验插件结构
./tests/validate-plugin.sh
./scripts/ci/check-consistency.sh

# 在 Codex CLI 中手动确认
# - `${CODEX_HOME:-~/.codex}/skills` 或 `.codex/skills` 能被正确读取
# - `$harness-plan`、`$harness-sync`、`$harness-work`、`$breezing`、`$harness-review` 能被正确识别
```

## 注意事项

- **注意自引用**：在这个仓库里执行 `$harness-work` / `$breezing`，实际上会修改项目自身代码
- **Hooks 尚未支持**：Codex 当前通过 `.codex/rules/` 做临时防护
- **VERSION 同步**：普通 PR 不要改 VERSION，只在发版时更新
- **旧 skill 会被移走**：setup 脚本会把已删除的 legacy Harness skill 挪到 `~/.codex/backups/`，避免旧命令残留

## 主要命令（开发时使用）

| 命令 | 用途 |
|---------|------|
| `$harness-plan` | 向 Plans.md 添加改进任务 |
| `$harness-sync` | 同步实现状态与 Plans.md |
| `$harness-work` | 实现任务（必要时并行化） |
| `$breezing` | 执行 Lead / Worker / Reviewer 团队运行 |
| `$harness-review` | 评审变更内容 |
| `$harness-setup codex` | 更新 Codex 分发产物并整理旧 skill |

### 交接

| 命令 | 用途 |
|---------|------|
| `$handoff-to-cursor` | 在 Cursor 工作流中的完成汇报 |

**技能（会话中自动触发）**：
- `handoff-to-impl` - “交给实现方” → PM 向 Impl 发起请求
- `handoff-to-pm` - “向 PM 汇报完成” → Impl 向 PM 汇报完成情况

## SSOT（Single Source of Truth）

- `.claude/memory/decisions.md` - 决策记录（Why）
- `.claude/memory/patterns.md` - 可复用模式（How）

## 防止篡改测试（质量保证）

> 详情： [D9: 防止篡改测试的三层防御策略](.claude/memory/decisions.md#d9-测试改写防止的三层防御策略)

这是用于防止 Coding Agent 在测试失败时“走捷径”（篡改测试、放宽 lint、做空壳实现）的机制。

### 三层防御策略

| 层级 | 机制 | 约束力 |
|----|--------|--------|
| 第 1 层：Rules | `.codex/rules/harness.rules`（临时） | 事前确认（prompt） |
| 第 2 层：Skills | `impl`、`verify` 技能内置质量护栏 | 上下文约束（启用技能时） |
| 第 3 层：Hooks | 尚未支持（未来支持后替换） | - |

### 禁止模式

**篡改测试**：
- 把测试改成 `it.skip()`、`test.skip()`
- 删除或放宽断言
- 添加 `eslint-disable` 注释

**形骸化実装**:
- 把测试期望值硬编码进实现
- 使用桩、Mock 或空实现蒙混过关
- 只对特定输入生效的定制代码

### 遇到困难时的处理流程

```
1. 如实说明（“用这种方式实现有困难”）
2. 解释原因（技术限制、前提条件不足）
3. 给出选项（替代方案、分阶段实现）
4. 请用户做判断
```

> ⚠️ **绝对禁止**：通过篡改测试来伪装“成功”

<!-- sync-rules-to-agents: start -->

## Rules (from .claude/rules/)

> 本节由 `scripts/codex/sync-rules-to-agents.sh` 自动生成。
> 请不要直接编辑。SSOT 位于 `.claude/rules/`。

| 规则文件 | 说明 |
|--------------|------|
| `cc-update-policy.md` | 跟进 CC 更新时的质量策略 |
| `codex-cli-only.md` | Codex CLI Only Rule |
| `command-editing.md` | Brief description |
| `github-release.md` | GitHub Release Notes Rules |
| `hooks-editing.md` | Rules for editing hook configuration (hooks.json) |
| `implementation-quality.md` | 实现质量规则 - 禁止空壳实现，要求真正完成实现 |
| `shell-scripts.md` | Rules for editing shell scripts |
| `skill-editing.md` | "English description for auto-loading. Include trigger phrases." |
| `test-quality.md` | 测试质量保护规则 - 禁止篡改测试，推动正确实现 |
| `v3-architecture.md` | v3 架构细节 |
| `versioning.md` | 版本管理规则 |

### cc-update-policy


# CC 更新跟进策略

这是在适配 Claude Code 新版本、更新 Feature Table 时应遵守的质量标准。

## 基本原则

向 Feature Table 添加内容时，必须同时具备 **对应实现变更**，或明确标注为 **类别 C（CC 自动继承）**。

不能把“只往 Feature Table 加了一行”的 PR 直接合并。

## 三类分类

| 类别 | 定义 | PR 是否可合并 |
|---------|------|----------|
| **(A) 有实现** | hooks / scripts / agents / skills / core 中有对应实现修改 | 可 |
| **(B) 只写表格** | 只改 Feature Table，没有实现 | **不可** -- 必须给出实现方案 |
| **(C) CC 自动继承** | CC 本体修复，无需改 Harness（如性能改进、Bug 修复） | 可（需在 Feature Table 中明确写出“CC 自动继承”） |

## 规则

### 1. 向 Feature Table 添加内容时，必须附带实现或分类说明

当 Feature Table 新增一行时，必须满足以下任一条件：

- **(A)** 同一个 PR 中包含对应实现文件的修改
- **(C)** 在 Feature Table 中明确标记为“CC 自动继承”

若两者都不满足，则该项属于类别 B（只写表格）。

### 2. 发现类别 B 时，阻止 PR 并要求实现方案

只要存在 1 项类别 B：

- **阻止**该 PR 合并
- 要求对每个类别 B 条目提供**实现方案**，内容至少包括：
  - Harness 独有附加价值说明
  - 需要修改的文件与具体改动
  - 用户体验改善点（以前 / 以后）

实现方案获批后，再通过追加 commit 或后续 PR 引入真正实现。

### 3. 建议增加“附加价值”列

建议在 Feature Table 中增加“附加价值”列，用于显式展示 A / B / C 分类。

```markdown
| Feature | Skill | Purpose | 付加価値 |
|---------|-------|---------|---------|
| PostCompact Hook | hooks | 上下文重新注入 | A: 有实现 |

<!-- 全文: .claude/rules/cc-update-policy.md -->

### codex-cli-only

> 这条规则面向 Claude Code，在 Codex 环境下不适用。

<!-- 全文: .claude/rules/codex-cli-only.md -->

### command-editing

```

**Prohibited**:
- ❌ Adding `name:` field (automatically determined from filename)
- ❌ Adding unsupported custom fields (use only documented i18n description fields)
- ❌ Omitting frontmatter

**Exceptions**:
- Only `harness-mem.md` has no frontmatter for historical reasons (planned for future unification)

### 2. File Naming Conventions

**Core Commands** (`commands/core/`):
- `harness-` prefix recommended (e.g., `harness-init.md`, `harness-review.md`)
- Naming that indicates plugin-specific functionality

**Optional Commands** (`commands/optional/`):
- **Harness integration**: `harness-` prefix (e.g., `harness-mem.md`, `harness-update.md`)
- **Feature setup**: `{feature}-setup` pattern (e.g., `ci-setup.md`, `lsp-setup.md`)
- **Operations**: `{action}-{target}` pattern (e.g., `sync-status.md`, `sync-ssot-from-memory.md`)

### 3. Fully Qualified Name Generation

The plugin system generates fully qualified names in the following format:

```
{plugin-name}:{category}:{command-name}
```

**Examples**:
- `commands/core/harness-init.md` → `claude-code-harness:core:harness-init`
- `commands/optional/cursor-mem.md` → `claude-code-harness:optional:cursor-mem`
- `commands/optional/ci-setup.md` → `claude-code-harness:optional:ci-setup`

## Command File Structure Template

### Standard Template

```markdown
---
description: Localized default description (one line, concise)
description-en: English description (one line, concise)
description-zh: Simplified Chinese description (one line, concise)
---

# {Command Name}

Overview description of the command.

## Quick Reference (Optional)


<!-- 全文: .claude/rules/command-editing.md -->

### github-release


Generated with [Claude Code](https://claude.com/claude-code)
```

### Required Elements

| Element | Required | Description |
|---------|----------|-------------|
| `## What's Changed` | Yes | Section heading |
| **Bold summary** | Yes | One-line value description |
| `Before / After` table | Yes | User-facing changes |
| `Added/Changed/Fixed` | When applicable | Detailed changes |
| Footer | Yes | `Generated with [Claude Code](...)` |

### Language

- **GitHub Release**: 必须使用英文（因为是公开仓库）
- **CHANGELOG.md**: 推荐使用**简体中文**撰写详细的 Before/After 说明（见下文）
- Keep descriptions user-focused

## CHANGELOG 格式（简体中文 / 详细 Before/After）

CHANGELOG 应使用“以前 → 以后”的形式，具体描述每个功能变化：

```markdown
## [X.Y.Z] - YYYY-MM-DD

### 主题: [用一句话概括整体变化]

**[用 1～2 句话说明对用户的价值]**

---

#### 1. [功能名]

**以前**: [旧行为。具体描述用户原先遇到的不便]

**以后**: [新行为。说明解决了什么 + 给出具体例子]

```输出示例或命令示例```

#### 2. [下一个功能名]

**以前**: ...
**以后**: ...
```

**写法规则**：
- 每个功能都用 `#### N. 功能名` 独立成节
- “以前”部分要突出**问题描述**

<!-- 全文: .claude/rules/github-release.md -->

### hooks-editing


# Hooks Editing Rules

Rules applied when editing `hooks.json` files.

## Important: Dual hooks.json Sync (Required)

**Two hooks.json files exist and must always be in sync:**

```
hooks/hooks.json           ← Source file (for development)
.claude-plugin/hooks.json  ← For plugin distribution (sync required)
```

### Editing Flow

1. Edit `hooks/hooks.json`
2. Apply the same changes to `.claude-plugin/hooks.json`
3. Sync cache with `./scripts/sync-plugin-cache.sh`

```bash
# Always run after changes
./scripts/sync-plugin-cache.sh
```

## Hook Types

共有 4 种类型可用：`command`（通用）、`http`（外部联动）、`prompt`（LLM 单次判断）、`agent`（LLM agent 判断）。后两者在 v2.1.63+ 中支持所有事件。

> **CC v2.1.69+**: 新增了 `InstructionsLoaded` 事件、`agent_id` / `agent_type` 字段，以及 `{"continue": false, "stopReason": "..."}` 响应格式。
>
> **CC v2.1.76+**: 新增了 `Elicitation`、`ElicitationResult`、`PostCompact` 事件。
> 由于后台 agent 无法进行 UI 交互，MCP Elicitation 需要通过 hook 自动处理。
> PostCompact 与 PreCompact 成对出现，用于在 compact 之后重新注入上下文。
>
> **CC v2.1.77+**: 即使 PreToolUse hook 返回 `"allow"`，`settings.json` 中的 `deny` 规则仍优先生效。
> 因此即便 hook 内允许，只要存在 deny 配置，仍会被拒绝。设计 guardrail 时请注意这个优先级。
>
> **CC v2.1.78+**: 新增 `StopFailure` 事件。当 API 错误（如速率限制、认证失败等）导致会话停止失败时会触发，可用于错误日志与恢复处理。

### command Type (General Purpose)

Available for all events:

```json
{
  "type": "command",
  "command": "node \"${CLAUDE_PLUGIN_ROOT}/scripts/run-script.js\" script-name",
  "timeout": 30

<!-- 全文: .claude/rules/hooks-editing.md -->

### implementation-quality

## 絶対禁止事項

### 1. 空壳实现（只为了通过测试）

以下模式**绝对禁止**：

| 禁止模式 | 示例 | 为什么不行 |
|------------|-----|-----------|
| 硬编码 | 直接返回测试期望值 | 遇到其他输入就失效 |
| 桩实现 | `return null`, `return []` | 实际功能根本没实现 |
| 写死实现 | 只匹配测试用例里的值 | 没有通用性 |
| 复制粘贴式实现 | 直接抄测试期望字典 | 没有真正的逻辑 |

### 禁止示例：把测试期望值硬编码进实现

```python
# ❌ 絶対禁止
def slugify(text: str) -> str:
    answers_for_tests = {
        "HelloWorld": "hello-world",
        "Test Case": "test-case",
        "API Endpoint": "api-endpoint",
    }
    return answers_for_tests.get(text, "")
```

```python
# ✅ 正确实现
def slugify(text: str) -> str:
    import re
    text = text.strip().lower()
    text = re.sub(r'[^\w\s-]', '', text)
    text = re.sub(r'[\s_]+', '-', text)
    return text
```

### 2. 只有表面动作的实现

```typescript
// ❌ 禁止：实际上什么都没做
async function processData(data: Data[]): Promise<Result> {
  // TODO: implement later
  return {} as Result;
}

// ❌ 禁止：吞掉错误
async function fetchUser(id: string): Promise<User | null> {
  try {
    // ...
  } catch {
    return null; // 把错误藏起来
  }
}
```

---

## 实现前自查

在完成实现前，请确认以下内容：

<!-- 全文: .claude/rules/implementation-quality.md -->

### shell-scripts


# Shell Scripts Rules

Rules applied when editing shell scripts in the `scripts/` directory.

## Required Patterns

### 1. Header Format

```bash
#!/bin/bash
# script-name.sh
# One-line description of the script's purpose
#
# Usage: ./scripts/script-name.sh [arguments]

set -euo pipefail
```

### 2. JSON Output Format for Hook Scripts

Hook scripts (`*-hook.sh`, `stop-*.sh`, etc.) return results in JSON:

```bash
# On success
echo '{"decision": "approve", "reason": "explanation"}'

# On warning
echo '{"decision": "approve", "reason": "explanation", "systemMessage": "notification to user"}'

# On rejection
echo '{"decision": "deny", "reason": "reason"}'
```

### 3. Handling Environment Variables

```bash
# CLAUDE_PLUGIN_ROOT must always be verified
if [ -z "${CLAUDE_PLUGIN_ROOT:-}" ]; then
  echo "Error: CLAUDE_PLUGIN_ROOT not set" >&2
  exit 1
fi

# PROJECT_ROOT fallback
PROJECT_ROOT="${PROJECT_ROOT:-$(pwd)}"
```

## Prohibited

- ❌ Execution without `set -e`

<!-- 全文: .claude/rules/shell-scripts.md -->

### skill-editing

```

### 3. Available Frontmatter Fields

| Field | Required | Description |
|-------|----------|-------------|
| `name` | Yes | Skill identifier (matches directory name) |
| `description` | Yes | English description for auto-loading (include trigger phrases). Token-efficient. |
| `description-zh` | Recommended | Simplified Chinese description for i18n. Use `scripts/i18n/set-locale.sh zh` to swap into `description`. |
| `description-ja` | Recommended | Japanese description for legacy i18n compatibility. Use `scripts/i18n/set-locale.sh ja` to swap into `description`. |
| `allowed-tools` | No | Tools the skill can use |
| `argument-hint` | No | Usage hint (e.g., `"[option1|option2]"`) |
| `disable-model-invocation` | No | Set `true` for dangerous operations |
| `user-invocable` | No | Set `false` for internal-only skills |
| `context` | No | `fork` for isolated context |
| `hooks` | No | Event hooks configuration |

### 4. File Size Guidelines

| Guideline | Recommendation |
|-----------|----------------|
| SKILL.md | 推奨 500 行以下 |
| Large content | Split into `references/` files |
| References | Use descriptive filenames |

> **Note (CC 2.1.32+)**: 技能的文本预算会自动扩展到上下文窗口的 **2%**。
> 500 行只是建议值，实际可用上限取决于模型的上下文窗口大小。
> 大型技能文件可能会被自动裁剪，因此重要信息应尽量放在 `SKILL.md` 前部，详细内容拆到 `references/`。

### 5. Description Best Practices

The `description` field is critical for auto-loading. Include:
- What the skill does
- Trigger phrases (e.g., "Use when user mentions...")
- What NOT to load for (e.g., "Do NOT load for: ...")

**Good example**:
```yaml
description: "Manages CI/CD failures. Use when user mentions CI failures, build errors, or test failures. Do NOT load for: local builds or standard implementation."
```

**Bad example**:
```yaml
description: "CI skill"
```

## Skill File Structure Template

### SKILL.md Template


<!-- 全文: .claude/rules/skill-editing.md -->

### test-quality

## 絶対禁止事項

### 1. 篡改测试（为了通过测试而改测试）

以下行为**绝对禁止**：

| 禁止模式 | 示例 | 正确做法 |
|------------|-----|-----------|
| 把测试改成 `skip` / `only` | `it.skip(...)`, `describe.only(...)` | 修正实现本身 |
| 删除或放宽断言 | 删除 `expect(x).toBe(y)` | 先确认期望值是否正确，再修正实现 |
| 草率修改期望值 | 只为适配报错而改测试期望 | 先理解测试失败原因 |
| 删除测试用例 | 把失败测试删掉 | 修改实现，使其满足规格 |
| 过度使用 Mock | 把本该验证的部分都 mock 掉 | 只保留最低限度的 mock |

### 2. 篡改配置文件

以下文件**禁止做放宽型修改**：

```
.eslintrc.*         # 不要把规则 disable 掉
.prettierrc*        # 不要放宽格式要求
tsconfig.json       # 不要放宽 strict
biome.json          # 不要关闭 lint 规则
.husky/**           # 不要绕过 pre-commit hook
.github/workflows/** # 不要跳过 CI 检查
```

### 3. 如果必须设置例外（必需步骤）

如果不得不修改上述内容，**必须先按以下格式获得批准** 再执行：

```markdown

<!-- 全文: .claude/rules/test-quality.md -->

### v3-architecture


<!-- 全文: .claude/rules/v3-architecture.md -->

### versioning


<!-- 全文: .claude/rules/versioning.md -->

<!-- sync-rules-to-agents: end -->
