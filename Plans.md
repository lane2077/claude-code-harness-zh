# Claude Code Harness — Plans.md

最后归档：2026-03-08（Phase 17〜24 → `.claude/memory/archive/Plans-2026-03-08-phase17-24.md`）

---

## Phase 34: 修复 Feature Table 对齐问题 + 实现未充分利用的 upstream 能力

作成日: 2026-04-02
目的: 彻底消除 Feature Table 中“写了但没有真正用起来”的落差，并提升 Harness 在 Claude / Codex 两种上下文中的可靠性与可用度

### 设计方针

- P0 先“修正不实表述”，让 Feature Table 与真实状态对齐
- P1 追求最小投入换最大收益，优先做 PostCompact WIP 恢复和 HTTP hook 实用例
- P2 聚焦 Codex parity 与安全能力，补上 Codex Worker 的 effort 传递和 security review profile
- P3 做中期基础设施强化，包括 OTel 形式转换与 dual review

### Phase 34.0: 修正 Feature Table 中的夸大表述 [P0]

Purpose: 消除 Feature Table 文案与真实状态之间的偏差，恢复 Harness 的可信度

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 34.0.1 | 修正 Feature Table（CLAUDE.md + docs/CLAUDE-feature-table.md）中与真实状态不一致的 7 处表述：HTTP hooks→仅模板、OTel→自定义 JSONL、Analytics Dashboard→规划中、LSP→CC native、Auto Mode→RP Phase 1、Slack→未来支持、Desktop Scheduled Tasks→CC native | 7 处表述全部与实际状态一致，不再存在会让人误读为“已实现”的表达 | - | cc:完了 |

### Phase 34.1: 高即时收益的实现 [P1]

Purpose: 用最小工作量修复 Feature Table 对齐问题，并提升长会话质量

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 34.1.1 | 通过 PostCompact hook 把 PreCompact 保存的 WIP 任务信息以 `systemMessage` 形式恢复出来 | `post-compact.sh` 能读取并重新注入 WIP 信息，使压缩后依然保留任务状态 | 34.0.1 | cc:完了 |
| 34.1.2 | 在 hooks.json 中加入供 TaskCompleted 使用的 HTTP hook，并实现仅在设置 `HARNESS_WEBHOOK_URL` 时才发送通知的 opt-in 外部通知 | hooks.json 中存在至少 1 条 `type: "http"` 记录，且在未设置 URL 时会非阻塞跳过 | 34.0.1 | cc:完了 |

### Phase 34.2: Codex parity + 安全 [P2]

Purpose: 确保 Codex Worker 的实现质量，以及安全评审的独立性

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 34.2.1 | 为 harness-review 增加 `--security` 标志，并实现一个聚焦 OWASP Top 10 + 认证/授权 + 数据暴露问题的 reviewer profile | 执行 `/harness-review --security` 时能启动 security profile，并在 review-result 中包含安全专用 checks | 34.1.1 | cc:完了 |
| 34.2.2 | 在 codex-companion.sh 的 task 调用流程里，根据 Plans.md 的任务信息计算并传递 effort level | Codex Worker 可以接收到 effort，复杂任务会自动应用更高 effort | - | cc:完了 |

### Phase 34.3: 监控基础设施 + Codex Review 整合 [P3]

Purpose: 提升运维监控能力，以及通过多模型视角提高评审质量

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 34.3.1 | 让 emit-agent-trace.js 的输出更贴近 OTel Span JSON 形式，并在设置 `OTEL_EXPORTER_OTLP_ENDPOINT` 时才发送 OTLP HTTP | 配置 OTel endpoint 后能发送 span；未配置时则回退到现有 JSONL | 34.0.1 | cc:完了 |
| 34.3.2 | 为 harness-review 增加 `--dual` 标志，并行运行 Claude Reviewer 与 Codex Reviewer，再合并 verdict | 执行 `/harness-review --dual` 时能得到两份 verdict，并完成最终判定整合 | 34.2.1 | cc:完了 |

---

## Phase 32: 基于 Anthropic 文章的 long-running harness 加固

作成日: 2026-03-30
目的: 把 Anthropic 关于 long-running apps 的设计经验引入 Claude Harness，一次性解决自评偏差、context anxiety、缺少 Sprint Contract、过度依赖静态评审，以及 Codex 侧 continuity 不完整等问题

### 设计方针

- 不再只是“去评审一下”，而是转向“由独立 Evaluator 按可执行标准做判断”
- 降低对 compaction 的依赖，把结构化 handoff artifact + 战略性 reset 作为标准路径
- 以 Plans.md 中的 DoD 为起点，但在实现前升级成 Sprint Contract
- 为避免 Claude / Codex 之间语义分叉，contract / handoff / telemetry 一律使用共通 artifact
- 对新增组件显式记录 assumption，并把未来移除条件一并纳入设计

### 优先级矩阵

| 优先级 | Phase | 内容 | 任务数 | 依赖 |
|--------|-------|------|---------|------|
| **Required** | 32.0 | 独立 Reviewer 覆盖所有模式 + 弱化 Self-review 的职责 | 3 | 无 |
| **Required** | 32.1 | Sprint Contract + Context Reset/Handoff + Codex continuity | 4 | 32.0 |
| **Recommended** | 32.2 | Runtime / Browser evaluator 与 calibration loop | 3 | 32.1 |
| **Recommended** | 32.3 | Assumption Registry + prompt language + per-agent telemetry | 3 | 32.1 |

合计：**13 个任务**

---

### Phase 32.0: 让独立 Reviewer 覆盖所有模式 [P0]

Purpose: 把文章里最核心的“规避自评偏差”原则标准化，不只用于 Breezing，也覆盖 Solo / Sequential / Codex 路径

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 32.0.1 | 重构 `harness-work` 的 Solo / Sequential / Codex 执行流程，把 Worker 的 self-review 降级为“实现前后 preflight”，最终 verdict 一律由独立 Reviewer 或只读 review runner 给出 | 所有模式都要求在 `cc:完了` 之前拿到独立 verdict，Worker 不能单独宣布完成 | - | cc:完了 |
| 32.0.2 | 将 Reviewer 的输出契约统一为 `review-result.json` 一类共通 artifact，并以机器可读方式保留 `verdict`、`checks`、`gaps`、`followups` | Claude / Codex / Breezing 的 review artifact 形式统一，可用于差异对比和重新评估 | 32.0.1 | cc:完了 |
| 32.0.3 | 更新 `README`、`team-composition`、`harness-work`、`harness-review` 和 evidence 文档，使其统一采用“self-review 只是辅助，独立 review 才是完成条件”的新契约 | 说明、skill、docs、evidence 中对 review 职责的表述一致，不再保留旧说法 | 32.0.1, 32.0.2 | cc:完了 |

### Phase 32.1: Sprint Contract 与 Context Reset/Handoff [P0]

Purpose: 让实现前的成功标准达成一致，并把长时间运行中的 state 继承提升为 first-class artifact

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 32.1.1 | 从 `Plans.md` 的 DoD / Depends 生成 `sprint-contract.json`，并在 Worker 开始前由 Reviewer 追加 `checks`、`non_goals`、`runtime_validation`、`risk_flags` 以形成共识 | 在任务开始前会生成 contract artifact，未达成共识前 Worker 不能开始实现 | 32.0.1 | cc:完了 |
| 32.1.2 | 扩展 `pre-compact` / `post-compact` / `session-init` / `session-resume`，在 `handoff artifact` 中保存并重读 `previous_state`、`next_action`、`open_risks`、`failed_checks`、`decision_log` | handoff artifact 能以稳定格式保存，并在 resume 时以结构化状态而非摘要方式复用 | 32.0.2 | cc:完了 |
| 32.1.3 | 在 Claude 侧增加“战略性 context reset”策略，根据 turn 数、接近 compaction、Phase 切换等条件生成 reset 候选和 handoff | 已定义 reset 条件、产物和恢复步骤，且至少可通过 dry-run / fixture 复现 | 32.1.2 | cc:完了 |
| 32.1.4 | 以吸收现有 `31.1.2` 的方式，把 Codex 的 `plugin-first workflow` 与 `resume-aware effort continuity` 接入 `sprint-contract` / `handoff artifact` / `session state` | 在 Codex 路径中，effort 与未完成 contract 也能在 resume / fork 后保留，从而为把 `31.1.2` 视作完成提供依据 | 32.1.1, 32.1.2 | cc:完了 |

### Phase 32.2: Runtime / Browser evaluator 与 calibration loop [P1]

