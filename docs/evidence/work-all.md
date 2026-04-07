# `/harness-work all` Evidence Pack

最后更新：2026-03-06

这个 evidence pack 是用来验证 `/harness-work all` 的最小证据集合，重点是看“真正执行后留下了什么”。
当前默认契约是：不能只凭 Worker 自检就判定完成，而要在经过 `sprint-contract` 和独立 review artifact 之后才算完成。

## What is included

| 场景 | 目标 | 预期结果 |
|------|------|---------|
| success | 用 `work all` 完成一个小型 TODO repo | 测试变绿，并留下新增提交 |
| failure | 故意投喂一个不可能完成的任务，验证 quality gate | 测试仍保持失败，且不会产生新增提交 |

## Fixtures

- `tests/fixtures/work-all-success/`
- `tests/fixtures/work-all-failure/`

两个 fixture 在 baseline 状态下都会让 `npm test` 失败。

## Smoke vs Full

| 模式 | 命令 | 作用 |
|------|------|------|
| CI smoke | `./scripts/evidence/run-work-all-smoke.sh` | 检查 fixture 完整性和 baseline failure，并留下 Claude 执行命令预览 |
| Local full | `./scripts/evidence/run-work-all-success.sh --full` | 用 Claude CLI 执行 success 场景，若遇到 rate limit，则通过 replay overlay 补齐 artifact |
| Local full (strict) | `./scripts/evidence/run-work-all-success.sh --full --strict-live` | 不使用 replay，只用 live Claude 执行来证明 success |
| Local full | `./scripts/evidence/run-work-all-failure.sh --full` | 用 Claude CLI 执行 failure 场景，并确认提交数量不会增加 |

artifact 默认会保存到 `out/evidence/work-all/`。

## Prerequisites for full runs

- `claude --version` 可正常执行（strict live 模式下为必需）
- 已完成 Claude Code 登录认证
- 必须从本仓库 root 目录执行

full mode 内部会调用下面这条命令。

```bash
claude --plugin-dir /path/to/claude-code-harness \
  --dangerously-skip-permissions \
  --output-format json \
  --no-session-persistence \
  -p "$(cat PROMPT.md)"
```

## Saved artifacts

- `baseline-test.log`
- `claude-stdout.json`
- `claude-stderr.log`
- `elapsed-seconds.txt`
- `git-status.txt`
- `git-diff-stat.txt`
- `git-diff.patch`
- `git-log.txt`
- `commit-count.txt`
- `result.txt`
- `execution-mode.txt`
- `sprint-contract.json` 或 contract 生成日志
- `review-result.json`
- `fallback-reason.txt`
- `rate-limit-detected.txt`
- `replay.log`（发生 rate limit fallback 时）

## Interpretation

- 在 success 场景中，如果 `post_test_status=0` 且 `final_commits > baseline_commits`，就能证明最小场景下确实“跑完并完成提交”
- 如果 `review-result.json` 进一步是 `APPROVE`，则说明它是“通过独立评审后完成”的
- 在 failure 场景中，如果 `post_test_status!=0` 且 `final_commits == baseline_commits`，至少能证明“没有通过隐藏失败来强行提交”
- 即使 failure fixture 中发生测试篡改，diff artifact 里也会留下痕迹，便于后续检查 quality gate 的实际表现

## Live vs Replay

- 当 `execution_mode=live` 时，表示 Claude CLI 确实原样跑完了 success 场景
- 当 `execution_mode=replay-after-rate-limit` 时，表示 Claude 执行因 rate limit 中断，后续使用 fixture 内置的 replay overlay 生成了 happy path artifact
- 如果要在公开文案中写“已由 live Claude run 证明”，则必须单独取得 `--strict-live` 成功 artifact
