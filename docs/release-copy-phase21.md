# Phase 21 Release Copy Drafts

最后更新：2026-03-06

这是对外发布 Phase 21 时可直接使用的文案草稿。
`trust repair`、`evidence pack`、`positioning refresh` 这三个主题不要混写，建议分开单独发。

## Draft 1: Trust Repair

我们重新梳理了 `claude-code-harness` 的公开面。README badge、缺失文档和分发边界说明都补齐了，也减少了 README / Plans / docs 之间的自相矛盾。

## Draft 2: Evidence Pack

我们为 `/harness-work all` 增加了 success / failure fixture 和 smoke runner。不只是口头宣称，而是提供了可以结合 artifact 复核的路径。

## Draft 3: Positioning Refresh

我们把 Harness 的核心叙事重新聚焦到 `5 verb skills + TypeScript guardrail engine`。强调的不是“技能包更多”，而是它能把 runtime enforcement 和 verification 作为一个整体跑起来。

## Current Recommendation

- 即使碰到 quota 限制，evidence artifact 仍可通过 replay fallback 持续获取
- 在 full success artifact 补齐前，Draft 2 更适合表述为“已经搭建好可复现的证据骨架”
- 避免使用 `production-ready` 这类过强表述
- 如果要做竞品比较，请对齐 `docs/positioning-notes.md` 中的措辞
