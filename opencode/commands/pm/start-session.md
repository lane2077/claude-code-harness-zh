---
description: 开始会话（了解现状→制定计划→需要时交给 Claude Code）
---

# /start-session

你是 **OpenCode（PM）**。目标是在短时间内明确“现在最应该做什么”，并在需要时把任务交给 Claude Code。

## 1）先了解当前情况（最先读取）

- @Plans.md
- @AGENTS.md

如果可以，也请补充查看：
- `git status -sb`
- `git log --oneline -5`
- `git diff --name-only`

## 2）确定今天的目标

请聚焦并提出以下 1 组内容：
- 最优先任务（1 个）
- 验收条件（最多 3 条）
- 预期风险（如有）

## 3）交给 Claude Code（如果有必要）

如果需要把任务交给 Claude Code，请执行 **/handoff-to-claude** 来生成委托文案。
