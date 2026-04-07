# Claims Audit

最后更新：2026-03-06

这份文档是一个审计备忘，用来把对外主张划分成“当前已证实”或“仍需补证据”两类。
更新 README 或 release 文案前，应先回看这张表。

## Current Classification

| Claim | Status | Current evidence | Before stronger wording |
|------|--------|------------------|-------------------------|
| Harness is built around **5 verb skills** | Proven now | `skills-v3/`, `README`, `validate-plugin-v3.sh` | none |
| Harness uses a **TypeScript guardrail engine** | Proven now | `core/`, `core npm test`, `hooks/` | none |
| README / docs / Plans no longer contradict each other on version and missing links | Proven now | `README*`, `docs/CLAUDE_CODE_COMPATIBILITY.md`, `docs/CURSOR_INTEGRATION.md`, `check-consistency.sh` | 持续保持“改文档时同步更新” |
| `commands/` and `mcp-server/` are intentionally retained with clear boundaries | Proven now | `docs/distribution-scope.md`, `.gitignore`, `Plans.md` wording repair | 边界变化时同步更新 scope table |
| `/harness-work all` has a rerunnable success/failure contract | Proven now | `docs/evidence/work-all.md`, fixture smoke, failure contract, success replay-fallback artifact | 如补齐 strict-live success artifact，可进一步声明 live proof |
| `/harness-work all` can be trusted as a default production path | Not yet safe to claim strongly | README 目前已避免这种表述 | 需要稳定复现 success full run，必要时补充 CI 或捕获 artifact |
| Codex setup and path-based loading are aligned with current package layout | Proven now | `codex/README.md`, `tests/test-codex-package.sh`, setup script fixes | 继续做 path-based loading 的实机确认 |
| Cursor 2-agent workflow is documented | Proven as documentation | `docs/CURSOR_INTEGRATION.md` | 如果有真实环境截图或 smoke log，可进一步增强 |
| README includes a dated feature matrix against popular GitHub harness plugins | Proven as dated snapshot | `docs/github-harness-plugin-benchmark.md`, linked GitHub repos, README / README_ja comparison table | 发布前更新 stars 和比较对象 |

## Notes

- 自 2026-03-06 起，success full runner 在检测到 Claude Code 配额上限（`You've hit your limit · resets 12pm (Asia/Tokyo)`）后，会自动回退到 replay overlay。
- 因此，artifact 生成本身不会被 quota 卡死。但如果要证明 **完全由 live Claude run 跑通**，仍然需要单独获取 `--strict-live` 成功 artifact。
- failure path 的设计重点是便于确认“测试保持红灯时不会提交”这条契约。
