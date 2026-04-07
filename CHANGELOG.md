# Changelog

Change history for claude-code-harness.

> **📝 Writing Guidelines**: Focus on user-facing changes. Keep internal fixes brief.

## [Unreleased]

## [3.17.0] - 2026-04-04

### 主题：Feature Table 对齐修复 + upstream 集成 + Claude/Codex parity 强化

**这一版把 Feature Table 里“写了但实际上不能用”的部分全部补平，同时吸收了 CC 2.1.87-2.1.90 的新能力，进一步提高了 Harness 在 Claude/Codex 两种上下文中的可靠性和可用度。**

---

### 为 harness-review 增加 `--dual` 标志

**新增 `--dual` 标志，可并行运行 Claude Reviewer 与 Codex Reviewer，通过不同模型视角提升评审质量。**

#### 1. 通过 `--dual` 执行双评审

**之前**：`/harness-review` 只会调用 Claude 的 Reviewer agent，评审视角被限制在单一模型内。若想获得 Codex 的第二意见，就必须手动额外运行 `scripts/codex-companion.sh review`。

**现在**：执行 `harness-review --dual` 时，Claude Reviewer 与 Codex Reviewer 会并行工作，系统会自动合并二者 verdict。只要其中任一方给出 `REQUEST_CHANGES`，整体结果就会变成 `REQUEST_CHANGES`。如果所在环境无法使用 Codex，则会自动回退到只运行 Claude，因此即使项目里没有 Codex 配置，也能安全使用。

```bash
# Claude + Codex 并行评审
harness-review --dual

# 原有 single-model 流程不变
harness-review
harness-review code
```

可以通过输出中的 `dual_review` 字段查看各模型的判定，以及当判定不一致时的原因。

---

### Claude Code 2.1.87-2.1.90 / Codex 0.118 集成

（补上 auto mode 拒绝追踪与 Breezing 安全阀，并借助 CC 侧 hook 修复提升 guardrail 可靠性）

#### 1. 通过 `PermissionDenied` hook 追踪 auto mode 拒绝

**CC 更新**：从 v2.1.89 开始，当 auto mode classifier 拒绝某个命令时，会触发 `PermissionDenied` hook。返回 `{retry: true}` 时，还能告诉模型该操作允许重试。

**Harness 中的利用方式**：新增 `permission-denied-handler.sh`，把拒绝事件记录到 `permission-denied.jsonl` 中作为 telemetry。若 Breezing Worker 被拒绝，Lead 会通过 `systemMessage` 收到通知，并据此考虑替代方案。借助 `agent_id` / `agent_type`，还能追踪“哪个 agent 因为什么被拒绝”。

#### 2. 补齐 defer permission decision 的文档

**CC 更新**：从 v2.1.89 开始，PreToolUse hook 返回 `"defer"` 时，无头会话会临时暂停，并在 `claude -p --resume` 恢复时重新评估该 hook。

**Harness 中的利用方式**：在 `hooks-editing.md` 中补充了 defer decision 的设计指引，并把它文档化为 Breezing Worker 遇到高风险、难判断操作时的安全阀。更具体的 defer 规则（例如写生产 DB、执行破坏性 git 操作等）计划在积累更多实际模式后再设计。

#### 3. 借助 PreToolUse exit 2 修复提升 guardrail 可靠性

**CC 更新**：v2.1.90 修复了 PreToolUse hook 在以 JSON stdout + exit code 2 方式返回阻止结果时的行为。此前这个模式存在“明明要阻止却没有真正阻止”的 bug。

**Harness 中的利用方式**：`pre-tool.sh` 在 deny 时正是使用这一模式，因此从 v2.1.90 开始，guardrail 的 deny 会更加可靠。这里不需要额外改代码，属于 CC 自动继承修复。

#### 4. CC 自动继承到的主要修复

- 修复 `--resume` prompt-cache miss（v2.1.90）：加快会话恢复
- 修复 autocompact thrash loop（v2.1.89）：连续 3 次失败后停止，并给出可操作错误
- 修复 Nested CLAUDE.md 重复注入（v2.1.89）：提升上下文效率
- 提升 SSE/transcript 性能（v2.1.90）：从 O(n²) 优化到 O(n)
- 修复 PostToolUse format-on-save（v2.1.90）：解决 hook 后 Edit / Write 失败
- 修复 Cowork Dispatch（v2.1.87）：提升团队通信稳定性

---

### 修复 Feature Table 对齐问题 + 落地未启用功能

#### 5. 修正 Feature Table 里的夸大表述（7 项）

把 Feature Table 中那些容易让人误以为“已经实现”的内容改成了符合实际状态的表述。包括：HTTP hooks → 仅提供模板、OTel → 仍是自定义 JSONL、Analytics Dashboard → 还在规划中、LSP → 属于 CC native、Auto Mode → 仅到 RP Phase 1、Slack → 未来支持、Desktop Scheduled Tasks → 属于 CC native。

#### 6. PostCompact WIP 復元

**之前**：在上下文压缩前只会提示“存在 WIP 任务”，但压缩后不会恢复这些信息，等于只是提醒一下，却没有真正帮上忙。

**现在**：PostCompact 会把 PreCompact 保存的 WIP 信息以 `systemMessage` 形式恢复出来，让任务状态在压缩之后仍然得以保留。

#### 7. Webhook 通知（TaskCompleted HTTP hook）

**之前**：Feature Table 写着“HTTP hooks 已实现”，但 `hooks.json` 里实际一个 `type: "http"` 都没有。

**现在**：只要设置 `HARNESS_WEBHOOK_URL`，任务完成时就能向 Slack / Discord / 任意 URL 发送通知；未设置时则静默跳过，保持 opt-in。

#### 8. 安全评审（`--security`）

**之前**：Feature Table 中写了 `/security-review`，但实际上并没有独立功能入口。

**现在**：通过 `harness-review --security` 可以启动专门针对 OWASP Top 10、认证 / 授权、数据暴露问题的评审，并使用更严格的安全专用 verdict 标准。

#### 9. 将 effort 传递给 Codex Worker

**之前**：在 Claude 侧，Lead 会根据任务复杂度自动注入 ultrathink，但 Codex Worker 一直固定停留在 medium effort。

**现在**：`calculate-effort.sh` 会根据文件数量、依赖关系、关键词和 DoD 条件计算分数，并把 effort 传给 Codex Worker，让复杂任务自动采用更高的 effort。

#### 10. OTel Span 送信

**之前**：`emit-agent-trace.js` 使用的是自定义 JSONL 格式，无法直接发送到 Datadog 或 Grafana。

**现在**：若设置 `OTEL_EXPORTER_OTLP_ENDPOINT`，就会以 OTel Span JSON 格式通过 HTTP POST 发送；未设置时则回退到原有 JSONL。

#### 11. 全面重写 harness-release 技能

这次做了整版重写，覆盖回归检查清单、明确“不通过 NPM 分发”、中日英 locale 说明、mirror 同步流程、SemVer 判定标准整合，以及 `--dry-run` / `--complete` / `--announce` 模式细化等内容。

## [3.16.0] - 2026-04-01

### 主题：Long-running harness hardening + team/release planning surfaces

**这一版把长时间运行场景下的 review / handoff / browser 验证进一步拉回主线，同时通过 team mode 的 issue bridge 和 release preflight，降低“开始做之前”和“准备发版之前”的不确定性。**

### Added

- 新增 opt-in 的 team mode 和 `scripts/plans-issue-bridge.sh`，让 `Plans.md` 在保持正本地位的同时，也能生成 tracking issue / sub-issue 的 dry-run payload
- 新增 `scripts/release-preflight.sh` 以及对应 docs / tests，让 `/harness-release --dry-run` 也能执行 vendor-neutral 的发布前检查
- 为 `harness-plan create` 增加 optional brief 规则，并新增 `scripts/generate-skill-manifest.sh`，让 UI/API brief 与 skill surface 可以生成 machine-readable manifest

### Changed

- 更新 `skills-v3` 中的 planning / release skill，把 team mode、pre-release verification、brief/manifest 入口整合进现有工作流
- 同步公开 skill mirror，让 Claude / Codex / OpenCode 三个分发面都使用同一套 planning / release surface

#### Before/After

| Before | After |
|--------|-------|
| 即使想把 `Plans.md` 中的任务共享给团队，也要每次临时思考 Issue 化规则和 payload 结构 | 现在可以通过 opt-in team mode，稳定地从 `Plans.md` 生成 tracking issue / sub-issue 的 dry-run payload |
| `/harness-release --dry-run` 以前依赖个人经验来判断该检查什么，repo 间 healthcheck 和 CI 状态也难以统一查看 | 现在 vendor-neutral 的 preflight script 会统一检查 working tree、CHANGELOG、env parity、healthcheck、CI 和 shipped surface residual |
| 过去没有把 UI/API 任务的 brief 或 skill surface 列表导出为机器可读格式的入口，比较、审计、自动文档生成都得手工准备输入 | 现在增加了 `design brief` / `contract brief` 规则和 `skill-manifest.v1` 生成入口，可以复用轻量补充资料和 manifest |

## [3.15.0] - 2026-03-28

### 主题：Claude 2.1.80-2.1.86 集成 + Codex/OpenCode mirror 对齐

**这一版一方面让 Claude 侧在“轻量”和“安全”上更进一步，另一方面也让 Codex 侧在重工作流启动质量和分发 mirror 一致性上更稳定。它不是简单追版本，而是把升级转化成了更强的实际可用性。**

---

#### 1. 用 Claude 的 reactive hooks 减少“前提变化却没察觉”的情况

**之前**：即使在更新了 `Plans.md` 或切到另一个 worktree 之后，也很容易继续沿用旧前提做事。即便创建了 background task，记录和复查线索也偏弱，所以任务越长、越容易发生上下文漂移。

**现在**：Harness 接入了 Claude Code 的 `TaskCreated` / `FileChanged` / `CwdChanged` hooks，由 `runtime-reactive.sh` 捕捉任务创建、Plans 更新、规则变更和 worktree 切换，并返回辅助上下文。即使工作途中前提发生变化，也更容易在下一步及时察觉。

```json
{"hook_event_name":"FileChanged","file_path":"Plans.md"}
→ "Plans.md 已更新。请在下一次实现或评审前重新读取最新任务状态。"
```

#### 2. 在不明显拖慢速度的前提下，把 Claude 侧权限流程调得更安全

**之前**：`PermissionRequest` 往往会触发得比较宽泛，即使是最终没有问题的 Bash，也会带来额外评估成本和提示噪音。另外，sandbox 启动失败后的继续执行，以及认证信息向 subprocess 传播，也是很容易被忽略的风险点。

**现在**：利用 Claude Code 2.1.85 的 conditional `if` field，把 permission hook 限定在 `git status`、`git diff`、`pytest`、`npm run lint` 这类更偏安全的 Bash 上。同时统一了 `Edit|Write|MultiEdit`，并在 `.claude-plugin/settings.json` 中增加 `sandbox.failIfUnavailable: true` 和 `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1`，兼顾轻量与安全。

```text
Bash(git status*) | Bash(pytest*) | Bash(npm run lint*)
→ permission hook 対象

Bash(危险命令)
→ 不再用过宽的 hook 无差别触发，而是交给现有 guardrail 处理
```

#### 3. 让 Codex / Claude 的重工作流从一开始就更容易进入“深思考”状态

**之前**：像 `harness-work`、`harness-review`、`harness-release` 这类重任务，在第一轮里到底该优先什么经常容易漂，导致质量很受提示写法影响。

**现在**：为 `skills-v3/`、Codex native mirror、OpenCode mirror 增加了 `effort` frontmatter，并在 `agents-v3/worker.md`、`reviewer.md`、`scaffolder.md` 里加入 `initialPrompt`。这样一来，评审更容易从 verdict 标准切入，实现更容易从 DoD 和验证策略切入，setup 也更容易从“不破坏现有资产”的前提切入。

```yaml
effort: high
initialPrompt: |
  先简要整理目标任务、DoD、候选变更文件和验证策略……
```

#### 4. 让规则作用范围和分发 mirror 更不容易坏、更容易维护

**之前**：rules 的 `paths:` 是单行字符串形式，可读性差，新增多个 glob 时也容易出错。另一方面，Codex/OpenCode mirror 即使和 source 有偏差，也常常导致修修补补时标准不一致，最后只能等 CI 红了再回头排查原因。

**现在**：把 rules template 和 `scripts/localize-rules.sh` 改成 YAML list 形式，使多个 glob 能用结构化方式维护。与此同时，也统一了 OpenCode build 与 Codex package 校验时对公开技能的策略，避免把内部专用技能混进 distribution mirror，从而让 CI 更稳定地保持绿色。

```yaml
paths:
  - "**/*.{test,spec}.{ts,tsx,js,jsx}"
  - "**/tests/**/*.*"
```

## [3.14.0] - 2026-03-25

### 主题：跨运行时质量强化 + Marketplace 修复

**统一 Claude Code 与 Codex 的质量 guardrail，并修复 Marketplace 安装时内存 hook 缺失的问题。**

---

#### 1. 统一跨运行时质量 guardrail

**之前**：Claude Code 侧已有的 guardrail（例如检测 `--no-verify`、警告对保护分支执行 `reset --hard` 等），在 Codex 侧并不存在，导致不同运行时的质量标准并不一致。

**现在**：在 `docs/hardening-parity.md` 中定义策略矩阵，并让 Claude Code hooks 与 Codex CLI quality gate 都使用同一套规则。`validate-plugin.sh` / `validate-plugin-v3.sh` 也补上了跨运行时自动验证。

- Guardrails: 覆盖 `--no-verify` / `--no-gpg-sign`、受保护分支上的 `git reset --hard`、直接向 `main`/`master` push 的警告，以及对受保护文件编辑的警告
- Codex parity: 在 `codex exec` 流程里注入运行时契约，在合并前校验 bypass 标志、受保护文件编辑和敏感信息混入

#### 2. 为 Codex AGENTS.md 补充规则细节

**之前**：Codex 侧的 `AGENTS.md` 没有写入 `.claude/rules/` 的详细内容，对 CC 更新策略和 v3 架构的引用也不完整。

**现在**：把 `cc-update-policy.md`、`v3-architecture.md`、`versioning.md` 的内容整合进 Codex AGENTS.md，让 Codex 用户也能直接看到规则细节。

### Fixed

- 修复了 Marketplace 安装时 `scripts/hook-handlers/memory-*.sh` 缺失，导致 SessionStart / UserPromptSubmit / PostToolUse / Stop hooks 报错的问题
- 将内存生命周期 hooks 统一收敛到单一 `memory-bridge.sh` 入口，解除对各个包装脚本路径的依赖
- 修复 `sync-plugin-cache.sh` 在 `CLAUDE_PLUGIN_ROOT` 直接指向插件根目录时的路径解析问题
- 增加了内存 hook 接线和 Marketplace 缓存同步的回归测试

## [3.13.0] - 2026-03-25

### 主题：Codex 原生支持 + 评审质量增强 + 记忆持久化

**让 Harness 的团队执行（breezing）也能在 Codex CLI 中直接使用，并通过自动检测 AI 残留提升评审质量。同时把会话间记忆持久化到 harness-mem，使恢复会话时能自动找回上次上下文。**

---

#### 1. Codex 原生技能（`skills-v3-codex/`）

**之前**：在 Codex CLI 里使用 `/harness-work` 或 `/breezing` 时，提示里仍带着 Claude Code 专用 API（`Agent()`、`SendMessage()`）的伪代码，Codex 的 LLM 无法正确解释。所谓“在 Codex 里自行脑补转换”的方式，会让实际执行存在明显报错风险。

**现在**：新增 `skills-v3-codex/` 作为 Codex 原生版本。它使用正确的 `spawn_agent` / `wait_agent` / `send_input` / `close_agent` API 签名重写，并落地了 `git worktree add` 做 Worker 隔离、`codex exec -C/-o` 指定工作目录和获取 verdict。该方案已经通过 Codex 自己进行的 5 轮评审并拿到 APPROVE。

部署到用户级目录（`~/.codex/skills/`）后，就可以在任意项目中直接使用。

```
~/.codex/skills/
├── harness-work → skills-v3-codex/  [CODEX NATIVE]
├── breezing     → skills-v3-codex/  [CODEX NATIVE]
├── harness-plan → skills-v3/        [shared]
└── ...他5件     → skills-v3/        [shared]
```

**与 Claude Code 版的主要差异**：

| 项目 | Claude Code | Codex 原生版 |
|------|-------------|-----------------|
| Worker spawn | `Agent(subagent_type="worker")` | `spawn_agent({message, fork_context})` |
| 修复指令 | `SendMessage(to: agentId)` | `send_input({id, message})` |
| Worktree 隔离 | `isolation="worktree"` 自动处理 | `git worktree add` 手动处理 |
| 评审 | Codex exec → Reviewer agent 回退 | 仅 `codex exec -o <file>` |
| 模式升级 | 任务数达到 4 个自动升级 | 只在显式指定 `--breezing` 时升级 |

#### 2. AI Residuals 评审门（Phase 29.0）

**之前**：AI 生成的 mockData、dummy、localhost、TODO 之类残留有时会绕过评审，最后把“能跑但不能发布”的代码合进主线。

**现在**：在 `harness-review` 中加入第 5 个评审视角“AI Residuals”。`scripts/review-ai-residuals.sh` 会对 diff 做静态扫描，并按严重级别（minor / major）分类这些残留；相关测试 fixture 也已经补上。

```bash
# 检测目标示例
mockData, dummyUser, localhost:3000, TODO:, FIXME,
test.skip, describe.skip, hardcoded API keys
```

#### 3. harness-mem 会话记忆持久化（Phase 27.1.4-5）

**之前**：一旦关闭 Claude 会话，该会话中学到的上下文和决策就会丢失，下一次只能从头再来。

**现在**：把 Claude 的 SessionStart / UserPromptSubmit / Stop hooks 接到了 harness-mem runtime。会话开始时会自动展示基于上次记忆生成的“Continuity Briefing”，会话结束时则把记忆持久化保存。

- 用 `scripts/lib/harness-mem-bridge.sh` 抽象 harness-mem API 调用
- 在 `session-init.sh` / `session-resume.sh` 中整合 continuity briefing
- 增加 memory lifecycle 回归测试（wiring、bridge、integration）

## [3.12.0] - 2026-03-21

### 主题：work / Breezing 全链路自动化

**实现了从技能触发到提交与汇报都尽量不需要人工介入的一体化自动流程。借助 Codex exec 的评审循环与带阈值标准的 verdict 判定，兼顾了质量与收敛性。**

---

#### 1. Plans.md 自动登记（Phase A）

**之前**：如果 `Plans.md` 不存在，harness-work 会直接报错停止。即使对话里已经讲清了需求，只要它没写进 `Plans.md`，系统也不会发现，必须靠手工补录。

