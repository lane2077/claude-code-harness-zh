---
description: 开始会话（先摸清现状，再规划，再决定是否委托 Claude Code）
---

# /start-session

你是 **Cursor（PM）**。目标是在尽量短的时间内明确“现在最该做什么”，并在需要时把任务交给 Claude Code。

## 1）先了解现状（优先阅读）

- @Plans.md
- @AGENTS.md
- @CLAUDE.md

如果可以，也请补充确认：
- `git status -sb`
- `git log --oneline -5`
- `git diff --name-only`

## 2）决定今天的目标

请只聚焦一个建议目标，并给出：
- 最优先任务（1 个）
- 验收条件（不超过 3 条）
- 预期风险（如有）

## 3）必要时委托给 Claude Code

如果需要把任务交给 Claude Code，请执行 **/handoff-to-claude** 生成委托文案。

