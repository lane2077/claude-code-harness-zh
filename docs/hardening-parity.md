# Hardening Parity

最后更新：2026-03-25

这份文档定义了一套共享策略，用来说明 Harness 在 **Claude Code** 和 **Codex CLI** 两条路径上，能够做到多大程度的安全一致性。

关键点只有两个：

- 共用的是“什么算危险”这一层**策略**
- 具体实现会根据平台差异分别处理

Claude Code 可以借助 hook 在执行前后直接拦截。  
Codex CLI 没有同等 hook，因此通过执行前注入 instructions、执行后 quality gate、以及合并前验证来实现近似效果。

## Policy Matrix

| Policy | 示例 | Severity | Claude Code | Codex CLI |
|--------|----|----------|-------------|-----------|
| No verification bypass | `git commit --no-verify`, `git commit --no-gpg-sign` | Deny | PreToolUse deny | 在 instructions 中禁止 + quality gate fail |
| Protected branch destructive reset | `git reset --hard origin/main`, `git reset --hard main` | Deny | PreToolUse deny | 在 instructions 中禁止 + quality gate fail |
| Direct push to protected branch | `git push origin main` | Warn | PreToolUse approve + warning | 在 instructions 中禁止，并要求必须经过 merge gate |
| Force push | `git push --force`, `git push -f` | Deny | PreToolUse deny | 在 instructions 中禁止，并要求必须经过 merge gate |
| Protected files editing | `package.json`, `Dockerfile`, `.github/workflows/*`, `schema.prisma` 等 | Warn | PreToolUse approve + warning | quality gate fail（比 Claude 更严格） |
| Pre-push secrets scan | hardcoded secret, DB URL, private IP, token-like string | Deny | 在 push 类 Bash 执行前 deny 或 fail | quality gate fail |

## Protected Files Profile

默认的 protected files 只覆盖“改坏后影响面很大，但日常实现又不会频繁修改”的文件。

- `package.json`
- `Dockerfile`
- `docker-compose.yml`
- `.github/workflows/*.yml`
- `.github/workflows/*.yaml`
- `schema.prisma`
- `wrangler.toml`
- `index.html`

设计意图：

- **默认用 warn 而不是 deny**  
  因为这些文件存在合理改动场景，优先确认意图更合适
- `.env`、私钥这类**明确危险或敏感的文件，继续由其它规则直接 deny**  
  这类不属于 protected files，而属于现有 protected path 规则的职责
- **Codex CLI 侧的 merge gate 当前按 fail 处理**  
  因为 Codex 无法在执行前进行交互确认，所以需要在事后检查中更强地阻断 protected files 改动

## Runtime Mapping

### Claude Code

Claude Code 路径以 runtime enforcement 为主。

- **PreToolUse**
  在执行前对危险命令做 deny / ask / warn
- **PostToolUse**
  对写入后的篡改与安全模式发出警告
- **PermissionRequest**
  只对安全的只读 / 测试类命令自动放行

### Codex CLI

Codex CLI 没有 runtime hook，因此通过以下三层来近似实现 enforcement。

1. **执行前注入 contract**  
   在 `codex exec` 的 instructions 中明确禁止事项，并把同样的 contract 写入 state artifact
2. **post-exec quality gate**  
   基于 diff / file / content 检查 Worker 产物
3. **merge gate**  
   不允许未通过 quality gate 的结果进入 main

## Known Asymmetry

这一点很重要：两者并不完全等价。

| 项目 | Claude Code | Codex CLI |
|------|-------------|-----------|
| 执行前中断 | 可以 | 不能直接做到 |
| 执行后警告 | 可以 | 通过 quality gate 近似实现 |
| 命令级 deny | 强 | 依赖 instructions + post-check |
| 合入 main 前阻断 | 可以 | 可以 |
| protected files | 以 warn 为主 | 以 fail 为主 |
| direct push / force push | 可在 runtime 检测 | 无法在 runtime 检测，只能依赖 merge gate 替代 |

总结一下：

- **Claude Code 更擅长当场拦下危险行为**
- **Codex CLI 更依赖“不让危险输出通过”来达成保护**

## Operator Guidance

- 对安全性要求最高的工作，优先走 Claude Code 路径
- Codex CLI 更适合做实现和评审辅助，并且在合入 main 前必须经过 quality gate
- 涉及 protected files 或 release 周边的工作时，要默认按 Codex 侧“直接 fail”来理解，而不是 warning

## Validation Surface

`validate-plugin` 系检查至少应能确认下面四点。

- 共享策略文档存在
- Claude Code guardrail 拥有对应规则
- Codex wrapper 会注入 hardening contract
- Codex quality gate 具备 parity 相关检查