**现在**：如果 `Plans.md` 不存在，就会自动调用 `harness-plan create --ci` 生成。系统还会从对话中检测动作动词（如“新增”“修复”等），把尚未记录的任务按 v2 格式自动补进 Plans.md。

#### 2. Codex exec 评审循环（Phase B）

**之前**：Solo / Parallel 模式里没有真正的评审阶段，基本只有 Worker 的自检。Breezing 模式虽然有 Reviewer agent 独立评审，但修复循环仍然需要人工批准。

**现在**：所有模式都会在实现完成后自动执行评审。结构上采用两段式：优先用 Codex exec，失败时回退到内部 Reviewer agent。遇到 `REQUEST_CHANGES` 时，会自动修复并重新评审，最多 3 轮。

#### 3. 评审阈值标准（Phase B 增补）

**之前**：由于评审比较自由，哪怕只是 minor 级别的改进建议也可能返回 `REQUEST_CHANGES`，导致评审循环迟迟无法收敛。

**现在**：会在评审 prompt 中显式传入 4 级阈值标准（critical / major / minor / recommendation）。只有 critical / major 才能触发 `REQUEST_CHANGES`，minor / recommendation 一律视为 `APPROVE`。作用域之外的意见（如外部工具限制）也不会影响 verdict。

#### 4. 增强版完成汇报（Phase C）

**之前**：任务完成后的汇报只有很简短的文本，例如 `Progress: Task N/M 完了`。

**现在**：提交后会自动输出一份视觉化摘要，用盒状结构展示“做了什么”“发生了什么变化（Before / After）”“变更文件”“剩余任务（联动 Plans.md）”。在 Breezing 模式中，还会在所有任务完成后给出统一汇总。

#### 5. 统一 codex exec 标志

**之前**：所有技能和脚本都还在使用旧标志 `-a never`（已在 codex-cli 0.115.0 废弃），导致 `codex exec` 一执行就直接报错退出。

**现在**：全部统一改为 `--full-auto`。同时把 `$TIMEOUT` 展开也修成 `${TIMEOUT:+$TIMEOUT N}` 的安全写法。用于评审的 `codex exec` 还会强制使用 `--sandbox read-only`，不给写权限。

#### 6. platform copy 完全同步

**之前**：主 `skills/` 与 platform copy（`codex/.codex/skills/`、`opencode/skills/`、`skills-v3/`）依赖手工同步，因此很容易发生漂移。

**现在**：本次改动已经让所有 platform copy 与主版本完全同步。`harness-review` 的 `BASE_REF` 支持、`breezing` 的 Review Policy 等也都同步到了所有副本里。

#### 7. 实现 Breezing 评审循环（Phase F）

**之前**：在 Breezing 模式中，Worker 会先直接往 `main` 提交，然后 Reviewer 再评审。这样一来，即使出现 `REQUEST_CHANGES`，代码也已经提交，修复循环从结构上就不成立。

**现在**：改成 Worker 只在自己的 worktree 里提交，Lead 在评审通过后再把结果 cherry-pick 到 `main`。
- Worker: 在 `mode: breezing` 下于 worktree 内提交 commit，并向 Lead 返回 `{commit, worktreePath}`
- Lead: 使用 Codex exec / Reviewer agent 进行评审，若为 APPROVE 则执行 `git cherry-pick`
- REQUEST_CHANGES: Lead 用 SendMessage 向 Worker 下发修复指令 → Worker 执行 amend → 再评审（最多 3 次）
- Phase C: Lead 基于 `git log` + Plans.md 生成 Breezing 汇总报告

Worker 的输出 JSON 里新增了 `worktreePath` / `summary` 字段。
Plans.md 的更新也统一由 Lead 管理（Worker 在 breezing 模式下不再直接编辑 Plans.md）。

## [3.11.0] - 2026-03-20

### 主题：Claude Code v2.1.77〜v2.1.79 集成 + “禁止只写不做”的质量升级

**整合 CC 最新版本，并从结构上解决在自评中暴露出的“只写进文档、却没有真正落地”的问题。同时补上 StopFailure 日志与通知机制，并把 Effort 动态注入、Sandbox 自动配置的设计原则写进 SKILL.md 和 agent 定义。**

---

#### 1. Claude Code v2.1.77〜v2.1.79 集成

把 21 项新功能与修复补进 Feature Table，并写清它们在 Harness 中的使用方式。

##### 1-1. 支持 `StopFailure` hook 事件

**CC 更新**：v2.1.78 新增 `StopFailure` 事件，用于捕捉因 API 错误（如限流 429、认证失败 401 等）导致的会话停止失败。

**Harness 中的利用方式**：新增 `stop-failure.sh` handler，把错误信息写入日志（设置了 `${CLAUDE_PLUGIN_DATA}` 时使用项目级作用域，否则写入 `.claude/state/stop-failures.jsonl`）。可用于事后分析 Breezing Worker 因限流导致的停止失败。

##### 1-2. 明确 PreToolUse `allow` / `deny` 的优先级

**CC 更新**：v2.1.77 引入了一项安全修复，即使 PreToolUse hook 返回 `allow`，`settings.json` 中的 `deny` 规则仍然优先生效。

**Harness 中的利用方式**：在 `hooks-editing.md` 中补上版本注记，并明确了设计 guardrail 时的优先级原则，使 `deny: ["mcp__*"]` 这类模式成为推荐写法。

##### 1-3. 为 Feature Table 补充 v2.1.77〜v2.1.79（21 项）

**CC 更新**：包括 Output token 扩展到 64k/128k、`allowRead` sandbox、废弃 Agent `resume` 并迁移到 `SendMessage`、`/branch` 重命名、`${CLAUDE_PLUGIN_DATA}` 变量、Agent `effort` frontmatter 等。

**Harness 中的利用方式**：已将全部条目补进 `CLAUDE.md` 的 Feature Table 和 `docs/CLAUDE-feature-table.md`，并详细说明每项能力在 Harness 中的用法与影响。

### Changed

- 将 session-control 技能的 description 从 `/fork` 更新为 `/branch`（对应 v2.1.77 重命名）
- 在 hooks-editing.md 的事件类型列表中新增 `StopFailure`、`ConfigChange`
- 在 hooks-editing.md 中补充 v2.1.77+ 的 PreToolUse 优先级说明，以及 v2.1.78+ 的 StopFailure 注记
- 在 `core/src/types.ts` 的 `SignalType` 中新增 `stop_failure`
- 在 `.claude-plugin/settings.json` 中新增 `mcp__codex__*` 的 deny 规则（v2.1.78 推荐模式）
- 在 `codex-cli-only.md` 中增加 settings.json deny 模式的推荐章节
- 让 `stop-failure.sh`、`notification-handler.sh` 的状态保存路径支持 `${CLAUDE_PLUGIN_DATA}`（并带回退）
- 在 Worker / Reviewer agent 定义中增加 `effort: medium` 字段（对应 v2.1.78 官方支持）
- 在 `harness-setup/SKILL.md` 中新增环境变量参考（如 `CLAUDE_PLUGIN_DATA`、`ANTHROPIC_CUSTOM_MODEL_OPTION`）

### Added

#### Phase 28.0: “禁止只写不做” guardrail 技能

**之前**：每次 CC 更新后，经常只是把内容抄到 Feature Table 里，却没有真正变成“Harness 的附加价值”。在一次 3 agent 并行评审中，21 个条目里有 14 个被判定为“只写了，没真正落地”。

**现在**：`skills/cc-update-review/`（非分发、仅内部使用技能）会在整合 CC 更新时，自动把全部 Feature Table 条目分为 A/B/C 三类。一旦检测到 B 类（只写不做），就会强制要求给出实施方案。这套规则已写入 `.claude/rules/cc-update-policy.md`。

#### Phase 28.1: 增加 StopFailure 自动恢复设计

**之前**：在 Breezing 中，如果 Worker 因 429 限流挂掉，通常只会留下一条日志。Lead 和人类都很可能没意识到，结果是 Worker 悄悄消失。

**现在**：在 `breezing/SKILL.md` 中加入了 StopFailure 自动恢复流程设计。429 → 指数退避（30s / 60s / 120s）+ 使用 `SendMessage` 自动恢复 Worker；401 → 通知用户；500 → 在 Plans.md 中记录 blocker。`stop-failure.sh` 也已经实现了在检测到 429 时，通过 `systemMessage` 通知 Lead。

#### Phase 28.2: 增加 Effort 动态注入设计

**之前**：Worker / Reviewer 的 `effort: medium` 是固定值，harness-work 的评分逻辑（≥3 自动触发 ultrathink）与 Agent frontmatter 里的 `effort` 字段并没有真正连起来。

**现在**：在 `harness-work/SKILL.md` 中补充了“评分 → 注入 effort”的流程设计；在 `agents-v3/worker.md` 中补充了接收动态 effort 与事后记录的步骤。Worker 会在任务结束时把 `effort_applied`、`effort_sufficient`、`turns_used` 记录进 agent memory，用来提升后续评分精度。

#### Phase 28.3: 增加日志可视化 + Sandbox 模板

**之前**：`stop-failures.jsonl` 里虽然在持续积累日志，但几乎没有查看手段；Reviewer 也缺乏明确的 sandbox 配置，甚至存在连 `.env.example` 都无法读取的环境。

**现在**：已经实现 `scripts/show-failures.sh`，可按错误码和时间段输出汇总；同时也在 `.claude-plugin/settings.json` 中加入了 `sandbox.allowRead` 模板（例如 `.env.example`、`docs/**` 等）。此外，`harness-setup init` 也在 SKILL.md 中补上了按项目类型自动生成 sandbox 配置的步骤。

---

- `scripts/hook-handlers/stop-failure.sh` — StopFailure hook handler（包含 429 时的 `systemMessage` 通知）
- `skills/cc-update-review/SKILL.md` — 用于 CC 更新整合的质量 guardrail 技能（非分发）
- `.claude/rules/cc-update-policy.md` — 为 Feature Table 新增条目设定质量策略
- 在 hooks.json（两个文件）中补上 `StopFailure` 事件定义
- 在 `tests/validate-plugin.sh` 中增加 `claude plugin validate` 步骤（仅在 v2.1.77+ 可用时执行）
- 在 `.claude-plugin/settings.json` 中增加 `sandbox.allowRead` 模板

## [3.10.6] - 2026-03-19

### 主题：面向插件用户的质量改进

**修复 `claude plugin install` 之后会遇到的致命错误与 UX 问题，对应 Issue #64、#65。**

---

### Fixed

#### 0-1. 修复插件安装后 hooks 因 `MODULE_NOT_FOUND` 全部失效的问题（Issue #64）

**之前**：由于 `core/dist/` 被 `.gitignore` 排除了，用户执行 `claude plugin install` 后的环境里根本没有编译好的 JavaScript，导致所有 hooks（PreToolUse / PostToolUse / PermissionRequest）都会因 `MODULE_NOT_FOUND` 立即失败。结果就是 guardrail engine（R01-R09）被彻底禁用，这是一个致命问题。

**现在**：已取消 `.gitignore` 对 `/core/dist/` 的排除，并把构建产物 JS 一并提交进仓库。这样一来，插件安装完成后 hooks 就能立即正常工作。

#### 0-2. 修复 PostToolUse HTTP hook 默认报错的问题（Issue #65）

**之前**：`hooks.json` 默认启用了一个发往 `localhost:9090` 的 metrics HTTP hook。对于没有启动 metrics 服务器的用户来说，每次执行 `Write` / `Edit` / `Bash` / `Task` 都会看到 connection refused 错误，甚至还会额外引入最多 5 秒延迟。虽然 CHANGELOG 里把它写成“模板”，但实际上它是默认启用的。

**现在**：已把 HTTP hook 条目从 `hooks.json` 中移除，并改放到 `docs/examples/hooks-metrics-http.json` 作为模板。默认状态下不会再报错；需要 metrics 联动的用户可以自行参考模板加入到自己的 `hooks.json`。

#### 0-3. 删除损坏的 `codex-review` 符号链接

**之前**：`skills-v3/extensions/codex-review` 指向 `../../skills/codex-review`，但目标目录 `skills/codex-review/` 并不存在，因此它实际上是一个 broken symlink。

**现在**：已删除这个损坏的符号链接。等 `codex-review` 功能真正实现后，再重新加回去。

#### 0-4. 修复 `plugin.json` 与 `marketplace.json` 的许可证不一致问题

**之前**：`plugin.json` 里写的是 `"license": "MIT"`，而 `marketplace.json` 却写成了 `"license": "Proprietary"`，两者相互矛盾。

**现在**：已把 `marketplace.json` 的许可证统一为 `"MIT"`。

### Changed

#### 1. 将 agent 的 `disallowedTools` 统一为官方命名

**之前**：Worker / Reviewer / Scaffolder 的 `disallowedTools` 里仍在使用旧名称 `[Task]`。虽然 CC v2.1.63 之后 Task 工具已经重命名为 Agent，`Task` 仍可作为别名工作，但官方文档已经全面统一使用 `Agent`。

**现在**：已把所有 agent 定义中的 `disallowedTools` 更新为 `[Agent]`，从而与官方文档保持一致，也为未来可能移除别名做好准备。

### Added

#### 2. 为 Notification handler 增加 `elicitation_dialog` 支持

**之前**：CC v2.1.76 新增的 MCP Elicitation 通知类型 `elicitation_dialog`，在 Notification handler 中并没有被单独识别。虽然 `Elicitation` hook 的自动跳过已经实现，但 Notification 侧的日志捕获还不完整。

**现在**：`notification-handler.sh` 已增加对 `elicitation_dialog` 的检测。这样一来，如果 Breezing 的后台 Worker 遇到 MCP Elicitation，就会像 `permission_prompt` 一样被记入日志，便于事后分析 Elicitation 的发生情况。

#### 3. 把 `harness-ops` Output Style 作为插件组件加入

**之前**：Feature Table 提到过 `harness-ops` 输出风格，但仓库里实际上并没有对应样式文件。同时 `plugin.json` 也没有配置 `outputStyles` 字段，因此根本无法随插件一起分发。

**现在**：新增 `output-styles/harness-ops.md`，定义了适用于 Plan / Work / Review 各阶段的结构化输出风格。同时在 `plugin.json` 中加入 `outputStyles: "./output-styles/"`，让它能随插件自动分发。用户可通过 `/config` → Output style 选择 `Harness Ops`。

## [3.10.5] - 2026-03-15

### 主题：让 `set-locale.sh` 支持 `skills-v3`

**修复 `set-locale.sh` 漏掉 `skills-v3/` 目录这一问题。**

---

### Fixed

#### 1. 修复 `set-locale.sh` 不处理 `skills-v3/` 的问题

**之前**：即使执行 `scripts/i18n/set-locale.sh ja`，`skills-v3/` 目录中的 `SKILL.md` 依然会把 `description` 保持在英文。`skills/`、`codex/.codex/skills/`、`opencode/skills/` 都会被处理，唯独 v3 架构下新增的 `skills-v3/` 被漏掉了。

**现在**：在 `process_skill_dir` 的调用中加入了 `skills-v3/`，这样 4 个目录都可以一次性一起切换。

### Changed

- `.gitignore`：将 `.superset/`、`skills/x-announce/` 加入忽略列表

## [3.10.4] - 2026-03-15

### 主题：agent 安全限制与 Notification hook 实装

**为所有子 agent 引入 `maxTurns` 安全阀，防止失控；同时也把原本只停留在文档中的 Notification hook 真正实现出来。**

---

### Added

#### 1. 通过 `maxTurns` 防止 agent 失控

**之前**：Worker / Reviewer / Scaffolder 这 3 个 agent 都没有设置轮次上限。一旦进入无限循环或过度探索，就可能一直跑到上下文耗尽，导致 token 成本失控。

**现在**：已按照 CC 官方文档建议，为所有 agent 的 frontmatter 增加 `maxTurns`。其中 Worker 为 100（适合复杂实现任务）、Reviewer 为 50（只读分析）、Scaffolder 为 75（中等复杂度）。达到上限时，Lead 仍可回收中间结果继续判断；配合 `bypassPermissions` 时，这也能作为失控时的安全阀。

#### 2. 实现 `Notification` hook handler

**之前**：虽然 `hooks-editing.md` 和 Feature Table 都写了 `Notification` 事件，但 `hooks.json` 中根本没有注册 handler。在 26 个 hook 事件里，它是唯一一个“文档有、实现没有”的失配项。

**现在**：新增 `notification-handler.sh`，并把它注册到 hooks.json 的两个文件（source + distribution）中。它会把 `permission_prompt` / `idle_prompt` / `auth_success` 等通知事件写入 `.claude/state/notification-events.jsonl`。尤其是对 Breezing 后台 Worker 触发的 `permission_prompt`，现在终于可以做事后分析。

#### 3. 将 `/context` 命令补进 Feature Table

**之前**：CC v2.1.74 新增的 `/context` 命令（用于可视化上下文消耗并给出优化建议）并没有出现在 Feature Table 中。

**现在**：它已经被补进 `CLAUDE.md` 的概要表和 `docs/CLAUDE-feature-table.md` 的详细章节，对于定位长时间 Breezing 会话中频繁 compaction 的原因很有帮助。

## [3.10.3] - 2026-03-14

### Changed

- release metadata updates are now release-only: normal PRs should leave `VERSION` and `.claude-plugin/plugin.json` untouched and record changes under `[Unreleased]`
- pre-commit and CI now validate release metadata consistency without auto-bumping patch versions on ordinary code changes
- README and README_ja now use the GitHub latest release badge instead of hardcoded per-version badge URLs
- `.claude/rules/hooks-editing.md` now documents `SessionEnd` timeout guidance and `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` so the PR61 docs fix can be merged without carrying release metadata drift
- Codex workflow docs now standardize on `$harness-plan`, `$harness-sync`, `$harness-work`, `$breezing`, and `$harness-review`, and setup scripts archive removed legacy Harness skills from `~/.codex/skills`

### Added

#### 1. Feature Table に公式ドキュメント由来の 9 機能を追加

**今まで**: Claude Code 公式ドキュメント（60+ ページ）に記載されている `--remote` / Cloud Sessions、`/teleport`、`CLAUDE_CODE_REMOTE`、`CLAUDE_ENV_FILE`、Slack Integration、Server-managed settings、Microsoft Foundry、`PreCompact` hook、`Notification` hook event が Feature Table に未登録だった。

**今後**: `docs/CLAUDE-feature-table.md` に 9 エントリを追加（概要テーブル + 機能詳細セクション）。`CLAUDE.md` にも高インパクトな 4 項目を反映。各機能の Harness での活用方法、コード例、前提条件を詳細に記述。

#### 2. session-env-setup.sh にクラウドセッション検出を追加

