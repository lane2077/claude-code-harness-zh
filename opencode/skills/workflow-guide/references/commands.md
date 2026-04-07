# 命令参考

这里汇总了双 Agent 工作流里会用到的命令说明。

---

## Claude Code 侧命令

### /setup

项目初始 setup（旧命令是 `/harness-init`）。

```
/setup
```

**生成的文件**:
- Plans.md - 任务管理
- AGENTS.md - 角色分工定义
- CLAUDE.md - Claude Code 配置
- `.claude/rules/` - 项目规则

---

### /setup codex

把面向 Codex CLI 的 Harness 配置安装或更新到**用户级目录**（`${CODEX_HOME:-~/.codex}`）。

```
/setup codex
```

**生成的文件（默认）**:
- ${CODEX_HOME:-~/.codex}/skills/
- ${CODEX_HOME:-~/.codex}/rules/
- (optional) ${CODEX_HOME:-~/.codex}/config.toml

**仅在 project 模式下**:
- .codex/skills/
- .codex/rules/
- AGENTS.md

---

### /plan-with-agent

用于规划和拆分任务。

```
/plan-with-agent [任务说明]
```

**示例**:
```
/plan-with-agent 我想实现用户认证功能
```

**输出**: 任务会被追加到 Plans.md

---

### /work

执行 Plans.md 中的任务。

```
/work
```

**功能**:
- 自动检测 `cc:TODO` 或 `pm:依頼中` 的任务
- 支持并行执行多个任务
- 完成后自动更新为 `cc:完了`

---

### /sync-status

输出当前状态摘要。

```
/sync-status
```

**输出示例**:
```
📊 当前状态
- 进行中: 2 项
- 未开始: 5 项
- 已完成（待确认）: 1 项
```

---

### /handoff-to-cursor

向 Cursor PM 提交完成汇报。

```
/handoff-to-cursor
```

**包含的信息**:
- 已完成的任务列表
- 变更文件
- 测试结果
- 下一步建议

---

## Cursor 侧命令（参考）

### /handoff-to-claude

向 Claude Code 委派任务。

### /review-cc-work

评审 Claude Code 的完成汇报。
如果不能批准（request_changes），就更新 Plans.md，并通过 **`/claude-code-harness/handoff-to-claude` 生成修正请求文案后直接转交**。

---

## 技能（会话里自动触发）

### handoff-to-pm

**触发词**: “向 PM 汇报完成情况”“报告工作已完成”

生成 Worker → PM 的完成汇报。

### handoff-to-impl

**触发词**: “交给实现方去做”“委派给 Claude Code”

整理 PM → Worker 的任务委派内容。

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
/handoff-to-cursor  ←── 完成汇报
    │
    ▼
[会话结束]
```