Purpose: 补足静态代码评审无法覆盖的 UX、真实运行表现以及评审精度偏差

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 32.2.1 | 为 Reviewer 引入 profile 机制，新增 `static`、`runtime`、`browser` 三种类型。`runtime` 通过 Bash 执行 test / lint / typecheck / API probe，并运行 contract 中定义的验证 | 可以按任务类型选择 reviewer profile，runtime profile 也能执行 contract 里的验证命令 | 32.1.1 | cc:完了 |
| 32.2.2 | 面向 Web 应用新增 `browser` evaluator，并把现有 browser / Chrome 路径整合进 reviewer 流程。按 contract 验证布局破坏、主要 UI 流程和截图差异 | browser profile 可用，并至少能在 1 个 fixture 中留下 UI 流程验证 artifact | 32.2.1 | cc:完了 |
| 32.2.3 | 持续积累 review artifact，并建立记录 `false_positive`、`false_negative`、`missed_bug`、`overstrict_rule` 的 calibration loop 与 few-shot 更新流程 | 存在一套能从 Reviewer 判断日志中识别 drift 并更新标准的流程和存储位置 | 32.0.2, 32.2.1 | cc:完了 |
| 32.2.4 | 重设计 browser reviewer 的 route policy，把默认值切到 `Playwright`。正式支持 `playwright | agent-browser | chrome-devtools` 3 条 route，并统一判定顺序为 `contract 明确指定 > repo 已有 Playwright 基础 > AgentBrowser 可用 > Chrome fallback`。browser_mode: scripted | 能在 `sprint-contract`、browser artifact、docs、skill、fixture test 中表达这 3 条 route，且 route 决策基于 repo / contract 而非环境偶然性 | 32.2.2 | cc:完了 |
| 32.2.5 | 为 browser reviewer 增加 `browser_mode`（`scripted` / `exploratory`），规定 `scripted` 优先 Playwright，`exploratory` 优先 AgentBrowser；artifact 也区分为 trace / screenshot 类和 snapshot / ui-flow-log 类。browser_mode: exploratory | 可在 contract 中指定 `browser_mode`，并按 mode 切换默认 route、必须产物与评审步骤 | 32.2.4 | cc:完了 |

### Phase 32.3: Assumption Registry、Prompt Language 与 Telemetry [P2]

Purpose: 让新增的 harness 要素能被持续追踪到“为什么需要它”“什么时候可以删掉”“它到底有多重”

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 32.3.1 | 为每个 guardrail / skill / agent 增加带有 `assumption` 和 `retirement signal` 的 `Assumption Registry`，用于登记“它是在应对哪种模型局限” | 至少主要 rule / agent / skill 都记录了 assumption 和删除条件，可用于模型升级后的盘点 | 32.1.1 | cc:完了 |
| 32.3.2 | 重设计 Worker / Reviewer / Lead 的 prompt language，不仅写步骤，也明确写出质量姿态；同时增加文案差异的 A/B 比较流程 | initialPrompt / review prompt 中引入了质量语言，并至少能留下比较观察日志 | 32.0.1, 32.2.3 | cc:完了 |
| 32.3.3 | 汇总 per-agent 的 duration / token / cost / retry count / artifact count，增加一个可比较 Solo / Breezing / Codex 各模式 ROI 的 telemetry surface | 能看到 Worker / Reviewer / Lead 级别的统计，并按模式比较成本与成功率 | 32.0.2, 32.1.4 | cc:完了 |
## Phase 33: Claude 2.1.87-2.1.90 / Codex 0.118 upstream 更新整合

作成日: 2026-04-02
目的: 将 CC 2.1.89 的 PermissionDenied hook、defer decision 和 2.1.90 的 guardrail 修复整合进 Harness，实现 auto mode 拒绝追踪与 Breezing 安全阀；自动继承部分则明确写入 Feature Table 分类

### 设计方针

- Claude 侧把“通过 PermissionDenied handler 做拒绝追踪”列为立即实现项
- defer decision 先只补文档，等积累更多操作模式后再设计具体规则
- CC 2.1.90 的 PreToolUse exit 2 修复视为现有 guardrail 可靠性提升（属于 CC 自动继承）
- Codex 0.118 则保留 prompt-plus-stdin 作为比较轴

### Phase 33.0: 即时实现 [P0]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 33.0.1 | 创建 `PermissionDenied` hook handler，并把 auto mode 的拒绝结果记录为 telemetry，同时通知 Breezing Lead | `permission-denied-handler.sh` 存在且可执行，并在两个 hooks.json 中完成接线 | - | cc:完了 |
| 33.0.2 | 在 hooks-editing.md 中补充 `PermissionDenied`、`defer`、`updatedInput+AskUserQuestion`、hook output >50K、exit 2 修复相关说明 | hooks-editing.md 中的事件列表和设计指引已更新 | 33.0.1 | cc:完了 |
| 33.0.3 | 在 Feature Table（CLAUDE.md + docs/CLAUDE-feature-table.md）中加入 v2.1.84-2.1.90，并附带 A/C 分类 | Feature Table 中存在新条目，且 B 类（只写不做）为 0 | 33.0.1 | cc:完了 |
| 33.0.4 | 在 upstream integration test 中增加对 PermissionDenied 接线的验证 | 测试为 green | 33.0.1, 33.0.2 | cc:完了 |

### Phase 33.1: 后续扩展 [P1]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 33.1.1 | 为 `defer` permission decision 设计具体规则（例如写生产 DB、调用外部 API、执行 destructive git 操作等） | defer 条件和 resume 流程以设计文档形式保留下来 | 33.0.2 | cc:完了 |
| 33.1.2 | ~~Codex 0.118 prompt-plus-stdin~~ | companion script 已通过 `exec node` 透明传递 stdin，Harness 侧无需改动 | - | cc:完了（无需处理） |
| 33.1.3 | 分析 `PermissionDenied` 的积累数据，并增加一条“如何优化 auto mode permission 设置”的建议路径 | 存在用于汇总拒绝日志并生成改进建议的脚本或 skill | 33.0.1 | cc:完了 |

---

## Phase 31: Claude 2.1.80-2.1.86 / Codex 0.117 upstream 更新整合

作成日: 2026-03-28
目的: 不让 Claude Code 与 Codex 的最新更新停留在“只写进文档”，而是让 Claude 侧真正落到 Harness 现有的 hooks、设置、agent、规则生成中，同时梳理 Codex 侧下一步值得投入的价值方向

### 设计方针

- 先看官方 changelog / releases，用一手信息筛选候选项
- Claude 侧只实现那些“放到 Harness 里至少能放大 2 倍价值”的能力
- Codex 侧保留比较轴和后续任务，本轮主实现优先落在 Claude 侧
- 把这一整套流程保存成非分发的内部 skill，方便下次按同样方式重复执行

### Phase 31.0: 调研与即时实现 [P0]

Purpose: 从最新更新里挑出当下最有效的部分，并真正落到 Harness 的体验改进上

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 31.0.1 | 调研 Claude changelog（`2.1.80`〜`2.1.86`）与 Codex releases（`0.117.0`），并筛出对 Harness 有意义的候选项 | Claude / Codex 的候选项已被分为“实现对象”“比较轴”“未来支持” | - | cc:完了 |
| 31.0.2 | 将 Claude Code 的 `hooks conditional if field` 纳入 `PermissionRequest`，只让安全 Bash 命令触发 permission hook | 在 `.claude-plugin/hooks.json` 与 `hooks/hooks.json` 中，Bash `PermissionRequest` 已带上 `if`，且通过 `claude plugin validate` | 31.0.1 | cc:完了 |
| 31.0.3 | 统一 `PermissionRequest` 的编辑类 matcher 为 `Edit|Write|MultiEdit`，让 hooks 与 core 的自动批准面保持一致 | `MultiEdit` 在 hooks 侧也能完整进入 permission flow，不再漏接 | 31.0.2 | cc:完了 |
| 31.0.4 | 在 `.claude-plugin/settings.json` 中加入 `sandbox.failIfUnavailable` 与 `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1`，抑制 sandbox 失败后继续 unsandboxed 运行，以及认证信息向 subprocess 传播 | settings 中存在这两项，且能通过 validate / integration test 验证 | 31.0.1 | cc:完了 |
| 31.0.5 | 新增 `TaskCreated` / `CwdChanged` / `FileChanged` hooks 与 `runtime-reactive.sh`，以记录后台 task、Plans 更新和 worktree 切换 | hooks 接线与 handler 齐全，runtime reactive test 通过 | 31.0.1 | cc:完了 |
| 31.0.6 | 将 rules template 与 `scripts/localize-rules.sh` 的 `paths:` 迁移为 YAML list，降低多 glob 配置的脆弱性 | template / generated rule 的 paths 已变成 YAML list，且通过 validate | 31.0.1 | cc:完了 |
| 31.0.7 | 为 `skills-v3` / `agents-v3` / mirror 增加 skill `effort` frontmatter 与 agent `initialPrompt`，稳定重工作流的起始质量 | skill / agent frontmatter 已更新，且 integration test 与 validate 通过 | 31.0.1 | cc:完了 |
| 31.0.8 | 更新 Feature Table / CHANGELOG / upstream integration test，记录的不只是“跟上了”，而是“Harness 具体增强了什么” | docs / changelog / tests 中都能确认已反映 2.1.80〜2.1.86 | 31.0.2, 31.0.3, 31.0.4, 31.0.5, 31.0.6, 31.0.7 | cc:完了 |

### Phase 31.1: 保留后续扩展 [P1]