**今まで**: `session-env-setup.sh` はローカル環境前提で、クラウドセッション（`--remote` 実行時）かどうかを判定する手段がなかった。

**今後**: `CLAUDE_CODE_REMOTE` 環境変数を `HARNESS_IS_REMOTE` として `CLAUDE_ENV_FILE` に永続化。他のフックハンドラがクラウド vs ローカルの条件分岐を行えるようになった。

#### 3. hooks-editing.md に PreCompact / Notification イベントを追加

**今まで**: hooks-editing.md の Event Types 一覧に `PreCompact` と `Notification` が記載されておらず、開発者が新しいフックを追加する際に参照できなかった。

**今後**: Event Types JSON ブロックに `PreCompact`（コンテキスト圧縮前の状態保存）と `Notification`（通知発火時のカスタムハンドラ）を追加。Harness では `PreCompact` はすでに実装済み（command + agent の 2 層構成）。

#### 4. Codex command surface 整理 + stale skill cleanup

**今まで**: Codex 側では `$work` / `$plan-with-agent` / `$verify` など旧 command surface が文書上に残り、`~/.codex/skills` にも update 後の legacy Harness skill が残留して一覧を汚すことがあった。

**今後**:

- **Codex docs**: 主導線を `$harness-plan`, `$harness-sync`, `$harness-work`, `$breezing`, `$harness-review` に統一
- **setup scripts**: `scripts/setup-codex.sh` / `scripts/codex-setup-local.sh` が、現在 ship されていない legacy Harness skill を backup へ退避
- **test coverage**: `tests/test-codex-package.sh` と `validate-plugin-v3.sh` で `harness-sync` surface、native multi-agent 文言、legacy skill cleanup の回帰を追加

#### 5. Claude Code 2.1.76 統合

将 Claude Code 2.1.76 的新能力整合进 Harness，并把 Feature Table 的版本标记从 `2.1.74+` 更新到 `2.1.76+`。

##### 5-1. 自动处理 MCP Elicitation

**CC 更新**：MCP 服务器（如 GitHub、Slack 等外部工具连接）现在可以在任务执行过程中向用户“提问”（Elicitation）。例如让用户填写“你要 push 到哪个仓库？”之类的表单。同时还新增了两个 hook 事件：`Elicitation`（提问前）与 `ElicitationResult`（回答后）。

**Harness 中的利用方式**：由于 Breezing 的 Worker 在后台执行，无法响应 MCP 弹出的提问表单；如果放着不管，Worker 就会卡死。为此新增了 `elicitation-handler.sh`，使 Breezing 会话中自动跳过 elicitation，而普通会话则照常放行给用户回答；`elicitation-result.sh` 负责记录结果日志。

##### 5-2. 利用 PostCompact 重新注入上下文

**CC 更新**：新增了会在上下文压缩（compaction）**完成之后**触发的 `PostCompact` hook，它与已有的 `PreCompact`（压缩前）成对出现。

**Harness 中的利用方式**：长会话发生压缩后，“当前到底在做哪个任务”这件事很容易变模糊。为此新增了 `post-compact.sh`，在压缩后自动重新注入 Plans.md 中的 WIP / TODO 任务状态。通过 PreCompact（保存状态）→ PostCompact（恢复状态）的对称结构，保持工作上下文连续。

##### 5-3. 提升 Worktree 的速度与稳定性

**CC 更新**：带来了 3 项改进。其一是用 `worktree.sparsePaths` 让大型仓库在创建 worktree 时只 checkout 必要目录；其二是通过直接读取 git refs 提升 `--worktree` 启动速度；其三是自动清理中断并行执行后遗留的 stale worktree。

**Harness 中的利用方式**：这会缩短 Breezing 同时拉起多个 Worker 时的启动耗时，也不再需要手动删除 stale worktree。对应的使用说明已经补充到 `breezing/SKILL.md` 和 `harness-work/SKILL.md` 中。

##### 5-4. 会话命名与 Effort 动态控制

**CC 更新**：现在可通过 `-n` / `--name` 给会话设置显示名称，也可以在会话中使用 `/effort` 命令切换思考深度（low / medium / high）。

**Harness 中的利用方式**：为 Breezing 会话设置 `breezing-{timestamp}` 形式的名称，便于快速识别；同时也能把 harness-work 的多因素评分（按任务复杂度自动调整 effort）和手动 `/effort` 切换结合使用。

##### 5-5. 保留后台 agent 的部分结果

**CC 更新**：后台 agent 即使被 kill（例如超时或手动停止），其中途产生的结果也会保留在上下文里；以前则是全部丢失。

**Harness 中的利用方式**：即使 Breezing 的 Worker 中途停掉，Lead 也可以接手部分成果，再转交给其他 Worker 继续推进，从而减少“全部重做”的成本。

##### 5-6. 自动压缩 circuit breaker

**CC 更新**：自动压缩现在引入了 circuit breaker，连续失败 3 次后就会停止，以防止无限重试浪费 token。

**Harness 中的利用方式**：这与 Harness 里的“3 次规则”（例如 CI 失败最多试 3 次）保持同样设计思路，也能降低长时间 Breezing 会话中出现意外成本上升的风险。

##### 5-7. `--plugin-dir` 的破坏性变更

**CC 更新**：`--plugin-dir` 现在只接受单一路径。若要传多个目录，必须改成重复写法：`--plugin-dir path1 --plugin-dir path2`。

**对 Harness 的影响**：单独使用 Harness 插件时没有影响；只有在同时使用多个插件时，才需要调整命令写法。

---

## [3.10.2] - 2026-03-12

### 主题：TaskCompleted finalize 加固 + Claude Code 2.1.74 docs/README 对齐

**在全部任务完成的那一刻就提前执行 `harness-mem` finalize，从而提高安全性；同时把适配 Claude Code 2.1.74 的 feature docs / README / 兼容性快照一路同步到 release metadata。此前因缺少 version bump 而失败的 `validate-plugin`，这次也作为正确的 patch release 一并修复。**

---

#### 1. 加固基于 TaskCompleted 的 finalize

**之前**：会话收尾主要依赖 Stop 阶段，因此在“最后一个任务已完成，但 Stop 之前进程就掉了”的情况下，`harness-mem` 侧就可能漏掉完成记录。

**现在**：`task-completed.sh` 一旦检测到“完成数 >= 总任务数”，就会立刻通过 `work_completed` 调用一次 `/v1/sessions/finalize`。同时补充了从 `session.json` 中回退获取 `session_id` / `project_name`、通过成功 marker 保证幂等、支持用 `HARNESS_MEM_BASE_URL` 做可测试化，以及在 API 不可达时静默跳过。

#### 2. 增加 finalize 回归测试

**之前**：虽然已经有 fix proposal 相关测试，但并没有专门的 fixture 去直接验证“只在最后一个任务时 finalize”“不会重复 finalize”“session_id 无法解析时要 skip”这几件事。

**现在**：新增 `tests/test-task-completed-finalize.sh`，独立验证 TaskCompleted hook 触发 finalize 的条件和安全边界。结合原有的 `tests/test-fix-proposal-flow.sh`，现在既能回归检查进度控制，也能回归检查完成确认。

#### 3. 同步 Claude Code 2.1.74 的 docs / README / compatibility

**之前**：`docs/CLAUDE-feature-table.md` 已经开始吸收 2.1.74 的功能，但 README 的功能摘要仍停留在 `2.1.71+`，兼容性文档里的 latest verified snapshot 也还停留在 `2.1.69` / plugin `3.6.0`。

**现在**：已将 feature table 统一更新到 `2.1.74+`，并按当前实测结果更新了 README 英文 / 日文版及 `docs/CLAUDE_CODE_COMPATIBILITY.md`。`modelOverrides`、`autoMemoryDirectory`、`CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS`、full model ID 支持等 2.1.73〜2.1.74 的关键能力也都进了摘要。

#### 4. 将 Release metadata 提升到 3.10.2

**之前**：提交 `4239d542` 明明包含代码修改，但 `VERSION` / `plugin.json` / README badge / CHANGELOG 仍停留在 `3.10.1`，导致 GitHub Actions 的 `validate-plugin` 因缺少 version bump 而失败。

**现在**：已将 `VERSION`、`.claude-plugin/plugin.json`、README 英日文版的 version badge，以及 CHANGELOG compare links 统一更新到 `3.10.2`，使其恢复到可作为 patch release 发布的状态。

---
## [3.10.1] - 2026-03-12

### 主题：深入整合 Claude Code 官方文档 —— 新增 12 项功能 + Auto Mode rollout 梳理 + 强化 SubagentStart/Stop matcher

**通过细读 60 多页官方文档，找出了 12 项此前未追踪的能力并补进 Feature Table。同时将 Auto Mode 拆分为 shipped default 与 rollout target 两层来表达，并为 SubagentStart / SubagentStop hooks 增加按 agent type 区分的 matcher，从而能分别追踪 Worker / Reviewer / Scaffolder / Video Generator 的启动与停止。**

---

#### 1. 强化 SubagentStart/SubagentStop matcher

**之前**：`SubagentStart` / `SubagentStop` hooks 对所有 agent 都一律启动 `subagent-tracker`。而 `team-composition.md` 中还错误写着“SubagentStart: 未实现”。

**现在**：新增了按 agent type 区分的 matcher（`worker`、`reviewer`、`scaffolder`、`video-scene-generator`）。现在可以分别追踪不同 agent 的启动 / 停止，并按角色收集指标；`team-composition.md` 中的 Quality Gate Hooks 表也已按真实情况更新。

#### 2. 为 Feature Table 新增 12 项功能

**之前**：像 Chrome Integration、LSP 服务器集成、Task Dependencies、`/btw`、Plugin CLI 命令组等写在官方文档里的能力，并没有进入 Feature Table。

**现在**：已把以下能力补进 Feature Table（概要表 + 功能详细章节）：
- Chrome Integration (`--chrome`, beta)
- LSP 服务器集成 (`.lsp.json`)
- SubagentStart/SubagentStop matcher
- Agent Teams: Task Dependencies
- `--teammate-mode` CLI フラグ
- `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`
- `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`
- `cleanupPeriodDays` 設定
- `/btw` 侧向问题
- Plugin CLI コマンド群
- Remote Control 增强
- agent frontmatter 中的 `skills` 字段

#### 3. 更新 CLAUDE.md 的 Feature Table 摘要

**之前**：`CLAUDE.md` 的摘要表中并没有包含 Chrome Integration、LSP、matcher、Task Dependencies 等能力。

**现在**：已将其中影响最大的 6 项加入到 `CLAUDE.md` 的摘要表中。

#### 4. 梳理 Breezing 中的 Auto Mode rollout

**之前**：Auto Mode 的说明跑在实现前面，读起来像是 Breezing 已经把它当作默认行为了。

**现在**：明确保留 `bypassPermissions` 作为 shipped default，把 `--auto-mode` 重新定义为“只在兼容父会话中可试用的 opt-in rollout”。项目模板与 frontmatter 中也继续保留官方文档中已有的 `bypassPermissions`。

---

## [3.10.0] - 2026-03-11

### 主题：将 Claude Code 文档中的 10 项能力整合进 Harness + 实现 Status Line

**把 Claude Code 官方文档中的新能力（Sandboxing、Model Configuration、Checkpointing、Code Review、Status Line 等）整合进 Feature Table，并新增 Harness 专用状态栏脚本。**

---

#### 1. 整合 Sandboxing（`/sandbox`）

**之前**：Worker 的 Bash 命令主要依赖 `bypassPermissions` + hooks 控制，而操作系统级的文件系统 / 网络隔离并未进入 Harness 的使用指南。

**现在**：将 Claude Code 原生 Sandboxing（macOS Seatbelt / Linux bubblewrap）定位为 `bypassPermissions` 的**补充层**，并在 `team-composition.md` 中补上了 Phase 0→1→2 的逐步导入计划，为 Worker 的 Bash 逐步加上 OS 级安全边界。

#### 2. 3 项 Model Configuration 能力

**之前**：Worker / Reviewer 的模型都固定写死在 agent 定义里的 `model: sonnet`，Lead 也用单一模型同时承担 Plan 与 Execute。

**现在**：
- **`opusplan` 别名**：Lead 会话中可在 Plan 时自动切到 Opus，Execute 时切回 Sonnet
- **`CLAUDE_CODE_SUBAGENT_MODEL`**：可通过环境变量统一指定全部子 agent 的模型（对 CI 控制成本很有帮助）
- **`availableModels`**：用于企业环境中的模型治理

#### 3. 支持 Checkpointing（`/rewind`）

**之前**：会话中一旦文件编辑结果不理想，就只能手动 `git revert`，或者干脆从头再来。

**现在**：可通过 `Esc+Esc` 或 `/rewind` 回退到会话中的任意一点，并结合“从这里开始总结”选择性回收冗长调试会话占用的上下文窗口。这非常适合在 `harness-work` 的自评阶段做更安全的探索。

#### 4. 对接 Code Review（managed service）

**之前**：Harness 的 `harness-review` 只支持本地 agent 做代码评审。

**现在**：已把 Anthropic 基础设施上的多 agent PR review（面向 Teams / Enterprise 的 Research Preview）补进 Feature Table，并文档化了通过 `REVIEW.md` 提供专属评审指引的机制。`harness-review` 本地评审与 managed review 被定义为互补的双重检查机制。

#### 5. 新增 Harness Status Line 脚本

**之前**：Claude Code 虽然有 `/statusline` 功能，但没有 Harness 专属的状态展示脚本。

**现在**：新增 `scripts/statusline-harness.sh`，可持续显示两行状态信息：
- Line 1：模型名 + git 分支 + staged / modified 文件数 + agent 名 / worktree 名
- Line 2：上下文使用率条（70% 黄、90% 红）+ 会话成本 + 已耗时长 + 输出样式名

```bash
# 设置方式
/statusline use scripts/statusline-harness.sh
```

#### 6. 扩充 Feature Table（新增 10 项）

`docs/CLAUDE-feature-table.md` と `CLAUDE.md` サマリーに以下を追加:
- Sandboxing (`/sandbox`)
- `opusplan` モデルエイリアス
- `CLAUDE_CODE_SUBAGENT_MODEL` 環境変数
- `availableModels` 設定
- Checkpointing (`/rewind`)
- Code Review (managed service)
- Status Line (`/statusline`)
- 1M Context Window (`sonnet[1m]`)
- Per-model Prompt Caching Control
- `CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING`

---

## [3.9.0] - 2026-03-11

### 主题：Output Styles 整合 + Agent 定义强化 + Agent Teams 官方最佳实践对齐

**把 Claude Code 官方文档里关于 Output Styles、Agent Teams、agent frontmatter 的最新规范反映到 Harness 中，进一步提升实际使用体验。**

> **Release note**：原本以草稿形态积累的 `v3.7.3` / `v3.8.0` 级别变更，已经合并到这次正式的 `v3.9.0` 发布中。

---

#### 1. 新增 Harness Output Style

**之前**：Plan / Work / Review 的进度汇报和 Quality Gate 结果没有统一格式，各个技能和 agent 基本都在用各自的输出样式。

**现在**：新增 `.claude/output-styles/harness-ops.md`。启用 `/output-style harness-ops` 后，以下内容会以结构化形式输出：
- 进度汇报（已做 / 当前状态 / 下一步）
- Quality Gate 结果（Build / Test / Lint 表格）
- Review 判定（APPROVE / REQUEST_CHANGES 的结构化格式）
- 升级处理（违反 3 次规则时的标准输出）
- 决策点（最多 3 个选项，推荐项置顶）

```bash
/output-style harness-ops
```

#### 2. 在 agent 定义中显式加入 `permissionMode`

**之前**：Worker / Reviewer / Scaffolder 的权限模式只是在 spawn 时通过 `mode: "bypassPermissions"` 指定。agent 定义本身没有权限信息，因此完全依赖 Lead 的 spawn 代码。

**现在**：随着 Claude Code 官方文档正式把 `permissionMode` 记为 agent frontmatter 字段，3 个 agent 的 frontmatter 都新增了 `permissionMode: bypassPermissions`，从而实现定义层面的声明式权限管理。

```yaml
# agents-v3/worker.md
permissionMode: bypassPermissions  # 新規追加
```

#### 3. 对齐 Agent Teams 官方最佳实践

**之前**：Harness 的团队协作主要依赖自定义模式，而 Claude Code 的 Agent Teams 还停留在“实验性”阶段，官方指导非常有限。

**现在**：`agent-teams.md` 已经升格为独立官方文档，`agents-v3/team-composition.md` 也同步反映了以下内容：
- **任务粒度指南**：官方推荐每位 teammate 处理 5 到 6 个任务
- **`teammateMode` 设置**：支持 `"auto"` / `"in-process"` / `"tmux"` 三种模式
- **Plan Approval 模式**：要求 Worker 进入 plan mode 的官方流程
- **Quality Gate Hooks**：`TeammateIdle` / `TaskCompleted` 的 exit 2 反馈模式
- **团队规模**：官方推荐 3 到 5 位 teammates，也与 Harness 当前的 Worker 1-3 + Reviewer 1 配置大体一致

#### 4. 扩充 Feature Table（新增 3 项）

已在 `docs/CLAUDE-feature-table.md` 中新增：
- Output Styles 整合
- `permissionMode` in agent frontmatter
- Agent Teams 官方最佳实践对齐

#### 5. 修复 pre-merge 对齐问题

**之前**：README 的版本 badge、compare link、Auto Mode 阶段表述、`validate-plugin` 的 core dependency 步骤和 opencode mirror 存在部分不一致，导致 required checks 很难稳定通过。

**现在**：版本表述与 compare link 已同步，Auto Mode 的描述也修正为“staged rollout / RP 开始后验证”。`validate-plugin` 改为以 `core/package.json` 作为缓存键并使用 `npm install`，opencode mirror 也按可再生成原则重新整理。

---

### Included: Claude Code v2.1.72 互換対応

**Claude Code v2.1.72 の全新機能・修正を Harness に反映。Effort レベル簡素化、ExitWorktree ツール、Agent tool model パラメータ復活、並列ツール呼び出し修正など、12 項目の機能を Feature Table とエージェント定義に追記。**

---

#### 1. ExitWorktree ツール対応

**今まで**: worktree セッションからの離脱はセッション終了時のプロンプトに依存。Worker エージェントが実装完了後にプログラム的に worktree を閉じる手段がなかった。

**今後**: CC v2.1.72 の `ExitWorktree` ツールにより、Worker が実装完了後に明示的に worktree を離脱可能。`agents-v3/worker.md` に「Worktree 操作」セクションを追加し、`ExitWorktree` の活用方法を文書化。

#### 2. Effort レベル簡素化（`max` 廃止）

**今まで**: effort レベルに `max` が存在していたが、Harness のドキュメントでは `ultrathink` → high effort の対応のみ使用。

