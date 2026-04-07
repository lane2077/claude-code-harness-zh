# Skill Routing Rules — v3 (Reference)

这是 Harness v3 五动词技能之间路由规则的参考文档。

> **SSOT 所在位置**：每个技能的 `description` 字段才是路由规则的 SSOT。
> 这个文件只是提供更详细的说明和示例；实际路由仍以各技能的 description 为准。

## 五动词技能路由表

| 技能 | 触发关键词 | 排除项 |
|--------|-----------------|------|
| `harness-plan` | create a plan, add tasks, update Plans.md, mark complete, check progress, sync status, where am I, harness-plan, harness-sync | implementation, code review, release |
| `harness-work` | implement, execute, harness-work, do everything, build features, run tasks, breezing, team run, --codex, --parallel | planning, code review, release, setup |
| `harness-review` | review, code review, plan review, scope analysis, security, performance, quality checks, PRs, diffs, harness-review | implementation, new features, bug fixes, setup, release |
| `harness-release` | release, version bump, create tag, publish, /harness-release | implementation, code review, planning, setup |
| `harness-setup` | setup, initialization, new project, CI setup, codex CLI setup, harness-mem, agent setup, symlinks, /harness-setup | implementation, code review, release, planning |

## 详细路由

### harness-plan 技能

**触发条件**（任一命中即可）：
- "做个计划" / "create a plan"
- "加个任务" / "add a task"
- "更新 Plans.md"
- "标记完成" / "mark complete" / "mark as done"
- "我现在做到哪了？" / "where am I" / "check progress"
- "查看进度"
- "harness-plan" / "harness-sync"
- "sync status" / "sync Plans.md"

**排除条件**（命中任一则排除）：
- "实现一下" / "implement"
- "代码评审"
- "发布"

### harness-work 技能

**触发条件**（任一命中即可）：
- "实现一下" / "implement"
- "执行一下" / "execute"
- "harness-work"
- "全都做完" / "do everything"
- "只做这里" / "just this"
- "breezing" / "团队执行"
- "--codex" / "--parallel"
- "构建一下" / "build"

**排除条件**（命中任一则排除）：
- "计划" / "plan"（不包含实现）
- "评审"（不包含实现）
- "发布"
- "初始化"

### harness-review 技能

**触发条件**（任一命中即可）：
- "评审一下" / "review"
- "代码评审" / "code review"
- "计划评审" / "plan review"
- "确认范围"
- "安全检查"
- "质量检查"
- "PR 评审"
- "harness-review"
- "看一下 diff" / "确认变更"

**排除条件**（命中任一则排除）：
- "实现一下"（实现请求）
- "新增功能"
- "修 bug"
- "初始化"
- "发布"

### harness-release 技能

**触发条件**（任一命中即可）：
- "发布" / "release"
- "提升版本" / "version bump"
- "创建 tag" / "create tag"
- "公开发布" / "publish"
- "更新 CHANGELOG"
- "harness-release"

**排除条件**（命中任一则排除）：
- "实现一下"
- "代码评审"
- "计划"
- "初始化"

### harness-setup 技能

**触发条件**（任一命中即可）：
- "设置一下" / "setup"
- "初始化" / "initialization" / "init"
- "新项目" / "new project"
- "CI 设置"
- "Codex CLI 设置"
- "harness-mem"
- "agent 设置"
- "更新 symlink"
- "harness-setup"

**排除条件**（命中任一则排除）：
- "实现一下"
- "代码评审"
- "发布"
- "做个计划"

## 优先级规则

1. **排除条件优先级最高**：命中排除关键词的技能绝不加载
2. **更具体的关键词优先**：完全匹配 > 部分匹配
3. **遇到歧义时**：按 `plan` > `execute` > `review` 的顺序优先（选择更保守的一侧）

## 扩展包（extensions/）

核心技能以外的能力收纳在 `skills-v3/extensions/` 中：

| 技能 | 用途 |
|--------|------|
| `auth` | 认证与支付功能（Clerk, Stripe） |
| `crud` | CRUD 自動生成 |
| `ui` | UI 组件生成 |
| `agent-browser` | 浏览器自动化 |
| `gogcli-ops` | Google Workspace 操作 |
| `codex-review` | Codex 第二意见 |
| `notebookLM` | NotebookLM 連携 |
| `generate-slide` | 幻灯片生成 |
| `deploy` | 自动化部署 |
| `memory` | SSOT 与记忆管理 |
| `cc-cursor-cc` | Cursor ↔ Claude Code 連携 |

## 更新规则

1. **description = SSOT**：各技能的 `description` 字段才是路由的正式定义
2. **这个文件的角色**：只作为详细说明与判定流程参考，不是 SSOT
3. **保持完整列表**：不要使用泛化表达，要列出具体关键词
