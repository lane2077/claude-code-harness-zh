# Superpowers Comparison Notes

最終更新: 2026-03-06

这份备忘不是给公开 PR 用的，而是给 README / LP / benchmark 更新时提供内部依据。

## Snapshot

- Comparison target: `obra/superpowers`
- Review date: 2026-03-06
- Local static snapshot path: `/tmp/superpowers-review.hMYeEg/repo`

## Reusable Findings

### Harness strengths

- runtime enforcement 更扎实，hooks 与 TypeScript core 的分层也更明确
- 通过 consistency check、validate-plugin、core test，更容易建立“对外主张有对应验证”的检查链路
- 仓库内部已经嵌入了 Codex / OpenCode / Claude 的 multi-client 分发路径

### Superpowers strengths

- public narrative 更锋利，README 的承诺更容易理解
- market adoption / social proof 非常强
- 从 operator 视角看，“应该学什么”非常直观

### Harness weaknesses that matter

- 一旦 README / Plans / docs 彼此矛盾，失去的信任会比真实实力差距还大
- 如果分发对象与仓库残留物之间的边界不清，用户会先感受到维护成本过高
- 像 `/harness-work all` 这样强势的 claim，如果缺少可复现证据，就会在 narrative 上吃亏

## Recommended Direction

1. 优先消灭 badge / docs / Plans 的 drift
2. 把 `/harness-work all` evidence pack 放到公开导线中
3. 让 README 重新聚焦到 `5 verb skills + TypeScript guardrail engine`
4. 不靠批评竞品，而是靠 runtime enforcement 与 verification 做差异化