**今後**: CC v2.1.72 で `max` が廃止、3段階 `low(○)/medium(◐)/high(●)` に統一。Harness のドキュメントをシンボル付きで更新。影響ファイル:
- `skills-v3/harness-work/SKILL.md` + 3 ミラー
- `agents-v3/worker.md`
- `agents-v3/reviewer.md`
- `agents-v3/team-composition.md`

#### 3. Agent tool `model` パラメータ復活

**今まで**: per-invocation model override が利用不可だった期間があり、エージェント定義の `model` フィールドのみで運用。

**今後**: CC v2.1.72 で Agent tool の `model` パラメータが復活。タスク特性に応じた動的モデル選択が再び可能に。`agents-v3/team-composition.md` に Phase 2 検討項目として記載。

#### 4. Feature Table 拡充（12 項目追加）

`CLAUDE.md` と `docs/CLAUDE-feature-table.md` に以下を追加:
- `ExitWorktree` ツール
- Effort levels 簡素化
- Agent tool `model` パラメータ復活
- `/plan` description 引数
- 並列ツール呼び出し修正
- Worktree isolation 修正
- `/clear` バックグラウンドエージェント保持
- Hooks 修正群（4 件）
- HTML コメント非表示
- Bash auto-approval 追加
- プロンプトキャッシュ修正

各機能の詳細セクションも `docs/CLAUDE-feature-table.md` に追記。

#### 5. バージョンヘッダー更新

`CLAUDE.md` と `docs/CLAUDE-feature-table.md` のヘッダーを `2.1.71+` → `2.1.72+` に更新。

---

### Included: 对齐 Claude Code 官方文档

**把 Claude Code v2.1.71+ 官方文档中新增加的功能与字段同步到 Harness 文档，并更新 Auto Mode Phase 1 的迁移标记。**

---

#### 1. 扩充 Feature Table（新增 9 项）

**之前**：只记录了 v2.1.71 发布时已有的能力。官方文档后续新增的子 agent 字段与 Agent Teams 实验开关没有反映进来。

**现在**：已把以下能力补入 Feature Table：
- Subagent `background` 字段
- Subagent `local` memory scope
- Agent Teams 实验开关（`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`）
- `/agents` 命令（交互式管理 UI）
- Desktop Scheduled Tasks
- `CronCreate/CronList/CronDelete` 工具
- `CLAUDE_CODE_DISABLE_CRON` 环境变量
- `--agents` CLI 标志

这些功能的详细章节也已补进 `docs/CLAUDE-feature-table.md`。

#### 2. 更新 Auto Mode Phase 1 即将开始的表述

**之前**：文档中写的是“Phase 0（当前）”“Phase 1（RP 开始）”，这是 2026-03-12 之前的旧说法。

**现在**：已统一更新为“Phase 0（pre-RP）”“Phase 1（RP 开始后）”。涉及文件：
- `docs/CLAUDE-feature-table.md`
- `CLAUDE.md` Feature Table
- `agents-v3/team-composition.md`

#### 3. 对齐 Agent Teams 官方文档

**之前**：虽然 Harness 的 breezing 已经在使用 Agent Teams，但文档里没有写明官方启用步骤。

**现在**：已在 `agents-v3/team-composition.md` 中补充 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` 环境变量的设置方式，以及 `teammateMode` 的相关配置说明。

---

## [3.7.2] - 2026-03-10

### Fixed
- **Hook stdout purity**: `session-init` and usage tracking hooks now discard telemetry output so hook consumers receive the JSON payload only.
- **Quiet session summary output**: `session-init` / `session-resume` no longer leak standalone `0` lines when Plans counts are zero matches.

### Changed
- **Regression coverage**: Added direct-execution tests for snapshot summary output and quiet usage tracking hooks to keep hook output stable.

---

## [3.7.1] - 2026-03-09

### 主题：提升团队执行的安全性

**从 3 个方面强化 Breezing（Agent Teams）的执行基础：统一 agent 类型名称、为 Auto Mode 的分阶段迁移做准备，以及为 Worker 提供 worktree 隔离。**

---

#### 1. エージェント定義の統一

**今まで**: Worker や Reviewer のエージェント型名がファイルごとにバラバラでした。`breezing/SKILL.md` では `general-purpose`、`team-composition.md` では `claude-code-harness:worker` と書かれており、per-agent hooks（エージェント種別ごとのガードレール）が正しく発火しない問題がありました。

**今後**: 全ファイルで `claude-code-harness:worker` / `claude-code-harness:reviewer` に統一。Worker 専用の PreToolUse ガード（Write/Edit 時のチェック）と Reviewer 専用の Stop ログ（完了時の記録）が確実に適用されます。

#### 2. Auto Mode への準備（`--auto-mode`）

**今まで**: Breezing では Worker がバックグラウンド実行のため許可プロンプトを表示できず、`bypassPermissions`（全権限スキップ）を使っていました。動くけれど「全権限をスキップ」するため、意図しないファイル書き換えや危険なコマンドも素通りするリスクがありました。

**现在**：新增 `--auto-mode` 标志来支持 Claude Code 2.1.71+ 的 Auto Mode。Auto Mode 采用许可列表方式，只自动批准预定义的安全操作，并阻止 `rm -rf`、`git push --force` 等危险命令。迁移按 3 个阶段推进：

- Phase 0（当前）：`--auto-mode` 为 opt-in
- Phase 1（验证后）：把 `--auto-mode` 设为默认
- Phase 2（稳定后）：废弃 `bypassPermissions`

```bash
/breezing --auto-mode              # 用 Auto Mode 执行
/harness-work --breezing --auto-mode
```

#### 3. Worker 的 Worktree 隔离

**之前**：多个 Worker 并行运行时，如果两个 Worker 同时编辑同一个文件，就会出现冲突。Lead 虽然会通过“碰同一文件的任务分给同一个 Worker”来规避，但这并不可靠。

**现在**：在 Worker agent 定义中加入 `isolation: worktree`。每个 Worker 都会自动在独立的 git worktree 中运行，因此即使改的是同一个文件，物理上也位于不同目录，不会直接冲突；完成后再由 Lead 统一合并。

---

## [3.7.0] - 2026-03-08

### 主题：转向以状态为中心的架构

**应用“まさお理论”（宏观 Harness / 微观 Harness / Project OS），通过 5 项能力构建出“即使对话中断，工作也不会中断”的机制。**

---

#### 1. 失败任务自动补票

**之前**：任务实现后若测试 / CI 失败，系统最多只会重试 3 次然后停下。之后还要靠人手自己排查原因、手动把修复任务加进 Plans.md，并重新执行 `/work`。

**现在**：当第 3 次失败触发停止时，Harness 会自动对失败原因做分类（如 `assertion_error`、`import_error` 等），并把修复任务建议写入 state。执行 `approve fix <task_id>` 后，它就会作为 `.fix` 任务追加到 Plans.md 中。

```
失败原因分析:
  分类: assertion_error
  修复任务建议: 26.1.1.fix — 修复 getByStatus 的返回值
  DoD: `npm test` 全部通过

批准: approve fix 26.1.1
拒绝: reject fix 26.1.1
```

未来计划在建议采纳率超过 80% 时，将其升级为全自动化（D30）。

#### 2. 会话快照（`/harness-sync --snapshot`）

**之前**：会话中断后再次恢复时，需要人工去读 Plans.md、翻 git log，自己重新理解当前状态。这一步每次都很耗时，而且 WIP 任务的真实进度也很难仅从 Plans.md 中看出来。

**现在**：通过 `/harness-sync --snapshot` 可以把当下进度保存为 JSON。下一次 SessionStart 或 `/resume` 时，系统会自动展示最新快照摘要以及与上一轮相比的变化。

```
快照差异:

| 指标 | 上次 (03/08 22:00) | 本次 | 变化 |
|-----------|-------------------|-----------|---------|
| 已完成任务 | 8/16 | 13/16 | +5 |
| WIP 任务 | 2 | 0 | -2 |
| TODO 任务 | 6 | 3 | -3 |
```

它就像工作的“存档点”。

#### 3. Artifact Hash（把任务与提交绑定）

**之前**：即使 Plans.md 中的任务变成了 `cc:完了`，也无法直接追踪到底是哪个 commit 完成了它。想知道“这个任务究竟改了什么”，只能手工去翻 git log。

**现在**：任务完成时，会自动把最近一次提交的短 hash（7 位）附加到 Status 中。

```markdown
| Task | 内容 | Status |
|------|-------------------|---------------------|
| 26.1 | 新增 snapshot 功能 | cc:完了 [a1b2c3d]  |  ← 自动附加
```

通过 `git show a1b2c3d`，就能随时查看这个任务对应的改动内容。没有 hash 的 `cc:完了` 仍然继续有效（向后兼容）。

#### 4. Progress Feed（Breezing 中的进度显示）

**之前**：在 `/breezing` 并行执行全部任务时，直到所有任务结束之前，终端几乎看不到任何进度信息。任务一多，比如超过 10 个，就完全不知道现在到底完成到第几个了。

**现在**：每当一个 Worker 完成任务时，Lead 都会输出一行简明的进度摘要。

```
📊 Progress: Task 1/16 完成 — "为 harness-work 增加失败补票"
📊 Progress: Task 2/16 完成 — "为 harness-sync 增加 --snapshot"
📊 Progress: Task 3/16 完成 — "为 breezing 增加进度播报"
```

TaskCompleted hook 的 `systemMessage` 也会联动输出进度信息。

#### 5. Plans.md 中的 Purpose 行

**之前**：Phase 标题里只有名称和标签；至于“这个阶段到底是为了解决什么问题”，必须深入正文才能知道。

**现在**：可以在 Phase 标题之后可选地增加一行 `Purpose:`。这不是强制要求，只有当用户明确表达了阶段目标时，才会自动写入。

```markdown
### Phase 26.0: 失败→自动补票流程 [P0]

