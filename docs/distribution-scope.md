# Distribution Scope

最后更新：2026-03-06

这份文档用于明确 `claude-code-harness` 中“仓库里存在，但不一定总是以同样方式分发”的内容范围。
如果在 `Plans.md`、README、分发脚本或验证脚本之间出现理解冲突，以这张表为准。

## Scope Table

| Path | Status | Why it exists | Enforcement signal |
|------|--------|---------------|--------------------|
| `core/` | Distribution-included | TypeScript guardrail engine 本体 | `core npm test`, README architecture |
| `skills-v3/` | Distribution-included | 当前 5 个 verb skills | README, mirror sync checks |
| `agents-v3/` | Distribution-included | 当前的 worker / reviewer / scaffolder | README, validate-plugin-v3 |
| `hooks/` | Distribution-included | 运行时 guardrail 与 lifecycle hook | `hooks/hooks.json`, validate-plugin |
| `scripts/hook-handlers/memory-bridge.sh`, `scripts/hook-handlers/memory-*.sh` | Distribution-included | harness-mem 使用的 bridge 与 wrapper。hook 依赖稳定 bridge，wrapper 负责兼容与测试 | `validate-plugin`, `test-memory-hook-wiring.sh` |
| `templates/` | Distribution-included | project init 与规则分发的正本 | `check-consistency.sh` |
| `commands/` | Compatibility-retained | 历史 slash command 资产。为兼容检查和 mirror/build 保留 | `tests/validate-plugin.sh`, `scripts/build-opencode.js` |
| `skills/` | Compatibility-retained | 旧 skills 集合。虽然已迁移，但仍保留给旧路径兼容使用 | README architecture, codex mirror tests |
| `agents/` | Compatibility-retained | 旧 agents 集合。为迁移后的旧路径兼容保留 | README architecture |
| `codex/`, `opencode/` | Distribution-included | 面向替代客户端的 mirror / setup 路径 | `tests/test-codex-package.sh`, `opencode-compat.yml` |
| `mcp-server/` | Development-only and distribution-excluded | 可选功能。在 repo 中保留用于开发和调研，但不进入分发 payload | `.gitignore`, CHANGELOG history |
| `harness-ui/`, `harness-ui-archive/` | Development-only and distribution-excluded | 可选 UI 实验与旧实现归档 | `.gitignore`, CHANGELOG history |
| `docs/research/`, `docs/private/` | Private reference | 对比备忘、调研记录、公开前草稿 | repo reference only |

## Current Decisions

- `commands/` 不应被写成“已删除”，它当前的正确状态是 **Compatibility-retained**。
- `mcp-server/` 不应被写成“已删除”，它当前的正确状态是 **Development-only and distribution-excluded**。
- `scripts/hook-handlers/memory-bridge.sh` 与 `memory-*.sh` 即使是 local bridge，也属于 **Distribution-included**。因为 hook 会直接引用它们，所以必须被 repo 跟踪。
- 只有当目录真的从 tree 中消失时，README 或 `Plans.md` 才能写“已删除”。
- “不参与分发”“兼容保留”“仅开发使用”这些说法，要严格对齐本文中的标签。

## Update Rule

出现以下任一情况时，这张表也必须在同一个 PR / commit 中同步更新。

1. 修改了 README 中 architecture / install / compatibility 的说明
2. 修改了 `.gitignore` 或 build script 的排除规则
3. 调整了 `commands/`、`mcp-server/` 等容易引起误解目录的定位
