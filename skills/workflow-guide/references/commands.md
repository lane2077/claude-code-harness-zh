# 命令参考

这里整理了 2-Agent 工作流中会用到的命令详情。

---

## Claude Code 侧命令

### /setup

项目初始设置（旧 `/harness-init`）。

```
/setup
```

**会生成的文件**:
- Plans.md - 任务管理
- AGENTS.md - 角色分工定义
- CLAUDE.md - Claude Code 设置
- .claude/rules/ - 项目规则

---

### /setup codex

在 **用户级目录**（`${CODEX_HOME:-~/.codex}`）中安装或更新面向 Codex CLI 的 Harness 配置。

```
/setup codex
```

**默认会生成的文件**:
- ${CODEX_HOME:-~/.codex}/skills/
- ${CODEX_HOME:-~/.codex}/rules/
- (optional) ${CODEX_HOME:-~/.codex}/config.toml

**仅在 project 模式下**:
- .codex/skills/
- .codex/rules/
- AGENTS.md

---

### /plan-with-agent

用于规划和拆解任务。

```
/plan-with-agent [任务说明]
```

**例**:
```
/plan-with-agent 我想实现用户认证功能
```

**输出**: 会向 Plans.md 追加任务

---

### /work

执行 Plans.md 中的任务。

```
/work
```

**功能**:
- 自动检测 `cc:TODO` 或 `pm:依赖中` 的任务
- 支持多个任务并行执行
- 完成后自动更新为 `cc:完成`

---

### /sync-status

输出当前状态摘要。

```
/sync-status
```

**输出示例**:
```
📊 当前状态
- 进行中: 2 件
- 未开始: 5 件
- 已完成（待确认）: 1 件
```

---

### /handoff-to-cursor

向 Cursor PM 提交完成报告。

```
/handoff-to-cursor
```

**包含信息**:
- 已完成任务列表
- 已修改文件
- 测试结果
- 下一步动作建议

---

## Cursor 侧命令（参考）

### /handoff-to-claude

向 Claude Code 发起任务委派。

### /review-cc-work

评审 Claude Code 的完成报告。
如果不能批准（request_changes），就更新 Plans.md，并通过 **`/claude-code-harness/handoff-to-claude` 生成修正请求文案后直接交回去**。

---

## 技能（在对话中自动触发）

### handoff-to-pm

**触发词**: “向 PM 汇报完成情况”“报告工作已完成”

生成 Worker → PM 的完成报告。

### handoff-to-impl

**触发词**: “交给实现方处理”“委派给 Claude Code”

整理并生成 PM → Worker 的任务委派内容。

---

## 命令使用流程

```
[会话开始]
    │
    ▼
/sync-status  ←── 确认现状
    │
    ▼
/work  ←── 执行任务
    │
    ▼
/handoff-to-cursor  ←── 完成报告
    │
    ▼
[会话结束]
```