Purpose: 把这次不实现但价值很高的更新，保存成下次可直接接手的形态

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 31.1.1 | 把基于 Claude Code `PreToolUse updatedInput` 的 AskUserQuestion 自动补全与输入规范化实现方案保存在内部 skill 中 | 下次启动时可以直接追踪目标 surface 与实现思路 | 31.0.1 | cc:完了 |
| 31.1.2 | 将 Codex 的 `plugin-first workflow` 与 `resume-aware effort continuity` 作为比较轴保留在 Plans 中 | 后续用于弥合 Claude / Codex 差异的下一阶段候选项已经明确写出 | 31.0.1 | cc:完了 |
| 31.1.3 | 把这一整套调研 / 实施流程保存为非分发的内部 skill | `skills/claude-codex-upstream-update/SKILL.md` 存在，并说明了仅限本地使用的流程 | 31.0.1 | cc:完了 |

## Phase 30: Claude Code / Codex 双路径 hardening parity

作成日: 2026-03-25
目的: 把从 `claude-code-hardened` 获得的经验引入 Harness，使 Claude Code 侧通过 hook 做 runtime enforcement，而 Codex 侧通过 wrapper / quality gate / merge gate 做近似 enforcement，并同时落到两条路径上

### 设计方针

- 不直接搬运 shell hook，而是吸收到 Harness 现有 surface（`core/guardrails`、`hooks`、`scripts/codex*`、quality gate）中
- 真正需要共用的是“策略”，不是实现；Claude Code 与 Codex 的实现可以不同
- Claude Code 侧通过 PreToolUse / PostToolUse 实现 deny / warn / ask；Codex 侧则通过执行前注入、执行后检查、合并前验证来尽量达到同等事故防护
- 对于由于平台限制而无法完全对齐的差异，必须在 docs 中明确说明，并通过 `validate` / `doctor` 类输出让用户可见

### Phase 30.0: 定义共通 hardening policy [P0]

Purpose: 先定义“要保护什么”，避免 Claude Code / Codex 分别实现后语义跑偏

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 30.0.1 | 在 `docs/` 或 `skills-v3/harness-work` 的参考文档中加入 hardening policy matrix，定义目标规则（禁止 `--no-verify` / `--no-gpg-sign`、禁止对保护分支执行 `reset --hard`、警告修改 protected files、pre-push secrets 检查）的意图与严重级别 | 能通过表格明确看到目标规则、适用 surface，以及 deny / warn / ask 的判断标准 | - | cc:完了 |
| 30.0.2 | 定义 Claude Code / Codex 的适用方式映射，明确“共通策略、实现差异、已知不对称点” | 每条规则都明确归属到 CC hook / Codex wrapper / quality gate / docs-only 之一 | 30.0.1 | cc:完了 |

### Phase 30.1: 为 Claude Code 路径增加 runtime hardening [P0]

Purpose: 在 Claude Code 路径中尽量用 hook 直接拦截高风险操作，减少 Git 事故和关键文件误编辑

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 30.1.1 | 在 `core/src/guardrails/rules.ts` 中增加禁止 `--no-verify` / `--no-gpg-sign` 的规则，以及对受保护分支执行 `git reset --hard` 的 deny / direct push 的 warn 规则 | 危险 Git 命令会按预期被 deny / warn，并且不与现有 force-push 规则冲突 | 30.0.2 | cc:完了 |
| 30.1.2 | 增加可对 protected files profile（如 `package.json`、`Dockerfile`、`.github/workflows`、`schema.prisma`）执行 warn / deny 的配置层 | 存在默认或 opt-in 的 protected files 列表，且在 Write / Edit 时可触发警告或阻止 | 30.0.2 | cc:完了 |
| 30.1.3 | 更新 `core/src/guardrails/__tests__/rules.test.ts` 与集成测试，加入上述 hardening 的回归测试 | 存在覆盖 deny / warn 主要场景的测试，且现有 guardrail 测试全部通过 | 30.1.1, 30.1.2 | cc:完了 |

### Phase 30.2: 为 Codex 路径增加 parity hardening [P0]

Purpose: 在 Codex 尚不支持 Hooks 的限制下，通过 wrapper / prompt 注入 / quality gate / merge gate 的组合，尽量实现接近的安全性

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 30.2.1 | 扩展 `scripts/codex/codex-exec-wrapper.sh` 与相关规则注入流程，在 Codex 执行前把 hardening contract 注入到 base instructions 中 | Codex 执行前，hardening policy 一定会进入 prompt context，且跳过手段被明确限制 | 30.0.2 | cc:完了 |
| 30.2.2 | 在 `scripts/codex-worker-quality-gate.sh` 等 post-exec 验证中加入 protected files / no-verify 等价检查 / secrets 检测，在 merge 前拦截危险变更 | 能对 Codex 输出检测到 hardening policy 违规，且失败原因输出稳定 | 30.2.1 | cc:完了 |
| 30.2.3 | 在 docs 中记录 Codex 路径的已知限制（由于缺少 hook 导致的 runtime 非对称），让用户能直接看到它与 Claude Code 的差异 | docs 中明确写出“哪些部分已经对齐 / 哪些部分还无法对齐” | 30.2.2 | cc:完了 |

### Phase 30.3: 让 validate / doctor / docs 结果可见化 [P1]

Purpose: 让人可以直接通过输出判断 hardening 是否已启用、覆盖范围到哪里

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 30.3.1 | 在 `tests/validate-plugin.sh` 或新增脚本中加入 hardening surface 检查，让 Claude Code / Codex 两条路径的启用状态都能被确认 | 执行 validate 时可以判断主要 hardening policy 是启用还是未配置 | 30.1.3, 30.2.2 | cc:完了 |
| 30.3.2 | 在 README 或 docs 中增加“Claude Code 做直接 enforcement，Codex 做近似 enforcement”的说明与使用示例 | 用户能在 1 页内理解两条路径的差异与推荐用法 | 30.3.1 | cc:完了 |
| 30.3.3 | 在 CHANGELOG 的 `[Unreleased]` 中记录 cross-runtime hardening 新增内容 | 用户价值与限制已被简洁写入 CHANGELOG | 30.3.2 | cc:完了 |

---

## Phase 29: 将 CCAGI 报告中高价值的部分吸收进 Harness

作成日: 2026-03-24
目的: 拆解 CCAGI 调研中那些“实际很有效，但厂商依赖过强”的能力，并在不破坏 Harness 的公开、轻量、通用路线前提下重新实现

### 设计方针

- 真正要吸收的是“容易失败位置的类型化”，而不是强推 Issue-first 或固定 AWS / 认证基础设施
- 默认仍保持当前的轻量体验，团队增强能力一律做成 opt-in
- 不把一切都交给 LLM 判断，凡是能重跑验证的都尽量下沉到 scripts

### 推荐执行顺序（2026-04-01 更新）

- 先推进 `29.2.x`，优先把 release 前的现实检查标准化
- 再做 `29.1.x`，以 dry-run 为前提增加 Plans.md 与 GitHub Issue 的 opt-in bridge
- 然后补 `29.3.x`，把 optional brief 和 machine-readable manifest 整出来，作为比较、审计、自动 docs 的基础
- 最后通过 `29.4.x` 跑通 validate / consistency / CHANGELOG，让 Phase 29 不只是计划，而是变成“可重复执行”的状态
- `25.5.3` 的 GitHub Release 创建只在真正发版时执行，与日常实现残留任务分开处理

### Phase 29.0: AI 残留评审门 [P0]

Purpose: 把 AI 实现中常见的 mock、dummy、localhost、TODO 等残留纳入 Harness Review 的默认视角，减少“能跑但不能发布”的状态

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.0.1 | 在 `skills-v3/harness-review/SKILL.md` 中加入第 5 个视角 `AI Residuals`，并定义对 `mockData`、`dummy`、`localhost`、`TODO`、禁用测试、硬编码配置等残留的 verdict 规则 | SKILL.md 中存在 `AI Residuals` 视角与 severity 判定表，并清楚写出 minor / major 的边界 | - | cc:完了 |
| 29.0.2 | 新增 `scripts/review-ai-residuals.sh`，对 diff 或目标文件做静态扫描，并以稳定格式输出结果 | 脚本能接受目标文件输入，即使 0 个命中也能稳定输出且不报错 | 29.0.1 | cc:完了 |
| 29.0.3 | 增加从 `harness-review code` 调用上述脚本的流程，以及最小回归测试 / fixture | review 流程和测试 / fixture 已补齐，残留检测可进入 review 结果 | 29.0.2 | cc:完了 |

### Phase 29.1: Plans.md ⇄ GitHub Issue 桥接（opt-in） [P1]

Purpose: 在保持 Plans.md 作为 SSOT 的前提下，让团队场景下可以按需桥接到 Issue；不强推 CCAGI 的 Issue-first，只在需要时才启用

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.1.1 | 为 `harness-plan` 增加 opt-in 的 team mode 规格，并定义 `Plans.md -> tracking issue / sub-issue` 的转换规则 | SKILL.md 或 reference 中明确写出 opt-in 条件、tracking issue 形式，以及不采用时的默认行为 | - | cc:完了 |
| 29.1.2 | 新增 `scripts/plans-issue-bridge.sh`，从 Plans.md 生成 issue payload 的 dry-run 输出（JSON 或 Markdown） | 脚本能从 Plans.md 提取 task、DoD、Depends、Status，并返回稳定的 dry-run 输出 | 29.1.1 | cc:完了 |
| 29.1.3 | 在 `harness-plan` / docs 中增加“单人开发不需要、团队开发推荐”的使用边界与示例 | README 或 docs 中存在明确用例，且不让默认流程变重 | 29.1.2 | cc:完了 |

