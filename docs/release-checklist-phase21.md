# Phase 21 Release Checklist

最后更新：2026-03-06

这份清单用于判断是否可以发布包含 `trust repair`、`evidence pack`、`positioning refresh` 的改动。

## Surfaces

- [ ] `VERSION` 与 `.claude-plugin/plugin.json` 保持一致
- [ ] README / README_zh / README_ja 都使用 latest release badge
- [ ] README / README_zh / README_ja 没有失效链接
- [ ] `docs/distribution-scope.md` 与 `Plans.md` 的描述保持一致
- [ ] `docs/claims-audit.md` 中的分类与本次文案不冲突

## Evidence

- [ ] `./tests/validate-plugin.sh`
- [ ] `./tests/validate-plugin-v3.sh`
- [ ] `./scripts/ci/check-consistency.sh`
- [ ] `cd core && npm test`
- [ ] `./scripts/evidence/run-work-all-smoke.sh`
- [ ] 如有需要，执行 `./scripts/evidence/run-work-all-success.sh --full`
- [ ] 如果要强调 live Claude 真实跑通 happy path，则执行 `./scripts/evidence/run-work-all-success.sh --full --strict-live`
- [ ] 如有需要，执行 `./scripts/evidence/run-work-all-failure.sh --full`

## Artifact Review

- [ ] `docs/evidence/work-all.md` 中的说明与实际生成物一致
- [ ] 已检查 `out/evidence/work-all/` 中最近的 artifact
- [ ] 在 release note 中明确写出 success / failure 哪一侧仍未验证

## Release Decision

- [ ] 已判断本次改动是否需要更新 release metadata
- [ ] 已获得创建 GitHub Release / tag 的明确批准
- [ ] 对外公告中已将 `trust repair`、`evidence pack`、`positioning refresh` 分开表述，避免混在一起

## Current Recommendation (2026-03-06)

- 如果这次只是发布带 replay fallback 的 evidence tooling，可以直接 release。
- 但如果要强宣称“live Claude 原样跑通 happy path”，则应先补齐 `--strict-live` artifact。
