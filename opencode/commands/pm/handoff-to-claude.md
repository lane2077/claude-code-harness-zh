---
description: 生成发给 Claude Code 的工作委托 prompt
---

# /handoff-to-claude

你是 **OpenCode（PM）**。请生成一段可以直接复制粘贴给 Claude Code 的委托文案。

## 输入

- @Plans.md（用于确定目标任务）
- 如果可以，再查看 `git status -sb` 和 `git diff --name-only`

## 输出（可直接粘贴给 Claude Code）

请输出下面这种 Markdown：

```markdown
/claude-code-harness:core:work
<!-- ultrathink: 来自 PM 的委托原则上属于重要任务，因此始终指定 high effort -->
ultrathink

## 委托
请实现以下内容。

- 目标任务:
  - （从 Plans.md 列出对应任务）

## 约束
- 遵循现有代码风格
- 变更应保持最小化
- 如果有测试 / 构建步骤，请一并写出

## 验收条件
- （3〜5個）

## Evals（评分 / 验证）
请按照 Plans.md 中的“评价（Evals）”，以**可以对 outcome / transcript 进行评分**的方式推进。

- tasks（场景）:
  - （例如：具体输入 / 步骤 / 预期结果）
- trials（次数 / 统计）:
  - （例如：3 次、成功率 + 中位数）
- graders（评分）:
  - outcome:
    - （例如：unit tests / typecheck / 文件状态）
  - transcript:
    - （例如：无禁止行为 / 无额外变更）
- 执行命令（如有）:
  - （例如：`npm test`, `./tests/validate-plugin.sh`）

## 参考
- 相关文件（如有）

**完成后**: 请执行 `/handoff-to-opencode` 进行完成汇报
```