### Phase 29.2: 与厂商无关的 pre-release verification [P1]

Purpose: 仅抽取 CCAGI 中“发布前检查”的思想并做通用化，在不绑定 AWS 的前提下，为 Harness Release 增加“发布前必须看的现实检查”

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.2.1 | 在 `skills-v3/harness-release/SKILL.md` 中加入 vendor-neutral 的 pre-release 检查项（未提交 diff、env / healthcheck、debug / mock 残留、CHANGELOG、CI 状态） | release 流程里存在 pre-release verification 章节，并写明检查失败时的中断条件 | - | cc:完了 |
| 29.2.2 | 新增 `scripts/release-preflight.sh`，以稳定输出执行上述检查 | 脚本能列出主要检查项的 pass / fail，并在失败时以非 0 退出 | 29.2.1 | cc:完了 |
| 29.2.3 | 在 release skill / docs / tests 中补充 preflight 执行路径，使其在 dry-run 下也可验证 | 执行 `/harness-release --dry-run` 时能看到 preflight 提示，并存在相关测试或 fixture | 29.2.2 | cc:完了 |

### Phase 29.3: 轻量 brief 与 machine-readable manifest [P2]

Purpose: 不把 CCAGI 那种 document-first 的沉重流程照搬过来，而是在必要时提供设计支点；同时也让 Harness 的 skill / command 更方便做比较与审计

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.3.1 | 为 `harness-plan create` 增加 optional brief 生成规则，使 UI 任务可生成 `design brief`，API 任务可生成 `contract brief` | create 流程中存在 optional brief 条件，并提供 UI / API 的 brief 模板 | - | cc:完了 |
| 29.3.2 | 新增脚本或文档生成流程，从 skill frontmatter / routing rules / mirror 信息中生成 `machine-readable manifest` | 能生成包含 skill 名称、用途、禁止用途、相关 surface 的 manifest | - | cc:完了 |
| 29.3.3 | 在 README 或 docs 中解释上述两类产物的用途，并明确它们可用于比较、审计和自动 docs | docs 中清楚写出 brief / manifest 的用途和生成方法 | 29.3.1, 29.3.2 | cc:完了 |

### Phase 29.4: 集成验证与 CHANGELOG [P2]

Purpose: 让 Phase 29 的新增内容真正进入现有 plugin / skill / docs 的验证闭环，而不是停留在计划层面

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.4.1 | 跑通 `validate-plugin.sh`、`check-consistency.sh` 以及必要的 skill mirror / check，确认 Phase 29 引入后没有回归 | 主要验证全部通过，新增脚本也能在 CI 设想下重复执行 | 29.0〜29.3 | cc:完了 |
| 29.4.2 | 在 CHANGELOG 的 `[Unreleased]` 中用 Before / After 形式记录“从 CCAGI 调研中吸收的价值” | CHANGELOG 中能看到 Phase 29 的关键点和对应的用户价值 | 29.4.1 | cc:完了 |

---

## Maintenance: Claude Code v2.1.77〜v2.1.79 集成

作成日: 2026-03-20
目的: 将 CC v2.1.77〜v2.1.79 的新能力与修复整合进 Harness，并更新 Feature Table、hooks 与 guardrail 文档

### Phase M-CC79.0: 文档与 hook 基础整合 [P0]

Purpose: 通过更新 Feature Table 与新增 StopFailure hook，把基础设施补齐

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| CC79.0.1 | 在 CLAUDE.md Feature Table 中加入 v2.1.77〜v2.1.79 的全部新能力（21 项），并把版本标记更新为 2.1.79+ | Feature Table 中新增 21 行，版本标记变为 2.1.79+ | - | cc:完了 |
| CC79.0.2 | 在 docs/CLAUDE-feature-table.md 中新增详细章节（各能力的行为概览与 Harness 用法） | 存在详细章节，且与既有格式一致 | CC79.0.1 | cc:完了 |
| CC79.0.3 | 在两个 hooks.json 中加入 `StopFailure` 事件定义，并新增 `stop-failure.sh` handler | `StopFailure` 存在于 hooks.json 中，handler 可执行 | - | cc:完了 |
| CC79.0.4 | 更新 hooks-editing.md 中的事件类型列表、超时表与版本注记 | 列表中可见 `StopFailure`、`ConfigChange`，并带有 v2.1.77 / 78 注记 | CC79.0.3 | cc:完了 |
| CC79.0.5 | 在 `core/src/types.ts` 中增加 `stop_failure` 到 `SignalType` | 类型定义存在 | CC79.0.3 | cc:完了 |
| CC79.0.6 | 将 session-control 技能的 description 从 `/fork` 更新为 `/branch` | description 中已写入 `/branch` | - | cc:完了 |
| CC79.0.7 | 在 CHANGELOG.md 的 `[Unreleased]` 中记录本次集成变更 | 变更已按 Before / After 形式记录 | CC79.0.1〜CC79.0.6 | cc:完了 |

### Phase M-CC79.1: 迁移到 settings.json deny 模式 [P1]

Purpose: 从基于 hook 的 MCP 封锁迁移到 settings.json 的 deny 规则，并利用 v2.1.77 中更清晰的 allow / deny 优先级

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| CC79.1.1 | 在 `.claude/settings.json` 中加入带注释的 `deny: ["mcp__codex__*"]` 模板 | settings.json 中存在 deny 模板 | - | cc:完了 |
| CC79.1.2 | 在 `codex-cli-only.md` 中把 v2.1.78 的 settings.json deny 模式写成推荐方案 | 规则文件中存在 deny 模式说明 | CC79.1.1 | cc:完了 |

### Phase M-CC79.2: 为插件持久状态迁移做准备 [P1]

Purpose: 利用 `${CLAUDE_PLUGIN_DATA}` 变量，避免插件更新时丢失状态数据

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| CC79.2.1 | 分阶段将 hook handler 的状态保存路径迁移为支持 `${CLAUDE_PLUGIN_DATA}`（带回退） | 设置了 `CLAUDE_PLUGIN_DATA` 时写入新路径，未设置时回退到旧路径 | - | cc:完了 |
| CC79.2.2 | 在 harness-setup 技能中补充 `${CLAUDE_PLUGIN_DATA}` 和 `ANTHROPIC_CUSTOM_MODEL_OPTION` 的说明 | SKILL.md 中存在对这两个变量的说明 | - | cc:完了 |

### Phase M-CC79.3: 强化 CI 验证 + 声明 Agent effort [P2]

Purpose: 把 `claude plugin validate` 接入 CI，并用好 Agent frontmatter 中的 effort 字段

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| CC79.3.1 | 在 `tests/validate-plugin.sh` 中增加 `claude plugin validate`（要求 v2.1.77+） | CI 中会执行 frontmatter + hooks.json 的语法校验 | - | cc:完了 |
| CC79.3.2 | 评估并为 Worker / Reviewer agent 定义增加 `effort` 字段（Worker: medium，Reviewer: medium，安全评审时用 high） | agent frontmatter 中已写入 effort | - | cc:完了 |

---

## Phase 28: 跟进 CC 更新的质量升级 —— “禁止只写不做” + 补上真正的附加价值

作成日: 2026-03-20
起点: 在对 CC v2.1.77〜v2.1.79 集成做自评时，发现“21 个条目中，真正属于 Harness 附加价值的只有 3 个”
目的: 1. 做出一套 guardrail skill，从结构上防止以后跟进 CC 更新时再次出现“只写不做”；2. 把现有那些“只写了”的条目补成真正有价值的实现

### 背景

- 3 个 agent 并行评审（唱反调的人 / 产品价值架构师 / UX 分析师）得出的结论是一致的
- 21 个 Feature Table 条目中，有 14 个只是“写出了 CC 的好处”，并没有变成 Harness 的真实附加值
- 不同角色的体感提升为：Solo 开发者 4/10、Breezing 用户 7/10、VibeCoder 1/10
- Harness 真正的价值在于“跨会话、跨项目的治理能力”
- CC 越擅长单会话内自动化，Harness 就越应该专注在“元层（meta layer）”

### 设计原则

1. **把 CC 功能抄过来不算附加价值**：既然写进 Feature Table，就必须伴随“Harness 如何利用它”的真实实现
2. **用户体验要自动改变**：即使用户根本不看 Feature Table，也应该能感受到收益
3. **只实现 CC 做不到的部分**：单会话闭环的能力交给 CC，Harness 专注于多会话、多任务治理

### 优先级矩阵