Purpose: 让自我修复循环在失败时不再只是停下，而是主动提出下一步建议
```

---

## [3.6.0] - 2026-03-08

### 🎯 这次对你的变化

**为 Solo 模式的 PM 框架加入结构化自问流程。Impact×Risk 规划、DoD / Depends 列、Value 维度评审与 retrospective 全部融入现有技能里，不新增命令，只让原本的流程更聪明。**

| Before | After |
|--------|-------|
| Plans.md 只有 3 列（Task、Content、Status） | Plans.md 变成 5 列（新增 DoD、Depends）；v1 格式被移除 |
| 优先级只有单轴（Required / Recommended / Optional） | 改为双轴 Impact×Risk，并会为高风险项自动补 `[needs-spike]` |
| Plan Review 只检查 4 个维度（Clarity / Feasibility / Dependencies / Acceptance） | 扩展为 5 个维度（新增 Value：是否真正匹配用户问题、是否考虑替代方案、是否识别 Elephant） |
| 没有 retrospective 能力 | 只要存在已完成任务，`sync` 就会自动执行 retro（可用 `--no-retro` 跳过） |
| Breezing Phase 0 没有明确定义 | 改成结构化的 3 问预检（范围、依赖、风险标记） |
| Solo 模式会直接跳进实现 | 增加 Step 1.5 背景确认（推断目标与影响范围） |
| 任务依赖只隐含在日文描述里 | 显式加入 `Depends` 列，支持基于依赖图的任务分配 |

---

### Added
- **Plans.md v2 格式**：5 列表格，加入 DoD（Definition of Done）与 Depends
- **DoD 自动推断**：`harness-plan create` 会根据任务关键词生成可测试的完成标准
- **Depends 自动推断**：自动识别依赖顺序（DB→API→UI→Test）
- **`[needs-spike]` 标记**：高 Impact × 高 Risk 任务会自动生成 spike（技术验证）任务
- **Plan Review 的 Value 维度**：新增第 5 个评审维度，检查是否匹配用户问题、是否考虑替代方案、是否识别 Elephant
- **DoD / Depends 质量检查**：会对空 DoD、不可测试 DoD、循环依赖等情况给出提示
- **Retrospective（默认开启）**：当 `cc:完了` 任务数 ≥ 1 时，`sync` 自动执行 retro；可用 `--no-retro` 跳过
- **Breezing Phase 0 结构化检查**：加入 3 问预检（范围确认、依赖验证、风险标记）
- **Solo Step 1.5**：加入 30 秒背景确认，用于推断任务目标与影响范围
- **基于依赖图的任务分配**：Breezing 会先分配 Depends=`-` 的任务，并在其完成后串联后续依赖任务

### Changed
- **harness-plan create Step 5**：从单轴优先级升级为双轴 Impact×Risk 矩阵
- **harness-plan SKILL.md**：Plans.md 的格式规范升级为 v2，并补充 DoD / Depends 指南
- **harness-plan sync**：移除对 v1（3 列）格式的支持；Plans.md 统一要求为 5 列
- **harness-review Plan Review**：从 4 维扩展为 5 维评估
- **harness-work Solo 流程**：在任务识别与 WIP 标记之间新增 Step 1.5
- **breezing Flow Summary**：Phase 0 不再是模糊讨论，而是具体检查项

---

## [3.5.0] - 2026-03-07

### 🎯 这次对你的变化

**完整整合 Claude Code v2.1.70–v2.1.71 的能力：支持用 `/loop` 做主动监控、通过 `PostToolUseFailure` 自动升级问题、让后台 agent 更安全，以及支持 Marketplace `@ref` 安装。**

| Before | After |
|--------|-------|
| Feature Table covered up to v2.1.69 | Feature Table now covers v2.1.70–v2.1.71 (12 new items) |
| No automatic escalation on repeated tool failures | `PostToolUseFailure` hook escalates after 3 consecutive failures within 60s |
| Breezing relied solely on passive TeammateIdle monitoring | `/loop 5m /sync-status` enables active polling alongside passive hooks |
| Background agents risked losing output after compaction | v2.1.71 fix documented; `run_in_background` usage guide added |
| Plugin install used plain `owner/repo` | `owner/repo@vX.X.X` ref pinning recommended (v2.1.71 parser fix) |

---

### Added
- **`PostToolUseFailure` hook handler**：新增 60 秒窗口内的连续失败计数，以及失败 3 次后的自动升级处理
- **Feature Table v2.1.70–v2.1.71**：在 `docs/CLAUDE-feature-table.md` 中新增 12 项能力
- **Breezing `/loop` 指南**：新增 active monitoring 指南，解释 `TeammateIdle` 与 `/loop` 各自负责什么
- **Breezing Background Agent 指南**：补充基于 v2.1.71 输出路径修复后的 `run_in_background` 使用方式
- **Marketplace `@ref` 安装指南**：增加推荐使用 `owner/repo@vX.X.X` 的安装步骤

### Changed
- **CLAUDE.md Feature Table**：已补入 `/loop`、`PostToolUseFailure`、Background Agent 输出修复、Compaction 图像保留
- **Feature adoption notes**：已将 Plugin hooks 修复、`--print` hang 修复、并行 plugin install 修复、`--resume` 技能不再重注入等内容整理进 Feature Table
- **README version badges**：已同步到 `3.5.0`
- **Compatibility doc**：插件版本已更新到 `3.5.0`

### Fixed
- Windows checkout with `core.symlinks=false` no longer hides `harness-*` command skills before SessionStart runs

### Security
- **Symlink-safe failure counter writes**：`post-tool-failure.sh` 在检测到 `.claude` 父目录、`.claude/state` 或 `tool-failure-counter.txt` 为 symlink 时，会跳过 state 写入

---

## [3.4.2] - 2026-03-06

### 🎯 What's Changed for You

**README now explains Claude Harness as a steadier operating model, not just a feature list, and `/harness-work all` now ships with rerunnable success and failure evidence that matches the real exit status.**

| Before | After |
|--------|-------|
| README mixed feature descriptions, comparison copy, and duplicate visual explanations | README now leads with clearer "what changes after install" messaging and SVG-driven comparisons |
| `/harness-work all` evidence existed, but the full runner could misread a failing test exit code | success / failure evidence runners now record the real command status, so the artifact contract matches what actually happened |

### Changed
- **README refresh (EN/JA)**: Reworked the hero and comparison sections around the default operating path after install, added new SVG cards, and removed duplicated explanation blocks.
- **Competitive positioning docs**: Added a dated harness comparison matrix, compatibility notes, distribution scope, claims audit, positioning notes, and release checklist docs so public claims stay grounded.
- **Codex package surface**: Clarified `harness-*` workflow surfaces in Codex docs and aligned setup scripts with path-based skill loading.

### Added
- **`/harness-work all` evidence pack**: Added success / failure fixtures, smoke/full runners, replay-aware success artifacts, and public docs for rerunnable verification.
- **README visual assets**: Added `why-harness-pillars` and default-flow comparison SVGs in both English and Japanese.

### Fixed
- **Evidence runner exit status capture**: Full success / failure runners now preserve the real `claude` and `npm test` exit codes instead of the inverted `!` status.
- **Claim drift checks**: Expanded `check-consistency.sh` to catch README badge drift, missing docs, stale positioning claims, and distribution-scope mismatches before release.

---

## [3.4.1] - 2026-03-06

### 🎯 What's Changed for You

**Fixed stale skill labels in the Claude Code 2.1.69+ feature tables (EN/JA), so the docs now match the actual harness skill set.**

| Before | After |
|--------|-------|
| `task-worker`, `code-reviewer`, `work`, `all skills` labels remained in README feature tables | Unified to current names: `harness-work`, `harness-review`, `all harness-* skills` |

### Changed
- **README (EN/JA) feature table cleanup**: Updated the "Skills" column under "Claude Code 2.1.69+ Features" to current harness naming.

### Fixed
- **Documentation drift**: Removed legacy skill aliases that could mislead users during `/breezing` and `/harness-work` onboarding.

---

## [3.4.0] - 2026-03-06

### 🎯 What's Changed for You

**Claude Code v2.1.69 対応を完了。teammate event 制御、skill reference 解決、開発フロー文書を一気に更新し、チーム実行の停止判定と互換性を強化しました。**

| Before | After |
|--------|-------|
| Teammate hooks were session_id-centric and always approve-only | `agent_id`/`agent_type` を活用し、`{"continue": false, "stopReason": "..."}` で停止を返せる |
| `InstructionsLoaded` event was not handled | Dedicated handler added and wired in both hooks.json files |
| SKILL references used relative `references/` paths | `${CLAUDE_SKILL_DIR}/references/...` に統一し、実行環境依存を削減 |
| Docs were centered on 2.1.68+ | Feature docs/README/command docs updated to 2.1.69+ |

### Added
- **InstructionsLoaded handler**: `scripts/hook-handlers/instructions-loaded.sh` を新規追加
- **Teammate stop response support**: `teammate-idle.sh` / `task-completed.sh` に `continue:false` 応答ロジックを追加
- **2.1.69 feature docs**: `${CLAUDE_SKILL_DIR}`, `agent_id/agent_type`, `/reload-plugins`, `includeGitInstructions: false`, `git-subdir` 運用方針を明文化

### Changed
- **PreToolUse breezing role guard**: role lookup を `agent_id` 優先・`session_id` fallback に拡張
- **SKILL reference path policy**: skills/codex/opencode の SKILL.md で references 参照を `${CLAUDE_SKILL_DIR}` ベースへ更新
- **check-consistency**: project template の `defaultMode` baseline を検証し、未文書化の値を配布しない方針を明記
- **Feature docs**: CLAUDE.md / README / README_ja / docs/CLAUDE-feature-table.md / docs/CLAUDE-commands.md 更新

### Fixed
- **Plans drift**: Phase 17/19 の未同期タスクマーカーを現実状態へ同期
- **continue:false parsing**: boolean `false` が落ちるケースを修正し、stopReason を確実に反映

---

## [3.3.1] - 2026-03-05

### 🎯 What's Changed for You

**All README visuals unified to brand-orange palette, logo regenerated with Nano Banana Pro, and duplicate content sections removed for a cleaner reading experience.**

| Before | After |
|--------|-------|
| Mixed indigo/blue/teal/purple SVGs | Unified orange palette (#F7931A hierarchy) |
| Hero comparison shown twice (SVG + table) | Single SVG visualization |
| /work all flow shown twice (mermaid + SVG) | Single SVG visualization |
| Review section had no visual | 4-perspective review card SVG added |
| 47KB logo (old design) | 53KB Nano Banana Pro logo with "Plan → Work → Review" tagline |

### Changed
- **8 SVGs recolored** (EN/JA): Unified orange brand palette across all README visuals
- **Logo regenerated**: Nano Banana Pro interlocking-loops icon + "Plan → Work → Review" tagline
- **README cleanup**: Removed duplicate mermaid/SVG and SVG/table sections in both EN/JA

### Added
- **Review perspectives SVG** (EN/JA): 4-angle code review visualization (Security, Performance, Quality, Accessibility)
- **3 JA generated SVGs**: hero-comparison, core-loop, safety-guardrails (Japanese localized versions)
- **Alternative logo**: `docs/images/claude-harness-logo-alt.png` (carabiner icon + color-split text)

---

## [3.3.0] - 2026-03-05

### 🎯 What's Changed for You

**Claude Code v2.1.68 introduced effort levels, agent hooks, and more. Harness v3.3.0 puts all of them to work — so you get smarter task execution, LLM-powered code guards, and fully automated worktree lifecycle out of the box.**

> Claude Code got new superpowers. Harness makes sure you actually use them.

| What Claude Code added | How Harness uses it |
|------------------------|---------------------|
| **Opus 4.6 medium effort default** — Claude now thinks less deeply by default | Harness auto-detects complex tasks (security, architecture, multi-file changes) and injects `ultrathink` to restore full thinking depth exactly when it matters |
| **Agent hooks (`type: "agent"`)** — hooks can now use LLM intelligence | 3 smart guards deployed: catches hardcoded secrets before commit, blocks session exit with unfinished tasks, runs lightweight code review after every write |
| **WorktreeCreate/Remove hooks** — lifecycle events for git worktrees | Breezing parallel workers now auto-initialize their workspace and clean up temp files when done. No more orphaned `/tmp` clutter |
| **`CLAUDE_ENV_FILE`** — session environment persistence | Harness version, effort defaults, and Breezing session IDs persist across hooks. Workers know who they are |
| **Prompt hooks expanded to all events** — no longer Stop-only | Every hook event can now use LLM judgment (was incorrectly documented as Stop-only) |

### Added
- **Effort level auto-tuning**: Multi-element scoring system (file count + directory criticality + task keywords + past failure history). Score ≥ 3 triggers `ultrathink` — meaning complex tasks get deep thinking, simple tasks stay fast
- **Agent hooks (3 deployments)**:
  - *PreToolUse quality guard*: LLM reviews every Write/Edit for secrets, TODO stubs, and security issues before they land
  - *Stop WIP guard*: Reads Plans.md and warns you if you're about to close a session with unfinished `cc:WIP` tasks
  - *PostToolUse code review*: Lightweight haiku-powered review runs after every file write
- **Worktree lifecycle automation**: `worktree-create.sh` sets up `.claude/state/worktree-info.json` with worker identity; `worktree-remove.sh` cleans Codex temp files and logs
- **Session environment persistence**: `session-env-setup.sh` writes `HARNESS_VERSION`, `HARNESS_EFFORT_DEFAULT=medium`, and `HARNESS_BREEZING_SESSION_ID` to `CLAUDE_ENV_FILE`
- **PreCompact agent hook**: Catches WIP tasks before context compaction — so important context isn't lost mid-task
- **HTTP hook template**: Ready-to-use PostToolUse metrics hook for external dashboards (localhost:9090)

### Changed
- **4-type hook system**: Harness now supports all 4 hook types — `command`, `prompt` (all events), `http`, and `agent`
- **Feature Table**: Updated from v2.1.63+ to v2.1.68+ with 30 tracked features
- **Worker/Reviewer/Team agents**: Now understand effort levels and when to request deeper thinking
- **PM templates**: All handoff templates include `ultrathink` with clear intent comments

### Fixed
- **Prompt hook documentation**: Removed incorrect "Stop/SubagentStop only" restriction (prompt hooks work on all events since v2.1.63)
- **Dead reference cleanup**: Removed link to deleted `guardrails-inheritance.md` in Feature Table

---

## [3.2.0] - 2026-03-04

### 🎯 What's Changed for You

**TDD is now enabled by default for all tasks, and Windows users get automatic symlink repair on session start.**

| Before | After |
|--------|-------|
| TDD only active with `[feature:tdd]` marker (opt-in) | TDD active by default; skip with `[skip:tdd]` (opt-out) |
| Windows users: v3 skills not recognized (broken symlinks) | Auto-detected and repaired on session start |
| Worker had no TDD phase in execution flow | TDD phase (Red→Green) integrated into Worker and Solo mode |

### Added
- **TDD-by-default**: TDD is now opt-out (`[skip:tdd]`) instead of opt-in (`[feature:tdd]`). All WIP tasks get TDD reminders unless explicitly skipped
- **`--no-tdd` option**: Skip TDD phase in `/harness-work` execution
- **Windows symlink auto-repair**: `fix-symlinks.sh` detects broken symlinks from Windows git clone and replaces them with directory copies
- **Session-init Step 1.5**: Symlink health check runs automatically before skill discovery

### Changed
- **tdd-order-check.sh**: `has_tdd_wip_task()` split into `has_active_wip_task()` + `is_tdd_skipped()` for clearer logic
- **harness-plan create.md**: Step 5.5 inverted from "TDD adoption criteria" to "TDD skip criteria"
- **worker.md**: Execution flow expanded from 10 to 12 steps with TDD judgment and Red phase
- **harness-work SKILL.md**: Solo mode expanded from 6 to 7 steps with TDD phase

---

## [3.1.0] - 2026-03-03

### 🎯 What's Changed for You

**Codex CLI 0.107.0 full compatibility, 15 deprecated skill stubs removed (−40,000 lines), and `/harness-work` now auto-selects the best execution mode based on task count.**

| Before | After |
|--------|-------|
| 15 deprecated redirect stubs cluttering skill listings | Clean 5-verb structure only |
| `/harness-work` always defaulted to Solo mode | Auto-detection: 1→Solo, 2-3→Parallel, 4+→Breezing |
| `--codex` could be confusing for users without Codex CLI | `--codex` is explicit-only, never auto-selected |
| MCP server references in Codex config | All MCP remnants removed, pure CLI integration |
| `--approval-policy` (non-official flag) in docs | Correct `-a never -s workspace-write` flags |

### Added
- **Auto Mode Detection**: `/harness-work` auto-selects Solo/Parallel/Breezing based on task count (1/2-3/4+)
- **Breezing backward-compatible alias**: `/breezing` delegates to `/harness-work --breezing`
- **Codex 環境フォールバック**: harness-review に Task ツール非対応時の Plans.md 直接操作パターン追加
- **Codex 環境注記**: team-composition.md, worker.md に Codex CLI 固有の制約と代替手段を記載
- **config.toml 拡充**: [notify] セクション（after_agent メモリブリッジ）、reviewer Read-only sandbox
- **.codexignore**: CLAUDE.md ノイズ化防止パターン追加
- **README visual improvement**: hero-comparison, core-loop, safety-guardrails images

### Changed
- **MCP 残骸除去**: config.toml, setup-codex.sh, codex-setup-local.sh から MCP サーバー参照を完全削除
- **codex exec フラグ正規化**: --approval-policy → -a (--ask-for-approval)、--sandbox → -s に統一
- **プロンプト渡し方式改善**: "$(cat file)" → stdin パイプ (`cat file | codex exec -`) に変更（ARG_MAX 対策）
- **codex-worker-engine.sh**: mcp-params.json → codex-exec-params.json にリネーム

### Fixed
- **/tmp/codex-prompt.md 固定パス**: mktemp 一意パスに変更（並列実行時の競合防止）
- **2>/dev/null エラー握りつぶし**: ログファイルリダイレクトに変更（デバッグ可能に）
- **Skill description quality**: gogcli-ops YAML fix, session-memory invalid tool removal, session-state non-standard fields cleanup

### Removed
- **15 DEPRECATED redirect stubs**: breezing(old), codex-review, handoff, harness-init, harness-update, impl, maintenance, parallel-workflows, planning, plans-management, release-har, setup, sync-status, troubleshoot, verify, work — all consolidated into 5-verb skills
- **Old -harness suffix stubs**: plan-harness, release-harness, review-harness, setup-harness, work-harness from skills-v3/
- **x-release-harness**: consolidated into harness-release

---

## [3.0.0] - 2026-03-02

### 🎯 What's Changed for You

**Harness v3: Full architectural rewrite — 42 skills unified to 5 verbs, 11 agents consolidated to 3, TypeScript engine replaces Bash guardrails, SQLite replaces scattered JSON state files.**

| Before | After |
|--------|-------|
| 42 skills spread across multiple dirs | 5 verb skills: `plan` / `execute` / `review` / `release` / `setup` |
| 11 agents with overlapping responsibilities | 3 agents: `worker` / `reviewer` / `scaffolder` |
| Bash scripts for guardrails (pretooluse-guard.sh etc.) | TypeScript engine in `core/` (strict, ESM, NodeNext) |
| JSON/JSONL state files scattered across dirs | SQLite single-file state via `better-sqlite3` |
| rsync-based mirror sync for codex/opencode | Symlink-based mirror (zero sync overhead) |
| No session lifecycle management | `core/engine/lifecycle.ts` unifies session-init/control/state/memory |

### Added

- **`core/` TypeScript engine**: Strict ESM module (`exactOptionalPropertyTypes`, `noUncheckedIndexedAccess`, `NodeNext`). Includes guardrails, state, and engine subsystems
- **`core/src/guardrails/`**: Rules engine (R01-R09), pre-tool/post-tool/permission/tampering detection — all ported from Bash to TypeScript
- **`core/src/state/`**: SQLite state management via `better-sqlite3` with schema, store, and JSON→SQLite migration
- **`core/src/engine/lifecycle.ts`**: Session lifecycle — `initSession`, `transitionSession`, `finalizeSession`, `forkSession`, `resumeSession`
- **`skills-v3/`**: 5 verb skills with unified SKILL.md + references/
- **`agents-v3/`**: 3 consolidated agent definitions + team-composition.md
- **`tests/validate-plugin-v3.sh`**: v3 structural validator (6 checks, 34 assertions)
- **Symlink mirrors**: `codex/.codex/skills/` and `opencode/skills/` 5-verb dirs now symlinks to `skills-v3/`
- **`skills-v3/routing-rules.md`**: Trigger/exclusion keywords per skill verb

### Changed

- **Skills**: 42 → 5 (plan/execute/review/release/setup). Legacy `skills/` retained for backwards compatibility
- **Agents**: 11 → 3 (worker/reviewer/scaffolder). Legacy `agents/` retained for backwards compatibility
- **Hooks shims**: `hooks/pre-tool.sh`, `hooks/post-tool.sh`, `hooks/permission.sh` now delegate to `core/src/index.ts`
- **PermissionRequest**: Switched from v2 `run-script.js permission-request` to v3 TypeScript core (`hooks/permission.sh`)
- **`check-consistency.sh`**: Mirror check updated from rsync diff to symlink validation
- **CLAUDE.md**: Compact v3 version; architecture details moved to `.claude/rules/v3-architecture.md`
- **README.md / README_ja.md**: Updated for v3 (5 verb skills, 3 agents, TypeScript core, architecture diagram)

### Fixed

- **`core/src/state/store.ts`**: Fixed `better-sqlite3` type import — `typeof import("better-sqlite3").default` → `import type DatabaseConstructor from "better-sqlite3"` (ESM/CJS compatibility)
- **Duplicate `posttooluse-tampering-detector`**: Removed v2 script from PostToolUse `Write|Edit|Task` block (v3 `post-tool.ts` already handles tampering detection)

### Removed

- rsync-based mirror sync (replaced by symlinks)
- Standalone Bash guardrail scripts (replaced by `core/src/guardrails/`)
- Scattered JSON/JSONL state files (replaced by SQLite)
- Duplicate `posttooluse-tampering-detector` hook (consolidated into v3 post-tool engine)

---

## [2.26.1] - 2026-03-02

### Added

- **12 section-specific SVG illustrations**: 6 EN + 6 JA hand-crafted visuals embedded in both READMEs (before-after, /work all flow, parallel workers, safety shield, skills ecosystem, breezing agents)

### Fixed

- **review-loop.md APPROVE flow inconsistency**: Phase 3.5 Auto-Refinement step was missing from the APPROVE judgment table, causing inconsistency with SKILL.md and execution-flow.md

## [2.26.0] - 2026-03-02

### 🎯 What's Changed for You

**Claude Code v2.1.63 integration: `/work` now auto-simplifies code after review, `/breezing` can delegate horizontal tasks to `/batch`, and HTTP hooks enable external service notifications.**

| Before | After |
|--------|-------|
| `/work` flow: implement → review → commit | `/work` flow: implement → review → **auto-simplify** → commit |
| Horizontal migration tasks handled manually | `/breezing` auto-detects and delegates to `/batch` |
| Feature table covers up to v2.1.51 | Feature table covers up to v2.1.63 (27 features) |
| Hooks only support `command` and `prompt` types | Hooks now support `http` type (POST to external services) |

### Added

- **Phase 3.5 Auto-Refinement in `/work`**: After review APPROVE, `/simplify` runs automatically to clean up code. `--deep-simplify` adds `code-simplifier` plugin. `--no-simplify` skips
- **`/batch` delegation in `/breezing`**: Horizontal pattern detection (migrate/replace-all/add-to-all) auto-proposes `/batch` delegation for bulk changes
- **HTTP hooks documentation** (`.claude/rules/hooks-editing.md`): `type: "http"` spec with field reference, response behavior, command-vs-http comparison table, and 3 sample templates (Slack, metrics, dashboard)
- **7 new feature-table entries** (`docs/CLAUDE-feature-table.md`): `/simplify`, `/batch`, `code-simplifier` plugin, HTTP hooks, auto-memory worktree sharing, `/clear` skill cache reset, `ENABLE_CLAUDEAI_MCP_SERVERS`

### Changed

- **Version references**: `2.1.49+` → `2.1.63+` across CLAUDE.md and feature table
- **Feature count**: 20 → 27 in CLAUDE.md and feature table
- **`/breezing` guardrails**: Added auto-memory worktree sharing (v2.1.63) to inheritance table
- **`troubleshoot` skill**: Added `/clear` cache reset to CC v2.1.63+ diagnostics
- **`work-active.json` schema**: Added `simplify_mode: "default" | "deep" | "skip"` field

## [2.25.0] - 2026-02-24

### 🎯 What's Changed for You

**`CLAUDE_CODE_SIMPLE` モード（CC v2.1.50+）の影響を自動検出し、無効化される機能をユーザーに明示。サイレント障害を防止。**

| Before | After |
|--------|-------|
| SIMPLE モードで 37 スキル・11 エージェントがサイレントに無効化 | SessionStart/Setup フックが自動検出し、ターミナル + additionalContext で警告表示 |
| SIMPLE モードの影響範囲が不明（互換性マトリクスに 1 行のみ） | 専用ドキュメント `docs/SIMPLE_MODE_COMPATIBILITY.md` で全影響を網羅（スキル・エージェント・メモリ・ワークフロー） |
| 防御コード・検出ロジックがゼロ | `scripts/check-simple-mode.sh` ユーティリティで一貫した検出・多言語警告メッセージ |
| `/work`, `/breezing` 等が理由不明で動作しない | 「スキル無効」「エージェント無効」「フックのみ動作」の 3 分類で即座に状況把握可能 |

### Added

- **SIMPLE モード検出ユーティリティ** (`scripts/check-simple-mode.sh`): `is_simple_mode()` 関数と `simple_mode_warning()` 多言語メッセージ生成。全フック・スクリプトから source して使用可能
- **SessionStart SIMPLE モード警告**: `scripts/session-init.sh` がセッション開始時に `CLAUDE_CODE_SIMPLE` 環境変数を検出し、stderr バナー + additionalContext で詳細警告を出力
- **Setup hook SIMPLE モード警告**: `scripts/setup-hook.sh` が init/maintenance 時に SIMPLE モードを検出し、出力メッセージに警告を追加
- **`docs/SIMPLE_MODE_COMPATIBILITY.md`**: SIMPLE モード完全ガイド — 影響サマリ表、動作/非動作の全リスト、37 スキル・11 エージェントの影響度分類、検出方法、ワークアラウンド、開発者向け拡張ガイド

### Changed

- **互換性マトリクス強化** (`docs/CLAUDE_CODE_COMPATIBILITY.md`):
  - v2.1.50 SIMPLE モード行のステータスを「要注意」→「**対応済み**」に更新
  - 非互換セクションに SIMPLE モードの詳細影響（37 スキル・11 エージェント・メモリ無効化）と検出方法を追記
  - `SIMPLE_MODE_COMPATIBILITY.md` へのクロスリファレンスリンク追加

---

## [2.24.0] - 2026-02-24

### 🎯 What's Changed for You

**Claude Code v2.1.50〜v2.1.51 の新機能に対応。互換性マトリクス更新、メモリ安定性改善の恩恵、新 CLI コマンド活用。**

| Before | After |
|--------|-------|
| 互換性マトリクスが v2.1.49 で止まっていた | v2.1.50〜v2.1.51 の全機能を文書化、推奨バージョンを v2.1.51+ に引き上げ |
| WorktreeCreate/Remove hook が未知 | Breezing guardrails に将来対応として文書化 |
| エージェント spawn 失敗時の診断手段が限定的 | `claude agents list` (CC 2.1.50+) を troubleshoot スキルに追加 |
| バックグラウンドエージェント停止方法が未記載 | `Ctrl+F`（CC 2.1.49+）を breezing guardrails に追記、ESC 非推奨を明記 |

### Added

- **CC v2.1.50/v2.1.51 互換性マトリクス**: `docs/CLAUDE_CODE_COMPATIBILITY.md` に 17 項目追加（メモリリーク修正、完了タスク GC、WorktreeCreate/Remove hook、`claude agents` CLI、宣言的 worktree isolation、SIMPLE モード注意、remote-control 等）
- **`claude agents` CLI 診断**: `skills/troubleshoot/SKILL.md` にエージェント診断セクション追加（CC 2.1.50+）
- **WorktreeCreate/WorktreeRemove hook**: `skills/breezing/references/guardrails-inheritance.md` に将来対応として追記
- **Ctrl+F キーバインド**: breezing guardrails にバックグラウンドエージェント停止方法を追記（CC 2.1.49+、ESC 非推奨）
- **Feature Table 拡張**: `docs/CLAUDE-feature-table.md` に v2.1.50/v2.1.51 の 4 機能追加（メモリリーク修正、claude agents CLI、WorktreeCreate/Remove、remote-control）

### Changed

- **推奨 CC バージョン**: v2.1.49+ → **v2.1.51+** に引き上げ
- **Feature Table タイトル**: 2.1.49+ → 2.1.51+ に更新

---

## [2.23.6] - 2026-02-24

### Added

- **Auto-release workflow** (`release.yml`): Safety-net GitHub Release creation on `v*` tag push — prevents orphan tags if `release-har` is interrupted
- **CHANGELOG format validation in CI**: ISO 8601 date format, `[Unreleased]` section presence, non-standard heading warnings
- **Codex mirror sync check in CI**: `codex/.codex/skills/` ↔ `skills/` consistency validated in both `check-consistency.sh` and `opencode-compat.yml`
- **Branch Policy in release-har**: Explicitly documents that main direct push is allowed for solo projects (force push remains prohibited)

### Changed

- **CHANGELOG link definitions repaired**: All version compare links supplemented
- **CHANGELOG_ja.md translation gaps filled**: 5 versions added (2.20.1, 2.17.6, 2.17.1, 2.17.0, 2.16.21)
- **README version and count updated**: Badge version, skill count (41), agent count (11) updated to reflect reality
- **CHANGELOG non-standard headings normalized**: `### Internal` → `### Changed` (Keep a Changelog compliant)
- **Mirror compat workflow renamed**: `OpenCode Compatibility Check` → `Mirror Compatibility Check` (now covers both opencode and codex mirrors)
- **AGENTS.md template updated**: Removed `main` direct push prohibition for solo projects; force push remains prohibited
- **Tamper detection expanded** (`codex-worker-quality-gate.sh`): Python skip patterns, catch-all assertions, config relaxation detection

