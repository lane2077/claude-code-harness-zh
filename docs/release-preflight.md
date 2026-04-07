# Release Preflight

`scripts/release-preflight.sh` 是一个只读 preflight 检查，用来在真正发布前先判断“现在到底能不能发”。
它按 vendor-neutral 原则设计，不依赖 AWS 或任何特定部署平台。

## 会检查什么

- working tree 是否干净
- `CHANGELOG.md` 是否包含 `[Unreleased]`
- `.env.example` 与 `.env` 是否严重偏离；如果 repo 根本没有 `.env`，则只给 warning，不强行阻断使用 managed secrets 的仓库
- 现有 `healthcheck` / `preflight` 命令是否能通过
- 会对 `agents/` / `core/` / `hooks/` / `scripts/` 这些 shipped surface 中遗留的 `mockData` / `dummy` / `localhost` / `TODO` / `FIXME` 等内容给出警告
- 如果可以获取，还会检查 CI 最新状态是否成功

## 用法

```bash
scripts/release-preflight.sh
scripts/release-preflight.sh --root /path/to/other/repo
```

## 环境变量

- `HARNESS_RELEASE_PROJECT_ROOT`：要检查其它 repo 时指定其 root
- `HARNESS_RELEASE_HEALTHCHECK_CMD`：repo 专用 healthcheck 命令
- `HARNESS_RELEASE_CI_STATUS_CMD`：用于替换默认 CI 状态检查命令

## 与 dry-run 的关系

即使执行 `/release --dry-run`，也必须先通过 preflight。
dry-run 的含义是“这次不执行真正的发布动作”，而 preflight 的含义是“确认当前状态是否适合发布”。
两者不是一回事，所以 dry-run 也不能跳过 preflight。
