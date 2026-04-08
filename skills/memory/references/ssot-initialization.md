---
name: init-memory-ssot
description: "初始化项目的 SSOT 记忆（decisions/patterns）以及可选的 session-log。适用于首次设置，或 .claude/memory 尚未完善的项目。"
allowed-tools: ["Read", "Write"]
---

# Init Memory SSOT

初始化 `.claude/memory/` 下的 **SSOT**。

- `decisions.md`（重要决策的 SSOT）
- `patterns.md`（可复用解法的 SSOT）
- `session-log.md`（会话日志，建议本地使用）

詳細方針: `docs/MEMORY_POLICY.md`

---

## 执行步骤

### Step 1: 检查现有文件

- `.claude/memory/decisions.md`
- `.claude/memory/patterns.md`
- `.claude/memory/session-log.md`

对已存在的文件**不要覆盖**。

### Step 2: 从模板初始化（仅限不存在的文件）

模板：

- `templates/memory/decisions.md.template`
- `templates/memory/patterns.md.template`
- `templates/memory/session-log.md.template`

生成时把 `{{DATE}}` 替换为当天日期（例如 `2025-12-13`）。

### Step 3: 完成报告

- 已创建的文件列表
- Git 策略（建议共享 `decisions/patterns`，建议本地保留 `session-log/.claude/state`）