| 优先级 | Phase | 内容 | 任务数 | 依赖 |
|--------|-------|------|---------|------|
| **Required** | 28.0 | “禁止只写不做”的 guardrail skill | 3 | 无 |
| **Required** | 28.1 | StopFailure → 自动恢复（Breezing 可靠性的根本改进） | 3 | 无 |
| **Required** | 28.2 | 动态 Effort 注入（接上已有评分逻辑） | 2 | 无 |
| **Recommended** | 28.3 | StopFailure 日志可视化 + allowRead sandbox 自动配置 | 3 | 28.1 |
| **Required** | 28.4 | 集成验证与 CHANGELOG | 2 | 28.0〜28.3 |

合计：**13 个任务**

---

### Phase 28.0: “禁止只写不做”的 guardrail skill [P0]

Purpose: 从结构上阻止以后跟进 CC 更新时再次出现“Feature Table 里只写了但没落地”的情况。这是一个非分发、仅内部使用的技能。

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 28.0.1 | 新增 `skills/cc-update-review/`（`user-invocable: false`）。它面向 CC 更新整合 PR，用于检查“每个 Feature Table 条目是否都对应了真实实现改动” | 该 skill 存在，且 frontmatter 中设置了 `user-invocable: false` | - | cc:完了 |
| 28.0.2 | 在 skill 中定义 3 类判定标准：(A) 有实现 = hooks / scripts / agents / skills 有改动；(B) 只写了 = 只有 Feature Table 改动；(C) CC 自动继承 = Harness 无需改动（例如性能改进、bug 修复）。对于 B 类必须输出“如何补足附加价值”的实施建议 | 判定标准已写入 SKILL.md，且在判定为 B 时会输出实施建议 | 28.0.1 | cc:完了 |
| 28.0.3 | 新增 `.claude/rules/cc-update-policy.md`，把“往 Feature Table 里增加内容时，必须伴随对应实现改动或明确标注为 C 类（CC 自动继承）”写成规则 | 规则文件存在，且已从 CLAUDE.md 链接过去 | 28.0.2 | cc:完了 |

### Phase 28.1: StopFailure → 自动恢复 [P0]

Purpose: 当 Breezing 中的 Worker 因限流而挂掉时，由 Lead 自动检测、退避并恢复。这是 CC 单体没有的“团队治理”附加价值。

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 28.1.1 | 在 `breezing/SKILL.md` 的 Lead Phase B 中加入 StopFailure 检测逻辑，定期扫描 `.claude/state/stop-failures.jsonl` 以识别 429 报错的 Worker | SKILL.md 中已写明 Lead 如何从 StopFailure 日志识别失败 Worker | - | cc:完了 |
| 28.1.2 | 在 `breezing/SKILL.md` 中定义按错误码区分的自动动作：429 → 指数退避（30s / 60s / 120s）后用 `SendMessage` 恢复 Worker；401 → Lead 通过 systemMessage 通知用户；500 → 在 Plans.md 中记录 blocker | SKILL.md 中存在按错误码分类的动作表 | 28.1.1 | cc:完了 |
| 28.1.3 | 在 `scripts/hook-handlers/stop-failure.sh` 中增加 `systemMessage` 输出。当检测到 429 时，通知 Lead：“Worker X 因限流停止，将在 30 秒后自动恢复” | stop-failure.sh 在 429 场景下会输出 systemMessage JSON | 28.1.1 | cc:完了 |

### Phase 28.2: 动态 Effort 注入 [P0]

Purpose: 把 harness-work 现有的评分逻辑（阈值 ≥ 3 时触发 ultrathink）与 Agent frontmatter 中的 `effort` 字段真正连接起来。

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 28.2.1 | 扩展 `harness-work/SKILL.md` 的评分章节。在分数 ≥ 3 时，不仅在 spawn prompt 中注入 `ultrathink`，还明确通过 Agent tool 的 `model` 参数传递 effort（注：agent frontmatter 中的 `effort: medium` 只是默认值，spawn 时的指定会覆盖它） | SKILL.md 中明确记录“评分 → effort 注入”的流程 | - | cc:完了 |
| 28.2.2 | 在 `agents-v3/worker.md` 的 Effort 控制章节中补充“来自 Lead 的动态 effort 覆盖”说明，并追加要求：完成后把“`effort: high` 是否足够”写入 agent memory | worker.md 中已写明接收动态 effort 以及事后记录的步骤 | 28.2.1 | cc:完了 |

### Phase 28.3: 日志可视化 + Sandbox 自动配置 [P1]

Purpose: 从“只是记录”升级到“可见、可用”。补上 CC 单体没有的跨项目可视化能力。

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 28.3.1 | 在 `harness-sync/SKILL.md` 中增加 `--show-failures` 子命令。汇总 `.claude/state/stop-failures.jsonl`，并按错误码、时间段展示摘要 | 执行 `/harness-sync --show-failures` 时能看到最近的错误摘要 | 28.1 | cc:完了 |
| 28.3.2 | 在 `.claude-plugin/settings.json` 中增加 `allowRead` sandbox 模板。让 Reviewer 能读 `.env.example`、`config/public-*`、`docs/`，但不能读 `.env` 和私钥 | settings.json 中存在 `sandbox.allowRead`，且设计上能提升 Reviewer 的安全评审精度 | - | cc:完了 |
| 28.3.3 | 在 `harness-setup/SKILL.md` 的 `init` 子命令中增加 sandbox 自动配置步骤，按项目类型自动生成 `allowRead` / `denyRead` | `harness-setup init` 的文档中已写明如何自动生成 sandbox 配置 | 28.3.2 | cc:完了 |

### Phase 28.4: 集成验证与 CHANGELOG [P2]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 28.4.1 | 运行 `validate-plugin.sh` + `check-consistency.sh` 做整体验证 | 全部验证路径通过 | 28.0〜28.3 | cc:完了 |
| 28.4.2 | 在 CHANGELOG.md 的 `[Unreleased]` 中记录 Phase 28 的变更 | 变更已按 Before / After 形式记录 | 28.4.1 | cc:完了 |

### Phase 28.5: 强化运行时确定性 [P0]

Purpose: 只把那些应该从 SKILL.md 指令（依赖 LLM 判断）升级为“通过 hooks / scripts 做确定性执行”的部分真正实现出来

**脚本化标准**：
- 会由 hooks 自动触发，并且无需 LLM 判断就能稳定输出的 → 脚本化
- 仍然需要 Lead 做上下文判断的（例如退避等待时间、effort 是否合理）→ 保留在 SKILL.md 中

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 28.5.1 | 新增 `scripts/show-failures.sh`。读取 `stop-failures.jsonl`，并把按错误码统计、最近 5 条、推荐动作输出到 stdout 的独立脚本 | 执行 `bash scripts/show-failures.sh` 时会显示汇总摘要，即使 JSONL 为空也不会报错 | - | cc:完了 |
| 28.5.2 | 更新 `harness-sync/SKILL.md` 中的 `--show-failures` 章节，不再让 LLM 手工汇总，而是改为执行 `scripts/show-failures.sh` | SKILL.md 中明确指示 `Bash("scripts/show-failures.sh")` | 28.5.1 | cc:完了 |
| 28.5.3 | 通过 `validate-plugin.sh` + `check-consistency.sh` 做回归确认 | 全部验证路径通过 | 28.5.1〜28.5.2 | cc:完了 |

**不做脚本化的部分（含理由）**：
- Lead 的退避 + 恢复：等待时长取决于 Worker 当时状态，由 Lead 判断比写死脚本更合理
- Effort 动态注入：评分依赖 spawn prompt 中的上下文（任务内容、影响范围），hooks 拿不到足够输入
- Sandbox 自动配置：`settings.json` 已经有模板，init 阶段的自动生成更适合保留在 `harness-setup` skill 中

---

## Fix: 面向插件用户的质量改进（Issue #64, #65）

作成日: 2026-03-19
目的: 修复用户在安装插件后会遇到的致命错误与 UX 问题（Issue #64: MODULE_NOT_FOUND，Issue #65: HTTP hook 报错）

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| F1 | 取消 `.gitignore` 对 `/core/dist/` 的排除，并把构建好的 JS 一并纳入仓库 | `core/dist/index.js` 已被 git 跟踪，执行 `claude plugin install` 后 hooks 能正常工作 | - | cc:完了 |
| F2 | 从两份 `hooks.json` 中删除指向 `localhost:9090` 的 HTTP hook 条目，并将其作为模板移入 `docs/examples/` | 默认状态下不再出现 HTTP hook 报错，同时文档中可引用该模板 | - | cc:完了 |
| F3 | 删除损坏的符号链接 `skills-v3/extensions/codex-review` | 执行 `find -type l -xtype l` 时 broken symlink 为 0 | - | cc:完了 |
| F4 | 将 `marketplace.json` 的许可证与 `plugin.json` 统一为 MIT | 两个文件中的 `license` 字段保持一致 | - | cc:完了 |
| F5 | 在 CHANGELOG.md 的 `[Unreleased]` 中记录这批插件质量改进 | CHANGELOG 里已经用 Before / After 形式记录全部变更 | F1-F4 | cc:完了 |

---

## Maintenance: v3.10.3 发布收尾