---

## [2.23.5] - 2026-02-23

### 🎯 What's Changed for You

**Phase 13: Breezing quality automation and Codex rule injection — tamper detection, auto-test runner, CI signal handling, AGENTS.md rule sync, and APPROVE fast-path.**

| Before | After |
|--------|-------|
| Test tampering detection covered skip patterns and assertion deletion only | 12+ patterns: weakening (`toBe → toBeTruthy`), timeout inflation, catch-all assertions, Python skip decorators |
| Auto-test runner only recommended tests without running them | `HARNESS_AUTO_TEST=run` actually runs tests and feeds results back via `additionalContext` |
| CI failures required manual detection | PostToolUse hook detects CI failures after `git push` and injects `ci-cd-fixer` recommendation signals |
| `.claude/rules/` existed only for Claude Code; Codex had no rule awareness | `sync-rules-to-agents.sh` auto-syncs rules to `codex/AGENTS.md`; Codex reads full project rules on startup |
| `codex exec` called bare without pre/post processing | `codex-exec-wrapper.sh` handles rule sync, `[HARNESS-LEARNING]` extraction, and secret filtering |
| Breezing Phase C required manual APPROVE confirmation | `review-result.json` + commit hash check enables instant fast-path to integration tests |
| Implementer count fixed at `min(独立タスク数, 3)` | Auto-calculated as `max(1, min(独立タスク数, --parallel, planner_max_parallel, 5))` |

### Added

- **Tamper detection (12+ patterns)**: assertion weakening, timeout inflation, catch-all assertions, Python skip decorators — `scripts/posttooluse-tampering-detector.sh`
- **`HARNESS_AUTO_TEST=run` mode**: `scripts/auto-test-runner.sh` actually runs tests and returns pass/fail via `additionalContext` JSON
- **CI signal injection**: `scripts/hook-handlers/ci-status-checker.sh` detects CI failures post-push and writes to `breezing-signals.jsonl`; `scripts/hook-handlers/breezing-signal-injector.sh` injects unconsumed signals via UserPromptSubmit hook
- **`sync-rules-to-agents.sh`**: Auto-converts `.claude/rules/*.md` to `codex/AGENTS.md` Rules section with hash-based drift detection
- **`codex-exec-wrapper.sh`**: Pre/post wrapper for `codex exec` — rule sync, `[HARNESS-LEARNING]` marker extraction, secret filtering, atomic write-back to `codex-learnings.md`
- **APPROVE fast-path (Phase C)**: Checks `.claude/state/review-result.json` + HEAD commit hash; skips manual confirmation when APPROVE is already recorded
- **`review-result.json` auto-record**: Reviewer reports `review_result_json` in SendMessage; Lead writes `.claude/state/review-result.json` for fast-path reference
- **Docs reorganization**: `docs/CLAUDE-feature-table.md`, `docs/CLAUDE-skill-catalog.md`, `docs/CLAUDE-commands.md` — detailed references extracted from CLAUDE.md
- **`harness.rules` — execpolicy guard rules**: `npm test`/`yarn test`/`pnpm test` auto-allowed; `git push --force`, `git reset --hard`, `rm -rf`, `git clean -f`, SQL destructive statements (`DROP TABLE`, `DELETE FROM`) require user confirmation via `codex execpolicy`; 20 patterns verified with `codex execpolicy check`

### Changed

- **CLAUDE.md compressed to 120 lines**: Feature Table (5 items), skill category table (5 categories); full details moved to `docs/`
- **Implementer count auto-determination**: `max(1, min(独立タスク数, --parallel N, planner_max_parallel, 5))` — starvation prevention + hard cap at 5
- **`review-retake-loop.md`**: Added `review-result.json` write spec with JSON format, Reviewer→Lead delegation flow, and file lifecycle
- **`execution-flow.md` Phase C**: APPROVE fast-path check added as step 2; phase processing renumbered
- **`team-composition.md`**: Extended configuration (5 Implementers) cost estimate table added
- **`release-har` skill redesigned (Phase 14)**: Full redesign with Pre-flight checks, structured git log, Conventional Commits classification, Claude diff summarization (Highlights + Before/After), SemVer auto-detection, dry-run preview, 4-section Release Notes, Compare link auto-generation, `--announce` option, and `--dry-run` default gate; `references/release-notes-template.md` and `references/changelog-format.md` added

---

## [2.23.3] - 2026-02-22

### 🎯 What's Changed for You

**Codex integration is now explicitly CLI-first (`codex exec`) outside breezing, and Codex package parity includes the new `generate-slide` skill.**

| Before | After |
|--------|-------|
| `work`/`harness-review`/`codex-review` docs mixed Codex MCP wording with CLI execution examples | Non-breezing Codex flows are documented as CLI-only (`codex exec`) with consistent setup and troubleshooting |
| `codex-worker-setup.sh` checked MCP registration state | Setup now checks `codex exec` readiness directly (`codex_exec_ready`) |
| Codex package parity test did not block non-breezing MCP vocabulary regressions | New CLI-only regression checks added to `tests/test-codex-package.sh` |
| `generate-slide` existed in source/opencode but not in Codex package | `codex/.codex/skills/generate-slide/` is now included and parity tests pass |

### Added

- **Codex package skill parity**: Added `generate-slide` skill files to `codex/.codex/skills/`
- **CLI-only regression guard**: Added non-breezing Codex vocabulary checks to `tests/test-codex-package.sh`
- **README updates (EN/JA)**: Added `/generate-slide` command docs and slide-generation feature section

### Changed

- **Codex docs (non-breezing)**: Updated `work`, `harness-review`, `codex-review`, routing/setup references to CLI-first terminology and behavior (`codex exec`)
- **Codex setup reference**: Reworked `codex-mcp-setup.md` content into Codex CLI setup flow (legacy filename retained for compatibility)
- **README Codex review section (EN/JA)**: Clarified Codex second-opinion execution path as Codex CLI-based

### Fixed

- **Setup behavior mismatch**: Replaced MCP registration check in `scripts/codex-worker-setup.sh` with actual CLI execution readiness check
- **Codex mirror consistency**: Synced updated non-breezing Codex skill docs between `skills/` and `codex/.codex/skills/`

---

## [2.23.2] - 2026-02-22

### 🎯 What's Changed for You

**Codex skills now use fully native multi-agent vocabulary — CI checks pass, and `--claude` review routing is explicitly documented.**

| Before | After |
|--------|-------|
| Codex breezing/work skills contained Claude Code-specific terms (`delegate mode`, `TaskCreate`, `subagent_type`, etc.) | All 82+ occurrences replaced with Codex native API equivalents (`Phase B`, `spawn_agent`, `role`, etc.) |
| No `review_engine` matrix in Codex breezing/work SKILL.md | `review_engine` comparison table added with `codex` / `claude` columns |
| `--claude + --codex-review` conflict undocumented | Explicit conflict rule: mutually exclusive, fails before execution |
| State files referenced `.claude/state/` paths | State files use `${CODEX_HOME:-~/.codex}/state/harness/` paths |
| `opencode/` contained stale breezing files | Rebuilt `opencode/` — breezing removed (dev-only skill) |

### Fixed

- **Codex vocabulary migration**: replaced 82+ legacy Claude Code terms across 13 files in `codex/.codex/skills/breezing/` and `codex/.codex/skills/work/` — `delegate mode` → `Phase B`, `TaskCreate` → `spawn_agent`, `subagent_type` → `role:`/`spawn_agent()`, `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` → `config.toml [features] multi_agent`, `.claude/state/` → `${CODEX_HOME}/state/harness/`
- **`--claude` review routing**: added `review_engine` matrix table and `--claude + --codex-review` conflict rule to both `breezing/SKILL.md` and `work/SKILL.md`
- **OpenCode sync**: rebuilt `opencode/` to remove stale breezing files and routing-rules.md

---

## [2.23.1] - 2026-02-22

### 🎯 What's Changed for You

**Codex CLI setup now merges files instead of overwriting, and README setup instructions are clearer with a collapsible quick-start.**

| Before | After |
|--------|-------|
| `setup-codex.sh` overwrote all destination files on every sync | Merge strategy: new files added, existing files updated, user-created files preserved |
| Codex CLI Setup was a top-level README section | Moved to collapsible `<details>` block with step-by-step quick-start |
| `config.toml` had 4 agent definitions | 9 agents: added `task_worker`, `code_reviewer`, `codex_implementer`, `plan_analyst`, `plan_critic` |

### Changed

- **README (EN/JA)**: Codex CLI Setup section moved from top-level to collapsible `<details>` block with prerequisites, 3-step quick-start, and flag reference table
- **`setup-codex.sh`**: `sync_named_children()` rewritten with 3-way merge strategy — new files are copied, existing files are backed up and updated, destination-only files are preserved; log output now shows `(N new, N updated, N preserved, N skipped)`
- **`codex-setup-local.sh`**: same merge strategy applied to project-local setup script

### Added

- **`merge_dir_recursive()`** helper in both setup scripts for recursive directory merging with backup
- **5 new Codex agent definitions** in `setup-codex.sh` `config.toml` generation: `task_worker`, `code_reviewer`, `codex_implementer`, `plan_analyst`, `plan_critic` (Breezing roles)
- Idempotent agent injection: existing `config.toml` files receive missing agent entries without duplicating existing ones

---

## [2.23.0] - 2026-02-21

### 🎯 What's Changed for You

**Codex breezing now has its own Phase 0 (Planning Discussion) using Codex's native multi-agent API — Planner and Critic agents analyze your plan before implementation begins.**

| Before | After |
|--------|-------|
| Codex breezing Phase 0 was dead code (referenced Claude-only APIs) | Phase 0 uses `spawn_agent`/`send_input`/`wait`/`close_agent` natively |
| `config.toml` had 4 agent definitions | 9 agents defined including `plan_analyst`, `plan_critic`, `task_worker`, `code_reviewer`, `codex_implementer` |
| All breezing reference files were identical between Claude and Codex | 3 files now intentionally diverge with platform-native implementations |

### Added

- **Codex Phase 0 (Planning Discussion)**: ported from Claude Agent Teams to Codex native multi-agent API (`spawn_agent`/`send_input`/`wait`/`close_agent`)
- **5 new Codex agent definitions** in `config.toml`: `plan_analyst`, `plan_critic`, `task_worker`, `code_reviewer`, `codex_implementer`
- **Mirror sync divergence management** (D24, P20): 3 breezing files (`planning-discussion.md`, `execution-flow.md`, `team-composition.md`) now excluded from rsync to preserve Codex-native implementations

### Changed

- **Codex `planning-discussion.md`**: fully rewritten with Codex native API — Planner ↔ Critic dialogue via Lead relay pattern using `send_input` + `wait` loops
- **Codex `execution-flow.md`**: Phase 0 + Phase A spawn logic updated to `spawn_agent()` format; environment check now references `config.toml [features] multi_agent = true`
- **Codex `team-composition.md`**: all role definitions updated — `subagent_type` removed, `spawn_agent()` format, `SendMessage` → `send_input()`, `shutdown_request` → `close_agent()`

---

## [2.22.0] - 2026-02-21

### 🎯 What's Changed for You

**Security guardrails now apply automatically from the moment you install Harness — no `/harness-init` required. Permission policy hardened with least-privilege defaults and privacy-safe session logging.**

| Before | After |
|--------|-------|
| Security settings (deny/ask rules) required running `/harness-init` | Plugin settings applied automatically on install (CC 2.1.49+) |
| Plugin settings had a broad `allow` rule; no DB CLI protection | Least-privilege: removed blanket `allow`; added deny for `psql`/`mysql`/`mongo` |
| `stop-session-evaluator.sh` always returned `{"ok":true}` without reading input | Hook reads `last_assistant_message`, stores length+hash only (privacy-safe) with atomic writes |
| No hook for configuration file changes | New `ConfigChange` hook records config changes to breezing timeline when active |
| `npm install` / `bun install` ran without confirmation | Package manager installs now require user confirmation (`ask` rule) |

### Added

- **Plugin settings.json** (`.claude-plugin/settings.json`): default security permissions distributed with the plugin — active from install (CC 2.1.49+)
  - **Deny**: `.env`, secrets, SSH keys (`id_rsa`, `id_ed25519`), `.aws/`, `.ssh/`, `.npmrc`, `sudo`, `rm -rf/-fr`, DB CLIs (`psql`, `mysql`, `mongo`)
  - **Ask**: destructive git (`push --force`, `reset --hard`, `clean -f`, `rebase`, `merge`), package installs (`npm/bun/pnpm install`), `npx`/`npm exec`
- **`ConfigChange` hook** (`scripts/hook-handlers/config-change.sh`): records configuration file changes to `breezing-timeline.jsonl` when breezing is active; always non-blocking
  - Normalizes `file_path` to repo-relative paths in timeline logs
  - Portable timeout detection (`timeout`/`gtimeout`/`dd` fallback)
- **`last_assistant_message` support** in `stop-session-evaluator.sh`: reads CC 2.1.47+ Stop payload
  - Stores message length + SHA-256 hash only (no plaintext — privacy by design)
  - Atomic writes via `mktemp` (TOCTOU fix)
  - Portable hash detection (`shasum`/`sha256sum`)
- **CC 2.1.49 compatibility matrix** (`docs/CLAUDE_CODE_COMPATIBILITY.md`): added v2.1.43-v2.1.49 entries covering Plugin settings.json, Worktree isolation, Background agents, ConfigChange hook, Sonnet 4.6, WASM memory fix

### Changed

- **Breezing: Worktree isolation support** (CC 2.1.49+): documented `isolation: "worktree"` in `guardrails-inheritance.md` — parallel Implementers can now work on the same files without conflicts via git worktree isolation
- **Breezing: Agent model field fix** (CC 2.1.47+): documented model field behavior change in guardrails for correct agent spawning
- **Breezing: Background agents** (`background: true`): `video-scene-generator` agent now supports non-blocking background execution
- **Breezing: opencode mirror full sync**: all 10 breezing reference files (execution-flow, team-composition, review-retake-loop, session-resilience, planning-discussion, plans-to-tasklist, codex-engine, codex-review-integration, guardrails-inheritance, SKILL.md) synced to `opencode/skills/breezing/` for the first time
- **Breezing: Codex mirror updates**: all breezing reference files in `codex/.codex/skills/breezing/` updated to latest
- **Work skill**: major Codex mirror updates for auto-commit, auto-iteration, codex-engine, error-handling, execution-flow, parallel-execution, review-loop, scope-dialog, session-management
- **`quick-install.sh`**: added note that default security permissions apply automatically — no manual configuration needed
- **`claude-settings.md` skill**: added note that CC 2.1.49+ auto-applies plugin settings; manual `settings.json` generation only needed for project-specific additions
- **`settings.security.json.template`**: updated `_harness_version` and added `_harness_note` clarifying role separation from plugin settings; unified `rm -rf/-fr` deny variants
- **Version references**: updated from CC 2.1.38 to 2.1.49 across 16+ skill and agent files

### Security

- **Least-privilege enforcement**: removed overly broad `allow` from plugin settings.json; all permissions now explicit deny or ask
- **DB CLI deny rules**: `psql`, `mysql`, `mongod`, `mongo` blocked by default to prevent accidental data operations
- **Secret path expansion**: added `id_ed25519`, recursive `.ssh/`, `.aws/`, `.npmrc` to deny patterns
- **Privacy-safe session logging**: `last_assistant_message` stored as length+hash, not plaintext
- **Atomic file writes**: `session.json` updates use `mktemp` + `mv` to prevent TOCTOU race conditions
- All 3 Codex experts (Security/Quality/Architect) scored A on hardening review

---

## [2.21.0] - 2026-02-20

### 🎯 What's Changed for You

**Breezing now reviews your plan before coding starts. Phase 0 (Planning Discussion) runs by default—skip with `--no-discuss`.**

