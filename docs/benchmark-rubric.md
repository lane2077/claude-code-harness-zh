# Benchmark Rubric

最后更新：2026-03-06

这份文档是用于比较 `claude-code-harness` 与其他工具的可重复执行 rubric。
它不依赖 README 的“印象分”，而是区分静态证据和执行证据来评分。

## Evidence Classes

| Class | 示例 | 适用场景 |
|------|----|-----------|
| Static evidence | README, repo tree, hooks 定义, tests, docs, package metadata | 判断机制是否存在、设计是否清晰、分发路径是否明确 |
| Executed evidence | test run, smoke run, benchmark logs, evidence pack, CI artifact | 判断主张是否可复现、guardrail 是否真实生效 |

## Scoring Axes

| Axis | Weight | What to inspect |
|------|--------|-----------------|
| Runtime enforcement | 25 | Hooks, guardrails, deny/warn behavior, lifecycle automation |
| Verification and test credibility | 25 | Unit/integration tests, consistency checks, evidence pack, CI coverage |
| Onboarding and operator clarity | 20 | install flow, docs completeness, claim consistency, quickstart quality |
| Scope discipline and maintainability | 15 | distribution boundary, compatibility story, residue management |
| Positioning and adoption proof | 15 | public narrative, stars/users, reproducible showcase, differentiation |

总分：100 分

## Review Flow

1. 收集 Static evidence
2. 列出哪些 claim 需要 Executed evidence 才能成立
3. 区分“已经执行验证的 claim”和“尚未执行、暂时保留的 claim”
4. 对每个 axis 打分，并写明证据类型
5. 把强项和弱项拆开写，例如“设计很强但未实证”“市场很强但 runtime enforcement 较弱”

## Required Output Format

比较报告至少应包含以下内容。

- 比较时间
- 目标仓库 / 版本 / commit 或 default branch snapshot
- 执行过的命令列表
- Static evidence 与 Executed evidence 的区分
- 各维度分数
- 未能完整复现的项目

## Reusable Template

```md
# Benchmark Report

- Compared at:
- Repositories / versions:
- Commands executed:

## Static evidence

- Repo structure:
- Docs and claims:
- Guardrails / hooks / tests:

## Executed evidence

- Validation commands:
- Benchmark or smoke runs:
- Evidence artifacts:

## Scores

| Axis | Score | Evidence type | Notes |
|------|-------|---------------|-------|
| Runtime enforcement |  | Static / Executed |  |
| Verification and test credibility |  | Static / Executed |  |
| Onboarding and operator clarity |  | Static / Executed |  |
| Scope discipline and maintainability |  | Static / Executed |  |
| Positioning and adoption proof |  | Static / Executed |  |

## Unverified or blocked items

- 无

## Harness-specific Notes

- 像 `/harness-work all` 这类强 claim，只有在 `docs/evidence/work-all.md` 的执行证据补齐后才应给高分
- `commands/` 或 `mcp-server/` 这类残留物本身不是扣分项，**只有在说明模糊时才扣分**
- 如果 README 的主张与测试 / CI / 分发边界不一致，应降低 `Onboarding and operator clarity`