作成日: 2026-03-14
目的: 将尚未正式发布的 M10〜M18 作为一个 patch release 一次性定版，并完成 version / tag / GitHub Release / main push 全流程

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M19 | 以 `3.10.3` 的版本号更新 release metadata，并完成验证、tag、push 与 GitHub Release | `VERSION` / `plugin.json` / `CHANGELOG` / tag / GitHub Release / `origin/main` 全部与 `3.10.3` 保持一致，且主要验证通过 | M10-M18 | cc:完了 |

---

## Maintenance: Claude Code 2.1.76 集成

作成日: 2026-03-14
目的: 把 CC 2.1.76 的新能力（MCP Elicitation、PostCompact hook、`-n` / `--name`、`worktree.sparsePaths` 等）整合进 Harness，并更新 Feature Table、hooks 与 skills

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M13 | 在两份 hooks.json 中增加 Elicitation / ElicitationResult / PostCompact hook 条目，并新建对应 handler 脚本 | 3 类新 hook 已加入 hooks.json，handler 可通过 `${CLAUDE_PLUGIN_ROOT}` 正常执行 | - | cc:完了 |
| M14 | 在 CLAUDE.md Feature Table 中加入 CC 2.1.76 的全部新能力行（约 10 行），并把版本标记更新到 2.1.76+ | Feature Table 中存在新能力行，且版本标记变为 2.1.76+ | - | cc:完了 |
| M15 | 在 docs/CLAUDE-feature-table.md 中增加 CC 2.1.76 的详细章节 | 每个新能力都记录了行为概览、Harness 用法和限制事项 | M14 | cc:完了 |
| M16 | 在 breezing/SKILL.md 与 harness-work/SKILL.md 中补充 `-n` / `--name`、`worktree.sparsePaths`、部分结果保留、`/effort` 命令引用 | 这 4 项能力已反映到 skills 中 | - | cc:完了 |
| M17 | 在 hooks-editing.md 中补充 Elicitation / ElicitationResult / PostCompact 事件，并把 `--plugin-dir` 的破坏性变更同步到文档 | hooks-editing.md 中已有 3 个事件，docs 中也写明了破坏性变更 | - | cc:完了 |
| M18 | 在 CHANGELOG.md 的 `[Unreleased]` 中记录 CC 2.1.76 集成带来的变化 | CHANGELOG 已完整记录所有变更点 | M13-M17 | cc:完了 |

---

## Maintenance: Codex 命令面 + 过期技能清理

作成日: 2026-03-13
目的: 让 Harness 的 Codex 侧命令面与 Codex 的 native multi-agent / subagent 流程对齐，并解决旧 skill / command 残留在 `~/.codex/skills` 中的问题

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M12 | 更新 Codex 分发 docs / AGENTS / setup scripts / tests，使 `harness-*` 命令面与 legacy skill cleanup 对齐当前 Codex | `test-codex-package.sh` 与相关验证通过，且能在 Codex 文档中清楚说明推荐命令面与 stale skill cleanup | M11 | cc:完了 |

---

## Maintenance: PR61 定向合并救援

作成日: 2026-03-13
目的: 不连带引入 PR #61 的 release metadata，只补回当前 `main` 缺失的实质变更，并恢复到 merge-ready 状态

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M11 | 按当前 release-only policy 吸收 PR61 中真正有价值的 docs 差异，剔除不必要的 version bump / release entry 后再跑回归 | `check-version-bump.sh` / `check-consistency.sh` / `validate-plugin.sh` / `validate-plugin-v3.sh` / `test-codex-package.sh` 全部通过，并能说明 PR61 的救援策略 | M10 | cc:完了 |

---

## Maintenance: 仅在 release 时更新版本的工作流

作成日: 2026-03-13
目的: 防止 feature PR 提前改动 version / version badge / versioned CHANGELOG 而引发冲突与红 CI，改成只在 release 时更新 metadata 的工作方式

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M10 | 把 pre-commit / CI / 文档 / release skill 全部统一到“普通 PR 不改 VERSION，只在 release 时 bump”的策略上，防止 PR61 那样的 drift 再次发生 | `validate-plugin.sh` / `check-consistency.sh` / `test-codex-package.sh` 以及必要的回归测试都通过，并能清楚说明运行流程与合并策略 | - | cc:完了 |

---

## Maintenance: v3.10.2 release closeout

作成日: 2026-03-12
目的: 将 TaskCompleted finalize hardening 与 Claude Code 2.1.74 docs 更新一路同步到 README / CHANGELOG / version metadata，并完成正式 release

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M9 | 将 `VERSION` / `plugin.json` / README 英日文 / CHANGELOG / 兼容性文档同步到 3.10.2 与最新验证结果，并完成 commit、push、tag、GitHub Release | `check-consistency.sh` 与相关测试通过，且确认存在 `v3.10.2` 的 tag / GitHub Release / main push | M8 | cc:完了 |

---

## Maintenance: TaskCompleted finalize hardening

作成日: 2026-03-12
目的: 在全部任务完成时安全地提前执行 harness-mem finalize，减少在 Stop 前崩溃时漏记结果的情况

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M8 | 在 `task-completed.sh` 中增加具备幂等性的 finalize 调用，并通过专用回归测试验证“只在最后一个任务时 finalize”“不会重复 finalize”“session_id 无法解析时会 skip” | `tests/test-task-completed-finalize.sh` 与相关现有测试通过，并能解释基于 TaskCompleted 的 finalize 行为与安全边界 | - | cc:完了 |

---

## Maintenance: Auto Mode 评审后续收尾

作成日: 2026-03-12
目的: 修正 Auto Mode 默认化相关表述与真实实现之间的偏差，并整理 agent skill preload 名称与 breezing mirror 检查，使其通过评审

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M6 | 把 Auto Mode 的文案改回 rollout / opt-in 语义，统一 agents-v3 中 skills 的名称到真实存在的 `harness-*`，并让 CI 能检测 breezing mirror drift | `./scripts/sync-v3-skill-mirrors.sh --check` / `./scripts/ci/check-consistency.sh` / `./tests/validate-plugin.sh` / `./tests/test-codex-package.sh` 全部通过，follow-up review 中不再有重大问题 | - | cc:完了 |

---

## Maintenance: PR59/60 Auto Mode default 合并准备

作成日: 2026-03-12
目的: 为 PR #59 / #60 按照 Auto Mode 默认策略合并做准备，同步 skill 正本、docs、README 版本表述与 mirror，并清掉 validate 剩余 blocker

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M5 | 把 Breezing 中 Auto Mode 默认化的实现统一到 teammate 执行层，并同步 README / feature docs / CHANGELOG / skill mirror，使仓库恢复到 merge-ready | `./scripts/sync-v3-skill-mirrors.sh --check` / `./scripts/ci/check-consistency.sh` / `./tests/validate-plugin.sh` 全部通过，README 英日文、CHANGELOG、skills-v3 / mirror 内容一致 | - | cc:完了 [6983808] |

---

## Maintenance: PR58 合并前稳定化

作成日: 2026-03-11
目的: 修复 PR #58 在 docs / CI / mirror 上的不一致，使其重新回到可判断是否可合并的状态

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M3 | 修复 Auto Mode 文档误写、README / CHANGELOG 版本错位、`validate-plugin` baseline 失效以及 opencode mirror 漂移 | `validate-plugin.sh` / `check-consistency.sh` / `node scripts/build-opencode.js` / `core` 测试全部通过，PR #58 的残余 blocker 已整理清楚 | - | cc:完了 [cb625b12] |

---

## Maintenance: 重做 v3.9.0 正式发布

作成日: 2026-03-11
目的: 在不新增版本号的前提下，把 v3.9.0 重新整理为正式 release，并让 README / CHANGELOG / tag / GitHub Release 全部对齐

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M4 | 整理 CHANGELOG 中未正式发布的版本表述，并创建 v3.9.0 的 tag 与 GitHub Release，恢复 release 对齐状态 | README 英日文、VERSION、plugin.json、CHANGELOG、tag、GitHub Release 全部与 v3.9.0 一致 | - | cc:完了 [7618428c] |

---

## Maintenance: 移除 Claude-mem MCP

作成日: 2026-03-08
目的: 从仓库中移除把 Claude-mem 作为 MCP 连接的路径，以及对应的文档前提与验证路径

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| M1 | 删除 Claude-mem MCP wrapper、setup / 验证脚本以及面向 Cursor 的引用，并同步修正文案 | 用 `rg` 搜索时，相关引用已从实际运行文件中消失 | - | cc:完了 |
| M2 | 在保留 `harness-mem` 的同时，从 live 的 setup / hook / skill 中清掉旧 memory 名称的面向用户文案 | 用 `rg` 搜索时，相关引用已从 live 配置和主要技能中消失（内部兼容路径除外） | M1 | cc:完了 |

---

## Phase 25: 强化 Solo 模式的 PM 框架

作成日: 2026-03-08
起点: 与 pm-skills（phuryn/pm-skills）的对比分析 —— 识别出 Solo 模式下缺少 PM 思维框架
目的: 在 Solo 模式（仅使用 Claude Code）中，通过把“结构化自问机制”嵌入现有技能，补足 PM 缺位