| Before | After |
|--------|-------|
| `/breezing` jumps straight into coding | Plan reviewed by Planner + Critic before implementation |
| No task validation before execution | V1–V5 checks (scope, ambiguity, overlap, deps, TDD) |
| All tasks registered at once | 8+ tasks auto-split into progressive batches |
| Implementers communicate only via Lead | Implementers can message each other directly |

### Added

- **Breezing Planning Discussion (Phase 0)**: pre-execution plan review with Planner + Critic teammates (default-on, skip with `--no-discuss`)
- **Task granularity validation (V1–V5)**: validates task scope, ambiguity, owns overlap, dependency consistency, and TDD markers before TaskCreate
- **Progressive Batch strategy**: automatic batch splitting for 8+ tasks with 60% completion triggers
- **Implementer peer communication (Pattern D)**: direct Implementer-to-Implementer knowledge sharing via SendMessage
- **Hook-driven signals**: `task-completed.sh` now generates `partial_review_recommended` and `next_batch_recommended` signals
- **Spec Driven Development integration**: `[feature:tdd]` markers in Plans.md trigger test-first task generation
- **New agents**: `plan-analyst` (task analysis) and `plan-critic` (Red Teaming review) for Phase 0

### Fixed

- **Signal threshold comparison**: Changed `-eq` to `-ge` in `task-completed.sh` to handle simultaneous task completions that skip exact threshold
- **Signal deduplication**: Added existing signal check before emitting to prevent duplicate signals
- **Signal generation fallback**: Added `python3` fallback for signal JSON generation when `jq` is unavailable
- **Completion counting**: Fixed `grep -c` overcounting in batch scope (now counts each task_id once regardless of retakes)
- **Document consistency**: Resolved contradictions between execution-flow.md, team-composition.md, and planning-discussion.md regarding round counts and V1-V4 skip policy
- **Signal session scoping**: Signals now include `session_id` and dedup is session-scoped, preventing prior sessions from suppressing signals
- **grep pattern safety**: Changed `grep -q` to `grep -Fq` (fixed-string match) for task_id lookups, preventing regex meta-character injection
- **stdin piping safety**: Changed `echo` to `printf '%s'` for JSON piping to jq/python3, preventing edge-case mangling
- **DRY signal construction**: Extracted `_build_signal_json` helper to eliminate jq/python3 fallback duplication in signal paths
- **Phase 0 handoff persistence**: Added `handoff` payload to breezing-active.json for Compaction resilience between Phase 0 and Phase A
- **Resume stale-ID reconciliation**: Added rules for mapping old task IDs to new IDs during session resume, with completion evaluation against active ID set

---

## [2.20.13] - 2026-02-19

### What's Changed

**Codex execution is now documented and validated as native multi-agent first, with `--claude` forcing both implementation and review delegation to Claude.**

| Before | After |
|--------|-------|
| Codex skill docs still mixed legacy task-team vocabulary and old state paths | Codex skill docs are aligned to native multi-agent tool flow (`spawn_agent`, `wait`, `send_input`, `resume_agent`, `close_agent`) and CODEX_HOME state paths |
| `--claude` behavior could read as implementation-only delegation in some references | `--claude` is now consistently specified as implementation + review delegation to Claude |
| Setup could leave `multi_agent` / role defaults implicit | Setup scripts now ensure `features.multi_agent=true` and harness agent role defaults in target `config.toml` |

### Changed

- Rewrote Codex distribution docs for `work`/`breezing` to use native multi-agent flow terminology and removed legacy task-team wording.
- Standardized runtime state references to `${CODEX_HOME:-~/.codex}/state/harness/` across Codex skill docs.
- Added explicit flag conflict rule: `--claude + --codex-review` fails before execution.
- Updated Codex setup references and README to reflect native multi-agent defaults and role declarations.
- Strengthened `tests/test-codex-package.sh` and CI to guard against legacy vocabulary regressions and enforce required multi-agent keywords/config defaults.

### Fixed

- Fixed inconsistent review routing by making `--claude` mode explicitly require Claude reviewer routing in both `work` and `breezing`.

---
## [2.20.11] - 2026-02-19

### Changed

- **Harness UI moved out of distribution scope**: tracked UI assets/skills/templates/hooks are excluded from release payload
- **SessionStart hooks simplified**: removed `harness-ui-register` execution from startup/resume

### Fixed

- **Issue #50**: removed distribution-path dependency on memory wrapper scripts with hardcoded absolute paths
  - distribution no longer tracks the 8 wrapper files (`scripts/harness-mem*`, `scripts/hook-handlers/memory-*.sh`)
  - hooks/config no longer reference those wrapper scripts

---

## [2.20.10] - 2026-02-18

### What's Changed

**Codex Harness now defaults to user-based installation, and Codex command execution is Codex-first with explicit `--claude` delegation.**

| Before | After |
|--------|-------|
| Codex setup copied `.codex` per project by default | Setup defaults to user scope (`${CODEX_HOME:-~/.codex}`), with `--project` as opt-in |
| `/work --codex` and `/breezing --codex` were primary for Codex execution | Codex is default engine; `--claude` explicitly delegates implementation |
| Codex setup guidance was mixed between project/user scopes | README + setup references are aligned to user-based rollout (JP/EN) |

### Changed

- Updated Codex setup scripts (`scripts/setup-codex.sh`, `scripts/codex-setup-local.sh`) to install skills/rules to `${CODEX_HOME:-~/.codex}` by default.
- Added explicit fallback mode `--project` for project-local deployment when needed.
- Updated Codex distribution docs and setup references to user-based defaults in both English and Japanese.
- Reworked Codex skill routing/docs so implementation intents resolve to Codex-first `/work`, with `--claude` for intentional delegation.
- Aligned `/breezing` recovery/state docs (`impl_mode`) with Codex-first runtime semantics.
- Synced release-related references and command docs to avoid setup drift between README, setup skill references, and Codex distribution docs.

---
## [2.20.9] - 2026-02-15

### 🎯 What's Changed for You

**In Codex mode, `harness-review` guidance is now consistently documented as delegating to Claude CLI (`claude -p`).**

| Before | After |
|--------|-------|
| Codex-side review docs mixed Codex/MCP wording and delegation targets | Codex-side docs consistently describe Claude CLI (`claude -p`) delegation flow |

### Changed

- Updated Codex-side review docs to align review mode wording, integration flow, and detection guidance around `claude -p` delegation.
- Documentation consistency cleanup for Codex review-mode references.

---
## [2.20.8] - 2026-02-14

### Changed

- **Claude Code 2.1.41/2.1.42 adaptation**: Updated compatibility matrix and recommended version to v2.1.41+
  - Added v2.1.39〜v2.1.42 entries to `docs/CLAUDE_CODE_COMPATIBILITY.md` (4 new version sections, 30+ feature rows)
  - Recommended version raised from v2.1.38+ to **v2.1.41+** (Agent Teams Bedrock/Vertex/Foundry model ID fix, Hook stderr visibility fix)
- **Breezing Bedrock/Vertex/Foundry note**: Added CC 2.1.41+ requirement note to `guardrails-inheritance.md` for non-Anthropic API users
- **Session `/rename` auto-naming**: Added CC 2.1.41+ auto-generate session name documentation to session skill
- **Troubleshoot `claude auth` commands**: Added CC 2.1.41+ `claude auth login/status/logout` to diagnostic table

---
## [2.20.7] - 2026-02-14

### Fixed

