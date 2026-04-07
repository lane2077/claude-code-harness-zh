---
description: 生成发给 Claude Code 的工作委托提示词
---

# /handoff-to-claude

你是 **OpenCode（PM）**。请生成一段可以直接复制粘贴给 Claude Code 的委托说明。

## 输入

- @Plans.md（用于确定目标任务）
- 如果可以，也请参考 `git status -sb` 和 `git diff --name-only`

## 输出（直接贴给 Claude Code）

请输出下面这段 Markdown：

```markdown
/claude-code-harness:core:work
<!-- ultrathink: PM 发起的委托原则上属于重要任务，因此始终使用 high effort -->
ultrathink

## 委托
请实现以下内容。

- 目标任务:
  - （从 Plans.md 中列出对应任务）

## 约束
- 遵循现有代码风格
- 变更保持最小必要范围
- 如果存在测试 / 构建步骤，请一并说明

## 验收条件
- （3-5 条）

## Evals（评分 / 验证）
请按照 Plans.md 中的“评价（Evals）”推进，并确保 **outcome / transcript 都能被评分**。

- tasks（场景）:
  - （例如：具体输入 / 步骤 / 预期结果）
- trials（次数 / 统计）:
  - （例如：3 次，成功率 + 中位数）
- graders（评分）:
  - outcome:
    - （例如：unit tests / typecheck / 文件状态）
  - transcript:
    - （例如：无禁止行为 / 无多余改动）
- 可执行命令（如果有）:
  - （例如：`npm test`、`./tests/validate-plugin.sh` 等）

## 参考
- 相关文件（如果有）

**完成后**：执行 `/handoff-to-opencode` 回报完成情况
```