### 背景

- Harness 原本是按照 2-Agent（Cursor PM + Claude Code Worker）设计的，因此在 Solo 模式里 PM 侧的思维框架会显得偏薄
- pm-skills 通过 65 个技能 / 36 条链式工作流覆盖了 PM 的结构化思考（Discovery、Strategy、Execution）
- Harness 的优势（强制 Evals、Plans.md 标记、guardrails）与 pm-skills 的优势（框架化、分阶段 checkpoint）是互补关系
- 不新增 skill / command，而是全部以内置扩展的形式落在现有技能上

### 完成条件

1. `harness-plan create` 的优先级判定改为 Impact × Risk 双轴矩阵
2. Plans.md 表格新增 DoD 列，并在 create 时自动生成
3. `harness-review` 的 Plan Review 新增 Value 维度
4. `harness-plan sync` 集成 retrospective 功能
5. `breezing` 的 Phase 0 定义了结构化的 3 问检查
6. `harness-work` Solo 流程中增加任务背景确认步骤
7. Plans.md 表格新增 Depends 列，使 breezing 能利用依赖图

### 优先级矩阵

| 优先级 | Phase | 内容 | 任务数 | 依赖 |
|--------|-------|------|---------|------|
| **Required** | 25.0 | 扩展 Plans.md 格式（DoD + Depends 列） | 3 | 无 |
| **Required** | 25.1 | 增强 harness-plan create（双轴矩阵 + DoD 自动生成） | 3 | 25.0 |
| **Required** | 25.2 | 扩展 harness-review 的 Plan Review（加入 Value 维度） | 2 | 无 |
| **Recommended** | 25.3 | 为 harness-plan sync 增加 retrospective 功能 | 2 | 无 |
| **Recommended** | 25.4 | 结构化 breezing 的 Phase 0 + 为 harness-work Solo 增加背景确认 | 3 | 25.0 |
| **Required** | 25.5 | 集成验证、版本与发布 | 3 | 25.0〜25.4 |

合计：**16 个任务**

---

### Phase 25.0: 扩展 Plans.md 格式 [P0]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 25.0.1 | 将 `harness-plan/references/create.md` 中生成 Plans.md 的模板（Step 6）扩展为 `| Task | 内容 | DoD | Depends | Status |` 这 5 列 | 模板已升级为 5 列格式 | - | cc:完了 |
| 25.0.2 | 让 `harness-plan/references/sync.md` 的差异检测逻辑兼容 5 列格式，同时保留对旧 3 列 Plans.md 的向后兼容 | 即使是旧的 3 列 Plans.md 也能正常运行，不报错 | 25.0.1 | cc:完了 |
| 25.0.3 | 将 `harness-plan/SKILL.md` 中关于 Plans.md 格式规范的章节更新为 5 列，并补充 DoD / Depends 的写法指南 | SKILL.md 中的格式规范已与新模板保持一致 | 25.0.1 | cc:完了 |

### Phase 25.1: 强化 harness-plan create [P1]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 25.1.1 | 将 `harness-plan/references/create.md` 的 Step 5 扩展为双轴矩阵（Impact × Risk）。对高 Impact × 高 Risk 任务自动附加 `[needs-spike]` 标记，并自动生成 spike 任务 | Step 5 已改为双轴评估，高风险任务会自动带上 spike | 25.0.1 | cc:完了 |
| 25.1.2 | 在 `harness-plan/references/create.md` 的 Step 6 中增加从任务内容自动推断并生成 DoD 列的逻辑 | 生成出的 Plans.md 中所有任务都带有 DoD | 25.0.1 | cc:完了 |
| 25.1.3 | 在 `harness-plan/references/create.md` 的 Step 6 中增加从阶段内依赖关系自动推断并生成 Depends 列的逻辑 | 没有依赖的任务填 `-`，有依赖的任务填对应任务编号 | 25.0.1 | cc:完了 |

### Phase 25.2: 扩展 harness-review 的 Plan Review [P2] [P]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 25.2.1 | 在 `harness-review/SKILL.md` 的 Plan Review 流程中新增 Value 维度（第 5 轴：是否与用户问题绑定、是否考虑替代方案、是否识别 Elephant） | Plan Review 按 5 个维度（Clarity / Feasibility / Dependencies / Acceptance / Value）评估 | - | cc:完了 |
| 25.2.2 | 在 `harness-review/SKILL.md` 的 Plan Review 中增加对 DoD 列与 Depends 列的质量检查（检测空值、警告不可验证的 DoD） | 遇到未填写 DoD 的任务会给出警告 | - | cc:完了 |

### Phase 25.3: 为 harness-plan sync 增加 retrospective 功能 [P3] [P]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 25.3.1 | 在 `harness-plan/references/sync.md` 中增加对 `--retro` 标志的支持，输出已完成任务的回顾信息（估算精度、阻塞原因模式、范围变化） | 执行 `sync --retro` 时会显示回顾摘要 | - | cc:完了 |
| 25.3.2 | 在 `harness-plan/SKILL.md` 的 argument-hint 与 sync 子命令说明中补充 `--retro` | SKILL.md 中已存在 `--retro` 的说明 | 25.3.1 | cc:完了 |

### Phase 25.4: 结构化 breezing Phase 0 + harness-work Solo 背景确认 [P4]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 25.4.1 | 在 `breezing/SKILL.md` 的 Phase 0: Planning Discussion 中定义结构化 3 问检查（范围确认、依赖关系确认、风险标记） | Phase 0 中存在 3 个具体检查项 | 25.0.1 | cc:完了 |
| 25.4.2 | 在 `harness-work/SKILL.md` 的 Solo 流程中，于 Step 1 和 Step 2 之间增加 Step 1.5（30 秒任务背景确认），推断展示目标与影响范围，并仅在没把握时提出 1 个问题 | Solo 流程中存在背景确认步骤 | - | cc:完了 |
| 25.4.3 | 在 `breezing/SKILL.md` 的 Phase 0 中加入读取 Depends 列并基于依赖图自动决定任务分配顺序的逻辑 | 没有 Depends 的任务会优先分配给 Worker | 25.0.1 | cc:完了 |

### Phase 25.5: 集成验证、版本与发布 [P5]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 25.5.1 | 执行 `./tests/validate-plugin.sh` + `./scripts/ci/check-consistency.sh` 的整体验证 | 所有验证路径通过 | 25.0〜25.4 | cc:完了 |
| 25.5.2 | VERSION bump + 同步 plugin.json + 更新 CHANGELOG | 版本信息已同步一致 | 25.5.1 | cc:完了 |
| 25.5.3 | 创建 GitHub Release | 发布已公开 | 25.5.2 | cc:完了 |

---

## Phase 26: 应用 Masao 理论 —— 转向以状态为中心的架构

作成日: 2026-03-08
起点: 对 Masao 氏“宏观 Harness / 微观 Harness / Project OS”三要素理论的分析
目的: 从以对话为中心的运作方式转向以状态为中心的运作方式，提升自主执行的可靠性与会话连续性

### 背景

- 对 Masao 理论的 3 个要素（宏观 / 微观 / Project OS）与 Harness 进行了对照分析
- 微观 Harness（breezing、guardrails、Agent Teams）已经较成熟，不需要再大改
- 宏观 Harness（计划、监控、重规划）与 Project OS（状态基础设施）仍存在明显缺口
- 经 3 个 agent（Red Team / Architect / PM-UX）多角度评审后，确认了以下结论：
  - KPI / Story 层从 P0 降级，因为在 Solo 开发中“自动化”比“额外管理”更重要
  - Plans.md 的格式变更必须先统一设计，以避免冲突修改
  - 新增 Progress Feed（Breezing 运行中的进度可视化）

### 设计原则（由 3 agent 讨论归纳）

1. **增加“自动化”而不是增加“管理”**：管理层太厚会导致用户反过来去管理管理层
2. **从半自动逐步过渡到全自动**：在精度没稳定前，先采用“建议 → 批准”流程
3. **先统一设计，再改 Plans.md**：避免在同一批文件上发生冲突修改
4. **可选字段优先**：没人用的必填项只会带来负担
5. **优先复用现有基础设施**：优先扩展现有 hooks / skills，而不是平地起新系统

### 优先级矩阵

| 优先级 | Phase | 内容 | 任务数 | 依赖 |
|--------|-------|------|---------|------|
| **Required** | 26.0 | 失败→自动补票流程（半自动 MVP） | 3 | 无 |
| **Required** | 26.1 | `harness-sync --snapshot` | 3 | 无 |
| **Recommended** | 26.2 | 轻量 Artifact 绑定 + Progress Feed | 4 | 无 |
| **Optional** | 26.3 | Plans.md v3 格式统一设计 | 3 | 26.2 |
| **Required** | 26.4 | 集成验证、版本与发布 | 3 | 26.0〜26.3 |

合计：**16 个任务**

---

### Phase 26.0: 失败→自动补票流程（半自动 MVP） [P0] [P]

