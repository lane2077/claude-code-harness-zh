# Positioning Notes

最后更新：2026-03-06

如果要对外做一句话定位，`claude-code-harness` 的价值不在于“技能包更多”，而在于它能**把 Plan -> Work -> Review 作为一条带 runtime enforcement 和 verification 的闭环跑起来**。

## Core Message

- Harness 应把 `5 verb skills + TypeScript guardrail engine` 当作产品本体来讲
- 真正的价值不在命令数量，而在于 `guardrail`、`review`、`consistency`、`evidence` 是联动生效的
- `commands/`、`mcp-server/` 这类 legacy / optional bucket 不是弱点，只要边界讲清楚，就能解释成运维资产

## Public Comparison Language

- 避免说：“比竞品强太多”“完全胜利”
- 推荐说：“runtime enforcement 更强”“verification path 更清晰”“claims 能和可复现证据绑定”
- 做竞品比较时，不要否定对方的理念或采用情况，而应把 Harness 的优势聚焦在 guardrail / evidence / operator clarity

## Recommended One-liner

> 它不只是给 Claude Code 增加 skill pack，而是让 Plan -> Work -> Review 这条流程能在 guardrail 和验证支持下稳定运行。

## Proof Points

- TypeScript guardrail engine (`core/`)
- 5 verb skills (`skills-v3/`)
- consistency check 与 plugin validation
- `/harness-work all` evidence pack