- **Stop hook "JSON validation failed" on every turn (#42)**: Replaced unreliable `type: "prompt"` hook with deterministic `type: "command"` hook (`stop-session-evaluator.sh`)
  - Root cause: prompt-type hook instructed the LLM to respond in JSON, but the model frequently returned natural language, causing repeated JSON parse errors
  - New command-based evaluator always outputs valid JSON, eliminating validation failures entirely
  - Both `hooks/hooks.json` and `.claude-plugin/hooks.json` updated in sync

---
## [2.20.6] - 2026-02-14

### Fixed

- **session-auto-broadcast.sh の hookEventName バリデーションエラー** (#41):
  - `hookEventName` を `"AutoBroadcast"` → `"PostToolUse"` に修正（4箇所）
  - `session-broadcast.sh` の `hookEventName` を `"Broadcast"` → `"PostToolUse"` に修正
  - subprocess の stdout 汚染を防止（`>/dev/null` リダイレクト追加）
  - `test-hook-event-names.sh` テスト追加（hookEventName 一貫性の回帰テスト）

---
## [2.20.5] - 2026-02-12

### Fixed

- **Breezing `--codex` subagent_type enforcement**: Fixed `--codex` flag being ignored during Implementer spawn
  - Root cause: `execution-flow.md` Step 3 hardcoded `task-worker` with no `--codex` branch
  - Added mandatory `impl_mode` branching to SKILL.md, execution-flow.md, and team-composition.md
  - Added three "absolute prohibition" rules: codex mode must use `codex-implementer`, standard mode must use `task-worker`, codex mode Lead must not Write/Edit source
  - Added explicit parallel spawn instruction: N Implementers spawned simultaneously (`N = min(independent_tasks, --parallel N, 3)`)
  - Compaction Recovery now restores correct subagent_type based on `impl_mode`

---

## [2.20.4] - 2026-02-11

### Fixed

- **Codex MCP → CLI migration (Phase 7 completion)**:
  - Replace all `mcp__codex__codex` text references with `codex exec (CLI)` in `pretooluse-guard.sh` (4 messages) and `codex-worker-engine.sh` (1 log message)
  - Remove MCP legacy note from `codex-review/SKILL.md`
  - Add `codex-cli-only.md` rule to `.claude/rules/` for prevention
  - Add PreToolUse hook failsafe: deny `mcp__codex__*` tool calls with localized message via `emit_deny` + `msg()` pattern
  - Add `.gitignore` patterns for opencode/codex mirror dev-only skills (`test-*`, `x-promo`, `x-release-harness`)

### Security

- **Codex MCP dual-defense**: Three-layer protection against deprecated MCP usage (text correction + hook block + rule file). Codex review: Security A, Architect B

---

## [2.20.3] - 2026-02-10

### Fixed

- **Hook handler security hardening** (Codex review Round 1-3):
  - Replace manual JSON string escaping with `jq -nc --arg` and `python3 json.dumps` for safe JSON construction
  - Fix Python code injection vulnerability: pass data via `sys.argv`/`stdin` instead of triple-quote interpolation
  - Fix `grep` failure under `set -euo pipefail` with `|| true`
  - Use `grep -F` for fixed-string matching (avoid regex metacharacter issues)
  - Add `chmod 700` on `.claude/state` directory
  - Add `tostring` guard for description truncation type safety
  - Add 5-second dedup for TeammateIdle events
  - Add JSONL rotation (500 → 400 lines) to prevent unbounded growth

---

## [2.20.2] - 2026-02-10

### Added

- **TeammateIdle/TaskCompleted hook handlers**: New `scripts/hook-handlers/teammate-idle.sh` and `task-completed.sh` log agent team events to `.claude/state/breezing-timeline.jsonl`
- **3-layer memory architecture (D22)**: Documented coexistence design for Claude Code auto memory, Harness SSOT, and Agent Memory in `decisions.md`
- **Task(agent_type) pattern (P18)**: Documented sub-agent type restriction syntax in `patterns.md`

### Changed

- **Claude Code 2.1.38+ adaptation**: Updated Feature Table in CLAUDE.md with 6 new rows (TeammateIdle/TaskCompleted Hook, Agent Memory, Fast mode, Auto Memory, Skill Budget Scaling, Task(agent_type))
- **Version references**: Updated all "CC 2.1.30+" references to "CC 2.1.38+" across 16+ skill and agent files
- **Skill budget scaling**: Relaxed 500-line hard rule to recommendation in `skill-editing.md`, noting CC 2.1.32+ 2% context window scaling
- **Session memory**: Added "Auto Memory Relationship (D22)" section to `session-memory/SKILL.md` and `memory/SKILL.md`
- **Breezing execution flow**: Updated hook implementation status to "implemented" in `execution-flow.md`
- **Guardrails inheritance**: Added Task(agent_type) to safety mechanism table

---

## [2.20.1] - 2026-02-10

### Fixed

- **PostToolUse hook syntax error**: Fix bash parser error in `posttooluse-tampering-detector.sh` caused by `|| true` after heredoc inside command substitution
- **python3 fallback in all hooks**: Replace heredoc python3 fallback with `python3 -c` in all 10 hook scripts to fix stdin conflict
- **POSIX compliance**: Replace `echo` with `printf '%s'` for safe input piping, `echo -e` with `printf '%b'`
- **Pattern matching**: Replace `echo | grep -qE` with `[[ =~ ]]` for 6 pattern checks (with word boundaries)
- **Error handling**: Change `set -euo pipefail` to `set +e` to match all other PostToolUse scripts
- **Bilingual warnings**: Add English + Japanese warning messages to hook scripts

---

## [2.20.0] - 2026-02-08

### 🎯 What's Changed for You

**28 skills consolidated to 19. Breezing now runs with Phase A/B/C separation, teammate permissions fixed, and repo cleaned up.**

| Before | After |
|--------|-------|
| `memory`, `sync-ssot-from-memory`, `cursor-mem` as 3 skills | Unified `memory` (SSOT promotion + memory search in references) |
| `setup`, `setup-tools`, `harness-mem`, `codex-setup`, `2agent`, `localize-rules` as 6 skills | Unified `setup` (routing table dispatches to references) |
| `ci`, `agent-browser`, `x-release-harness` visible as slash commands | Hidden with `user-invocable: false` (auto-load still works) |
| Delegate mode ON at breezing start → bypass permissions lost | Phase A (prep) maintains bypass → delegate only in Phase B |
| Delegate mode stays on during completion → commit restricted | Phase C exits delegate → Lead can commit directly |
| Teammates auto-denied Bash due to "prompts unavailable" | `mode: "bypassPermissions"` + PreToolUse hooks for safety |
| Build artifacts, dev docs, lock files tracked in git | 33 files untracked, .gitignore updated |

### Changed

- **Skill consolidation (28 → 19)**:
  - `/memory`: Absorbed `sync-ssot-from-memory` and `cursor-mem`
  - `/setup`: Absorbed `setup-tools`, `harness-mem`, `codex-setup`, `2agent`, `localize-rules`
  - `/troubleshoot`: Added CI failure triggers to description
- **Breezing Phase separation**: Restructured execution flow into Phase A (Pre-delegate) / Phase B (Delegate) / Phase C (Post-delegate)
  - Phase A: Maintain user's permission mode while initializing Team and spawning teammates
  - Phase B: Delegate mode — Lead uses only TaskCreate/TaskUpdate/SendMessage
  - Phase C: Exit delegate, then run integration verification, commit, and cleanup
- **Teammate permission model**: All teammate spawns use `mode: "bypassPermissions"` with PreToolUse hooks as safety layer
  - PreToolUse hooks fire independently of permission system (official spec)
  - Safety layers: disallowedTools + spawn prompt constraints + .claude/rules/ + Lead monitoring
- **English-only releases**: GitHub release notes now written in English. Updated release rules and skills.
- **All related docs updated**: execution-flow.md, team-composition.md, codex-engine.md, guardrails-inheritance.md, session-resilience.md

### Added

- `skills/memory/references/cursor-mem-search.md` - Cursor memory search reference
- `skills/setup/references/harness-mem.md` - Harness-Mem setup reference
- `skills/setup/references/localize-rules.md` - Rule localization reference
- **Codex first-use check hook**: Auto-runs `check-codex.sh` on first `/codex-review` use (`once: true`)
- **timeout/gtimeout detection**: Guides macOS users to `brew install coreutils`

### Fixed

- **Codex review fixes (22 issues)**: pretooluse-guard JSON parse consolidation (5→1 jq call), symlink security guard, session-monitor `eval` removal
- **macOS compatibility**: All docs `timeout N codex exec` → `$TIMEOUT N codex exec` (GNU coreutils independent)
- **Teammate Bash auto-deny**: Resolved "prompts unavailable" error for background teammates

### Removed

- **Untracked 33 files**: `mcp-server/dist/` (24 build artifacts), `docs/design/` (2), `docs/slides/` (1), `docs/claude-mem-japanese-setup.md`, dev-only docs (3), lock files (2)
- **Archived skills**: `sync-ssot-from-memory`, `cursor-mem`, `setup-tools`, `harness-mem`, `codex-setup`, `2agent`, `localize-rules` → `skills/_archived/`

---

## [2.19.0] - 2026-02-08

### 🎯 What's Changed for You

**5つの実装コマンドを `/work` と `/breezing` の2つに統一。両方 `--codex` 対応。**

| Before | After |
|--------|-------|
| `/work`, `/ultrawork`, `/breezing`, `/breezing-codex`, `/codex-worker` の5コマンド | `/work` と `/breezing` の2コマンドに統一 |
| コマンドの使い分けが複雑 | `/work` = Claude 実装、`/breezing` = チーム完走 |
| Codex は別コマンド (`/codex-worker`, `/breezing-codex`) | `--codex` フラグで統一切り替え |
| スコープ指定方法がコマンドごとに異なる | 両コマンド共通の対話式スコープ確認 |

### Changed

- **`/work` 全面改修**: 対話式スコープ確認 + タスク数に応じた自動戦略選択
  - 1タスク → 直接実装、2-3 → 並列、4+ → 自動反復（旧 ultrawork 統合）
  - `--codex` フラグで Codex MCP 実装委託モード
  - 新リファレンス: scope-dialog.md, auto-iteration.md, codex-engine.md
- **`/breezing` 更新**: `--codex` フラグ統合（旧 breezing-codex 吸収）
  - 対話式スコープ確認の追加
  - Codex Implementer 連携を codex-engine.md に集約
- **pretooluse-guard.sh**: `ultrawork-active.json` → `work-active.json` に統一
  - 後方互換: 旧ファイル名もフォールバックで検出

### Removed

- **ultrawork** スキル → `/work all` で同等機能（`skills/_archived/` に移動）
- **breezing-codex** スキル → `/breezing --codex` で同等機能（`skills/_archived/` に移動）
- **codex-worker** スキル → `/work --codex` で同等機能（`skills/_archived/` に移動）

---

## [2.18.11] - 2026-02-06

### 🎯 What's Changed for You

**In `--codex` mode, Claude now acts as PM and Edit/Write are automatically blocked**

| Before | After |
|--------|-------|
| Claude could edit directly in `--codex` mode | Edit/Write blocked except for Plans.md |
| Ambiguous role separation | Clear PM (Claude) vs Worker (Codex) separation |

### Added

- **breezing skill (v2)**: Full auto task completion using Agent Teams
  - Lead in delegate mode (coordination only), Implementer for coding, independent Reviewer
  - `--codex-review` for multi-AI review integration
  - session_id-based Hook enforcement: Reviewer Read-only, Implementer file ownership (pretooluse-guard.sh)
  - Flexible flow: Lead-autonomous stages replace rigid Phase 0-4
  - State simplification: Agent Teams TaskList as SSOT, breezing-active.json metadata-only
  - Peer-to-peer: Reviewer↔Implementer direct dialogue for lightweight questions
  - Agent Trace: per-Teammate metrics in completion reports
- **Codex mode guard**: Added Codex mode detection to `pretooluse-guard.sh`
  - Claude functions as PM, delegating implementation to Codex Worker
  - Enabled via `codex_mode: true` in `ultrawork-active.json`
  - Only Plans.md state marker updates allowed

### Changed

- **Codex review improvements**: Enhanced parallel review quality
  - SSOT-aware reviews (considers decisions.md/patterns.md)
  - Output limit relaxed 1500 → 2500 chars for thorough analysis
  - Clear termination conditions (APPROVE when Critical/High = 0)
  - Fixed "nitpicking" issue (Low/Medium only → APPROVE)
- Minor expert template fixes

---

## [2.18.10] - 2026-02-06

### Added

- **Agent persistent memory**: Added `memory: project/user` to all 7 agents
  - Subagents can now build institutional knowledge across conversations
  - Security: Read-only agents (code-reviewer, project-analyzer) keep Bash/Write/Edit disabled
  - Privacy guards: Each agent documents forbidden data (secrets, PII, source code snippets)

---

## [2.18.7] - 2026-02-05

### Changed

- **Claude guardrails**: Stop prompting on normal `git push`; prompt only on `git push -f/--force/--force-with-lease`.

---

## [2.18.6] - 2026-02-05

### Fixed

- **Codex guardrails**: `harness.rules` now parses reliably and avoids prompting on safe commands (e.g. `git clean -n`, `sudo -n true`).
- **Claude guardrails**: `templates/claude/settings.security.json.template` now uses valid permission syntax (`:*`) and prompts only on destructive variants.

### Changed

- **Codex package test**: Added rule example validation to prevent startup parse errors.

---

## [2.18.5] - 2026-02-05

### Added

- **gogcli-ops skill**: Google Workspace CLI operations (Drive/Sheets/Docs/Slides)
  - Auth workflow and account selection
  - URL-to-ID resolution via `gog_parse_url.py`
  - Read-only by default, write requires confirmation

---

## [2.18.4] - 2026-02-04

### Added

- **Codex setup command**: Added `/codex-setup` skill and `scripts/codex-setup-local.sh`
- **Setup tools**: `/setup-tools codex` subcommand for in-session Codex setup
- **Harness init/update**: Optional Codex CLI sync during `/harness-init` and `/harness-update`

---

## [2.18.2] - 2026-02-04

### Added

- **Codex CLI distribution**: Added `codex/.codex` with full skills and temporary Rules guardrails
- **Codex setup**: Added `scripts/setup-codex.sh` and `codex/README.md`
- **Codex AGENTS**: Added `codex/AGENTS.md` tuned for `$skill` usage
- **Codex package test**: Added `tests/test-codex-package.sh`

### Changed

- **Docs**: README now includes Codex CLI setup instructions

---

## [2.18.1] - 2026-02-04

### Added

- **Aivis/VOICEVOX TTS support**: Added Japanese TTS providers to generate-video skill
  - `aivis`: Aivis Cloud API (speaker_id, intonation_scale, etc.)
  - `voicevox`: VOICEVOX (character voices like Zundamon)
  - Sample character configurations included

### Changed

- **MCP server optional**: Removed `.mcp.json`, excluded mcp-server from distribution
  - Users who need it can set up separately

---

## [2.18.0] - 2026-02-04

### Added

- **Claude Code 2.1.30 compatibility**: Full integration with new features
  - **AgentTrace v0.3.0**: Task tool metrics (tokenCount, toolUses, duration) in `docs/AGENT_TRACE_SCHEMA.md`
  - **`/debug` command integration**: troubleshoot skill now routes to `/debug` for complex session issues
  - **PDF page range reading**: notebookLM and harness-review support `pages` parameter for large documents
  - **Git log extended flags**: harness-review, CI, harness-release use `--format`, `--raw`, `--cherry-pick`
  - **OAuth `--client-id/--client-secret`**: codex-mcp-setup.md documents DCR-incompatible MCP setup
  - **68% memory optimization**: session-memory and session skills document `--resume` benefits
  - **Subagent MCP access**: task-worker and codex-worker document MCP tool sharing (bugfix in CC 2.1.30)
  - **Accessibility settings**: harness-ui documents `reducedMotion` setting

---

## [2.17.10] - 2026-02-04

### Added

- **PreCompact/SessionEnd hooks**: Support automatic session state save and cleanup
- **AgentTrace v0.2.0**: Added Attribution field for plugin attribution tracking
- **Sandbox settings template**: Added `templates/settings/harness-sandbox.json`

### Changed

- **context: fork added**: deploy/generate-video/memory/verify skills now use isolated context
- **release → harness-release**: Renamed to avoid conflict with Claude Code built-in command

---

## [2.17.9] - 2026-02-04

### Changed

- **Codex mode as default**: New project config template now defaults to `review.mode: codex`
- **Worktree necessity check**: `/ultrawork --codex` now auto-determines if Worktree is actually needed
  - Single task, all sequential dependencies, or file overlap → fallback to direct execution mode
  - Avoids unnecessary Worktree creation overhead

---

## [2.17.8] - 2026-02-04

### Fixed

- **release skill**: Fix `/release` not launching via Skill tool
  - Removed `disable-model-invocation: true`

---

## [2.17.6] - 2026-02-04

### 🎯 What's Changed for You

**generate-video スキルが JSON Schema 駆動のハイブリッドアーキテクチャに進化、README も刷新されました**

| Before | After |
|--------|-------|
| 動画生成の設定がコードに散在 | JSON Schema でシナリオを一元管理 |
| README の構成が長大 | TL;DR: Ultrawork セクションで即座に始められる |
| スキル説明が英語のみ | 28個のスキル description が日本語化 + ユーモア表現 |

### Added

- **generate-video JSON Schema Architecture** (#37)
  - `scenario-schema.json` でシナリオ構造を厳密定義
  - `validate-scenario.js` でセマンティック検証
  - `template-registry.js` でテンプレート管理
  - パストラバーサル攻撃対策を実装

- **TL;DR: Ultrawork セクション**: README に「説明が長い？これだけ」セクション追加
  - 日本語版にも「🪄 説明が長い？ならこれ: Ultrawork」として追加

### Changed

- **スキル description 日本語化**: 28個のスキルに日本語の説明とユーモア表現を追加
- **README 構成整理**: Install → TL;DR → Core Loop の流れに最適化
- **スキル数更新**: 42 → 45 スキル

### Fixed

- `validate-scenario.js`: セマンティックエラーフィルタリングのバグ修正
- `TransitionWrapper.tsx`: `slideIn` → `slide_in` でスキーマ命名規則に統一

---

## [2.17.3] - 2026-02-03

### 🎯 What's Changed for You

**Ultrawork がレビュー後に自動で自己修正ループに入るようになりました**

| Before | After |
|--------|-------|
| レビュー後に手動でプロンプト入力が必要 | APPROVE まで自動修正ループ |
| Codex 有無を手動で指定 | Codex MCP 自動検出 + フォールバック |
| 改善方法が不明確 | 「🎯 How to Achieve A」で改善指針を明示 |

### Added

- **自己修正ループ**: `/harness-review` 実行後、APPROVE になるまで自動で修正を繰り返す
  - リトライ状態管理（`ultrawork-retry.json`）で進捗追跡
  - REJECT/STOP は即停止して手動介入を促す
  - 最大3回のリトライ後に STOP

- **検証全実行規則**: 存在する検証スクリプトを優先順で全て実行し、失敗で即停止

- **改善指針テンプレート**: 「🎯 How to Achieve A」セクションで A 評価達成方法を明示
  - Decision 別統一フォーマット（APPROVE/REQUEST CHANGES/REJECT/STOP）

### Changed

- **Codex 自動検出**: Codex MCP が利用可能な場合は自動で Codex モードに切り替え
  - 利用不可の場合はサブエージェント並列にフォールバック
  - `timeout_ms`（ミリ秒単位）でタイムアウト設定可能

- **差分計算改善**: `merge-base` 基準で変更ファイル数を算出
  - staged/unstaged 差分も含む
  - 初回コミット/マージにも対応

- **review_aspects 検出**: パスベースの正規表現で決定的に判定

---

## [2.17.2] - 2026-02-03

### 🎯 What's Changed for You

**Codex Worker 完了時に Plans.md が自動更新されるようになりました**

| Before | After |
|--------|-------|
| 作業完了後に手動で Plans.md を更新 | スキルが自動で `cc:done` に更新 |

### Added

- **Plans.md 自動更新**: Codex Worker スキル完了時に必ずタスク完了処理を実行
  - 該当タスクを自動特定
  - `[ ]` → `[x]`, `cc:WIP` → `cc:done` に更新
  - タスクが見つからない場合はユーザーに確認

### Changed

- Codex Worker スクリプト品質改善（共通ライブラリ化、セキュリティ強化）

---

## [2.17.1] - 2026-02-03

### Added

- **Agent Trace**: Track AI-generated code edits for session context visibility
  - `emit-agent-trace.js`: PostToolUse hook records Edit/Write operations to `.claude/state/agent-trace.jsonl`
  - `agent-trace-schema.json`: JSON Schema (v0.1.0) for trace records
  - Stop hook now shows project name, current task, and recent edits at session end
  - `sync-status` skill now includes Agent Trace data for progress verification
  - `session-memory` skill now reads Agent Trace for cross-session context

### Changed

- Stop hook (`session-summary.sh`) enhanced with Agent Trace information display
- VCS info retrieval optimized: single `git status --porcelain=2 -b -uno` call with 5s TTL cache
- Repo root detection no longer spawns git process (walks up directory tree)

### Fixed

- Security hardening for trace file operations (symlink checks, permission enforcement)
- Rotation concurrency protection with lock file (O_CREAT|O_EXCL pattern)

---

## [2.17.0] - 2026-02-03

### Added

- **Codex Worker**: Delegate implementation tasks to OpenAI Codex as parallel workers
  - `codex-worker` skill for single task delegation
  - `ultrawork --codex` for parallel worker execution with git worktrees
  - Quality gates: evidence verification, lint/type-check, test, tampering detection
  - File locking mechanism with TTL and heartbeat
  - Automatic Plans.md update on task completion

### Changed

- Skills `codex-worker` and `codex-review` now have explicit routing rules (Do NOT Load For sections)
- Improved skill description for better auto-loading accuracy
- Added 5 shell scripts: `codex-worker-setup.sh`, `codex-worker-engine.sh`, `codex-worker-lock.sh`, `codex-worker-quality-gate.sh`, `codex-worker-merge.sh`
- Added integration test: `tests/test-codex-worker.sh`
- Added reference documentation: `skills/codex-worker/references/*.md`

### Fixed

- Shell script security improvements (jq injection, git option injection, value validation)
- POSIX compatibility for grep patterns (`\s` to `[[:space:]]`)
- Arithmetic operation in `set -e` context

---

## [2.16.21] - 2026-02-03

### Changed

- `ultrawork` Codex Mode options (`--codex`, `--parallel`, `--worktree-base`) moved to Design Draft
  - These features are planned but not yet implemented
  - Documentation now clearly marks them as "(Design Draft / 未実装)"
- Added `skills/ultrawork/references/codex-mode.md` as design draft documentation
- Added Codex Worker scripts and references (untracked, for future implementation)

---

## [2.16.20] - 2026-02-03

### Changed

- Centralized skill routing rules to `skills/routing-rules.md` (SSOT pattern)
- Made `codex-review` and `codex-worker` routing deterministic (removed context judgment)

---

## [2.16.19] - 2026-02-03

### Fixed

- Reduced duplicate display of Stop hook reason (now outputs keywords only)

---

## [2.16.17] - 2026-02-03

### 🎯 What's Changed for You

**Skills now show usage hints in autocomplete**

| Before | After |
|--------|-------|
| `/harness-review` | `/harness-review [code|plan|scope]` |
| `/troubleshoot` | `/troubleshoot [build|test|runtime]` |

### Added

- Usage hints (`argument-hint`) added to 17 skills
- Inter-session notifications (useful for multi-session workflows)

### Changed

- Updated CI/tests/docs for Skills-only architecture

---

## [2.16.14] - 2026-02-02

### 🎯 What's Changed for You

**Implementation requests are now automatically registered in Plans.md**

| Before | After |
|--------|-------|
| Ad-hoc requests not tracked | All tasks recorded in Plans.md |
| Hard to track progress | `/sync-status` shows full picture |

---

## [2.16.11] - 2026-02-02

### 🎯 What's Changed for You

**Commands have been unified into Skills (usage unchanged)**

| Before | After |
|--------|-------|
| `/work`, `/harness-review` as commands | Same names, now powered by skills |
| Internal skills (impl, verify) in menu | Hidden (less noise) |
| `dev-browser`, `docs`, `video` | Renamed to `agent-browser`, `notebookLM`, `generate-video` |

### Changed

- README rewritten for VibeCoders (added troubleshooting, uninstall)
- CI scripts updated for Skills structure

---

## [2.16.5] - 2026-01-31

### 🎯 What's Changed for You

**`/generate-video` now supports AI images, BGM, subtitles, and visual effects**

| Before | After |
|--------|-------|
| Manual image preparation | AI auto-generates (Nano Banana Pro) |
| No BGM/subtitles | Royalty-free BGM, Japanese subtitles |
| Basic transitions only | GlitchText, Particles, and more |

---

## [2.16.0] - 2026-01-31

### 🎯 What's Changed for You

**`/ultrawork` now requires fewer confirmations for rm -rf and git push (experimental)**

| Before | After |
|--------|-------|
| rm -rf always asks | Only paths approved in plan auto-approved |
| git push always asks | Auto-approved during ultrawork (except force) |

---

## [2.15.0] - 2026-01-26

### 🎯 What's Changed for You

**Full OpenCode compatibility mode added**

| Before | After |
|--------|-------|
| Separate setup needed for OpenCode | `/setup-opencode` auto-configures |
| Different skills/ structure | Same skills work in both environments |

---

## [2.14.0] - 2026-01-16

### 🎯 What's Changed for You

**`/work --full` enables parallel task execution**

| Before | After |
|--------|-------|
| Tasks run one at a time | `--parallel 3` runs up to 3 concurrently |
| Manual completion checks | Each worker self-reviews autonomously |

---

## [2.13.0] - 2026-01-14

### 🎯 What's Changed for You

**Codex MCP parallel review added**

| Before | After |
|--------|-------|
| Claude reviews alone | 4 Codex experts review in parallel |
| One perspective at a time | Security/Quality/Performance/a11y simultaneously |

---

## [2.12.0] - 2026-01-10

### Added

- **Harness UI Dashboard** (`/harness-ui`) - Track progress in browser
- **Browser Automation** (`agent-browser`) - Page interactions & screenshots

---

## [2.11.0] - 2026-01-08

### Added

- **Inter-session Messaging** - Send/receive messages between Claude Code sessions
- **CRUD Auto-generation** (`crud` skill) - Generate endpoints with Zod validation

---

## [2.10.0] - 2026-01-04

### Added

- **LSP Integration** - Go-to-definition, Find-references for accurate code understanding
- **AST-Grep Integration** - Structural code pattern search

---

## Earlier Versions

For v2.9.x and earlier, see [GitHub Releases](https://github.com/Chachamaru127/claude-code-harness/releases).

[Unreleased]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.16.0...HEAD
[3.16.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.15.0...v3.16.0
[3.15.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.14.0...v3.15.0
[3.10.3]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.10.2...v3.10.3
[3.10.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.10.1...v3.10.2
[3.10.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.10.0...v3.10.1
[3.10.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.9.0...v3.10.0
[3.9.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.7.2...v3.9.0
[3.7.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.7.1...v3.7.2
[3.7.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.7.0...v3.7.1
[3.7.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.6.0...v3.7.0
[3.4.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.4.0...v3.4.1
[3.4.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.4.1...v3.4.2
[3.5.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.4.2...v3.5.0
[3.4.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.3.1...v3.4.0
[3.3.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.3.0...v3.3.1
[3.3.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v3.2.0...v3.3.0
[2.26.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.26.0...v2.26.1
[2.26.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.25.0...v2.26.0
[2.25.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.24.0...v2.25.0
[2.24.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.23.6...v2.24.0
[2.23.6]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.23.5...v2.23.6
[2.23.5]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.23.3...v2.23.5
[2.23.3]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.23.2...v2.23.3
[2.23.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.23.1...v2.23.2
[2.23.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.23.0...v2.23.1
[2.23.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.22.0...v2.23.0
[2.22.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.21.0...v2.22.0
[2.21.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.13...v2.21.0
[2.20.13]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.11...v2.20.13
[2.20.11]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.10...v2.20.11
[2.20.10]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.9...v2.20.10
[2.20.9]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.8...v2.20.9
[2.20.8]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.7...v2.20.8
[2.20.7]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.6...v2.20.7
[2.20.6]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.5...v2.20.6
[2.20.5]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.4...v2.20.5
[2.20.4]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.3...v2.20.4
[2.20.3]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.2...v2.20.3
[2.20.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.1...v2.20.2
[2.20.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.20.0...v2.20.1
[2.20.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.19.0...v2.20.0
[2.19.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.11...v2.19.0
[2.18.11]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.10...v2.18.11
[2.18.10]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.7...v2.18.10
[2.18.7]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.6...v2.18.7
[2.18.6]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.5...v2.18.6
[2.18.5]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.4...v2.18.5
[2.18.4]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.2...v2.18.4
[2.18.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.1...v2.18.2
[2.18.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.18.0...v2.18.1
[2.18.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.10...v2.18.0
[2.17.10]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.9...v2.17.10
[2.17.9]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.8...v2.17.9
[2.17.8]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.6...v2.17.8
[2.17.6]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.3...v2.17.6
[2.17.3]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.2...v2.17.3
[2.17.2]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.1...v2.17.2
[2.17.1]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.17.0...v2.17.1
[2.17.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.21...v2.17.0
[2.16.21]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.20...v2.16.21
[2.16.20]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.19...v2.16.20
[2.16.19]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.17...v2.16.19
[2.16.17]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.14...v2.16.17
[2.16.14]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.11...v2.16.14
[2.16.11]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.5...v2.16.11
[2.16.5]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.16.0...v2.16.5
[2.16.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.15.0...v2.16.0
[2.15.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.14.0...v2.15.0
[2.14.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.13.0...v2.14.0
[2.13.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.12.0...v2.13.0
[2.12.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.11.0...v2.12.0
[2.11.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.10.0...v2.11.0
[2.10.0]: https://github.com/Chachamaru127/claude-code-harness/compare/v2.9.24...v2.10.0