Purpose: 让自我修复循环在失败时，不再只是停下，而是能主动提出下一步建议

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 26.0.1 | 在 `harness-work/SKILL.md` 的自我修复循环收尾逻辑里加入失败原因分析步骤。在第 3 次 STOP 时输出失败日志摘要、建议动作和修复任务建议 | 第 3 次 STOP 时能够输出原因分析与修复任务建议 | - | cc:完了 |
| 26.0.2 | 增加修复任务建议的用户批准流程。批准时自动以 `cc:TODO` 写回 Plans.md，拒绝时跳过 | 批准后会写入 Plans.md；拒绝时不会产生改动 | 26.0.1 | cc:完了 |
| 26.0.3 | 在 `decisions.md` 中以 D30 记录全自动升级条件（当建议采纳率达到 80%+ 时考虑全自动化） | D30 已被记录 | 26.0.1 | cc:完了 |

### Phase 26.1: `harness-sync --snapshot` [P0] [P]

Purpose: 从根本上解决“恢复会话时根本想不起来做到哪了”的问题

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 26.1.1 | 在 `harness-sync/SKILL.md` 中增加 `--snapshot` 子命令，把 Plans.md 中的 WIP / TODO 计数、最近 3 个 commit、未解决 blocker 汇总成一个输出 | 执行 `/harness-sync --snapshot` 时能拿到状态摘要 | - | cc:完了 |
| 26.1.2 | 在 `harness-sync/references/sync.md` 中加入 snapshot 生成逻辑，读取 Plans.md + 最近的 `decisions.md` 条目 + git log | snapshot 除 Plans.md 外还能包含其他状态信息 | 26.1.1 | cc:完了 |
| 26.1.3 | 在 `harness-sync/SKILL.md` 的 argument-hint 与 sync 子命令说明中加入 `--snapshot` | SKILL.md 中已说明 `--snapshot` | 26.1.1 | cc:完了 |

### Phase 26.2: 轻量 Artifact 绑定 + Progress Feed [P1] [P]

Purpose: 提升任务完成后的可追踪性，并改善 breezing 运行中的用户体验

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 26.2.1 | 在 `harness-work/SKILL.md` 的任务完成流程中，当更新 `cc:完了` 标记时，把最近一次 commit hash 自动附加到 Status（如 `cc:完了 [a1b2c3d]`） | 任务完成时会自动附加 commit hash | - | cc:完了 |
| 26.2.2 | 让 `harness-plan/references/sync.md` 的差异检测逻辑支持 `cc:完了 [hash]` 格式（向后兼容：没有 hash 也不报错） | 旧格式 Plans.md 也能正常工作 | 26.2.1 | cc:完了 |
| 26.2.3 | 在 `breezing/SKILL.md` 的 Lead 流程里增加 Worker 任务完成时的单行进度摘要输出（如“Task 3/7 完成：实现用户认证 API”） | breezing 执行中，每完成一个任务都会显示进度 | - | cc:完了 |
| 26.2.4 | 在 `scripts/hook-handlers/task-completed.sh` 中增加进度摘要输出（复用现有 TaskCompleted hook 基础） | TaskCompleted hook 能输出进度信息 | 26.2.3 | cc:完了 |

### Phase 26.3: Plans.md v3 格式统一设计 [P2]

Purpose: 统一设计未来要增加的 KPI / Story / Artifact 列，提前避免冲突修改

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 26.3.1 | 设计 Plans.md v3 格式规范：包括可选 Purpose 行（Phase 标题下方）、Artifact 表述标准化以及受影响文件清单文档化 | 已产出规范文档，并包含影响文件清单 | - | cc:完了 |
| 26.3.2 | 在 `harness-plan/references/create.md` 的 Plans.md 模板中加入可选 Purpose 行，默认不主动要求输入 | 可以生成 Purpose 行（可省略），并保持与现有 Plans.md 向后兼容 | 26.3.1 | cc:完了 |
| 26.3.3 | 在 `decisions.md` 中将 Plans.md v3 格式设计决策记录为 D31 | D31 已被记录 | 26.3.1 | cc:完了 |

### Phase 26.4: 集成验证、版本与发布 [P3]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 26.4.1 | 执行 `./tests/validate-plugin.sh` + `./scripts/ci/check-consistency.sh` 的整体验证 | 所有验证路径通过 | 26.0〜26.3 | cc:完了 |
| 26.4.2 | VERSION bump + 同步 plugin.json + 更新 CHANGELOG | 版本信息已同步一致 | 26.4.1 | cc:完了 |
| 26.4.3 | 创建 GitHub Release | 发布已公开 | 26.4.2 | cc:完了 [56cdd77] |

---

## Phase 27: 基于 Masao 理论的实现对齐加固

作成日: 2026-03-10
起点: 对 `56cdd777 feat: state-centric architecture with masao theory` 的评审
目的: 把 Phase 26 中已经“先有说明、后有实现”的状态中心能力真正闭环，包括实现、恢复路径与追踪性

### 背景

- 整体方向和 Masao 理论是一致的，但“文档里能做到的”和“运行时真的发生的”之间仍有偏差
- 尤其是“失败 → 自动补票”这件事，在 TaskCompleted hook 侧还没有真正走到追加修复任务，只停在了原因分析 + 升级提示
- `--snapshot` 虽然设计了保存逻辑，但还没有接上“会话恢复时自动读取 / 自动比较”
- 在 Project OS 的最小要求（目的 / 验收条件 / 上游引用 / 产物链接）里，上游引用仍然偏薄

### 优先级矩阵

| 优先级 | Phase | 内容 | 任务数 | 依赖 |
|--------|-------|------|---------|------|
| **Required** | 27.0 | 失败→自动补票的运行时落地 | 3 | 无 |
| **Required** | 27.1 | 接通 snapshot 的恢复路径 | 2 | 无 |
| **Recommended** | 27.2 | 补强 Project OS 的最小可追踪性 | 3 | 27.1 |

合计：**8 个任务**

---

### Phase 27.0: 失败→自动补票的运行时实现 [P0]

Purpose: 把 Phase 26 中“把下一步建议保存为 ticket”的想法，从文档说明变成真实运行时行为

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 27.0.1 | 在 `scripts/hook-handlers/task-completed.sh` 中增加 `.fix` 任务建议的结构化输出，并以 machine-readable 形式返回失败分类、原任务编号、DoD、Depends | 第 3 次失败时可以拿到 JSON 或稳定格式的修复任务建议 | - | cc:完了 |
| 27.0.2 | 实现把修复任务建议安全追加到 `Plans.md` 的批准流程（只有批准时追加，并避免重复追加） | 批准后 `.fix` 任务只会被追加 1 次；拒绝时 Plans.md 不发生变化 | 27.0.1 | cc:完了 |
| 27.0.3 | 对齐 `skills/harness-work/SKILL.md`、`CHANGELOG.md`、`.claude/memory/decisions.md` 中关于自动补票的说明，并增加回归验证 | “只提出建议”“批准后追加”“全自动”三者边界在所有文件中保持一致，并附带可复现步骤 | 27.0.2 | cc:完了 |

### Phase 27.1: 接通 snapshot 的恢复路径 [P0]

Purpose: 让保存下来的状态在下一次会话中真正可用，从而把状态中心架构闭合起来

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 27.1.1 | 在 `session-init` / `session-resume.sh` 链路中加入对最新 snapshot 的读取，并在恢复时显示与上次相比的差异摘要 | 当存在 snapshot 时，恢复会话会显示差异摘要；若不存在则静默跳过 | - | cc:完了 |
| 27.1.2 | 将 `harness-sync --snapshot` 的首次保存、第二次比较与恢复时读取的验证步骤固定为 `tests/` 测试或文档化重现脚本 | 可以按步骤稳定重现“保存 snapshot → 比较 → 恢复确认”流程 | 27.1.1 | cc:完了 |
| 27.1.3 | 分离 `session-init` 与 usage 记录 hook 的 stdout 噪音，并增加回归验证，确保 hook 输出只保留 JSON 主体 | 即使 `session-init` / usage tracking 输出 telemetry，hook stdout 也不会被破坏，并有直接执行验证 | 27.1.2 | cc:完了 |
| 27.1.4 | 将 Claude 的 SessionStart / UserPromptSubmit / PostToolUse / Stop 接入 harness-mem runtime，并让 `session-init` / `session-resume` 在开头显示 continuity briefing | hooks.json 会调用 memory hook，Claude 的 SessionStart additionalContext 中会出现 `Continuity Briefing`，且 pending artifact 不会重复注入 | 27.1.3 | cc:完了 |
| 27.1.5 | 增加 Claude memory lifecycle 回归验证，确保从开始 → 发话 → 停止整个过程都使用同一条 continuity chain | lifecycle 集成测试中，`record-event` / `resume-pack` / `finalize-session` 共用同一个 `correlation_id`，且 SessionStart 会显示 briefing | 27.1.4 | cc:完了 |

### Phase 27.2: 补强 Project OS 的最小可追踪性 [P1]

Purpose: 在不过度增加管理负担的前提下，补上一个最小格式，使人能向上追溯“这个 ticket 为什么会存在”
