# Claude Code 2.1.74+ 新功能适配指南（完整版）

> **概览**：这里列出 Harness 已利用的全部 Claude Code 2.1.74+ 功能。
> 这是 `CLAUDE.md` 中 Feature Table 的完整版（附详细说明）。

## 功能列表

| 功能 | 使用技能 | 用途 |
|------|---------|------|
| **Task tool 指标** | parallel-workflows | 汇总子代理消耗的 token / 工具调用 / 执行时长 |
| **`/debug` 命令** | troubleshoot | 诊断复杂会话问题 |
| **PDF 页范围选择** | notebookLM, harness-review | 更高效地处理大型文档 |
| **Git log 标志** | harness-review, CI, harness-release | 做结构化提交分析 |
| **OAuth 认证** | codex-review | 配置不支持 DCR 的 MCP server |
| **68% 内存优化** | session-memory, session | 更积极地使用 `--resume` |
| **子代理 MCP** | task-worker | 并行执行时共享 MCP 工具 |
| **Reduced Motion** | harness-ui | 辅助可访问性设置 |
| **TeammateIdle/TaskCompleted Hook** | breezing | 自动化团队监控 |
| **Agent Memory (memory frontmatter)** | task-worker, code-reviewer | 持久学习 |
| **Fast mode (Opus 4.6)** | 全技能 | 高速输出模式 |
| **自动记忆记录** | session-memory | 自动持久化跨会话知识 |
| **技能预算缩放** | 全技能 | 自动按上下文窗口的 2% 调整 |
| **Task(agent_type) 限制** | agents/ | 限制可启动的子代理类型 |
| **Plugin settings.json** | setup | 减少 init token，并立即启用安全保护 |
| **Worktree isolation** | breezing, parallel-workflows | 安全地并行写同一文件 |
| **Background agents** | generate-video | 异步生成场景 |
| **ConfigChange hook** | hooks | 审计配置修改 |
| **last_assistant_message** | session-memory | 评估会话质量 |
| **Sonnet 4.6 (1M context)** | 全技能 | 处理大规模上下文 |
| **内存泄漏修复 (v2.1.50~v2.1.63)** | breezing, work | 提升长时团队会话稳定性 |
| **`claude agents` CLI (v2.1.50)** | troubleshoot | 诊断与确认 agent 定义 |
| **WorktreeCreate/Remove hook (v2.1.50)** | breezing | 自动完成 Worktree 生命周期的初始化与清理（已实现） |
| **`claude remote-control` (v2.1.51)** | 已调研，未来支持 | 连接外部构建与本地环境服务 |
| **`/simplify` (v2.1.63)** | work | Phase 3.5 Auto-Refinement：实现后的自动代码精炼 |
| **`/batch` (v2.1.63)** | breezing | 并行委托横向迁移任务 |
| **`code-simplifier` 插件** | work | 在 `--deep-simplify` 时做更深层重构 |
| **HTTP hooks (v2.1.63)** | hooks | 提供 JSON POST 模板；配置 `HARNESS_WEBHOOK_URL` 后可启用 TaskCompleted 通知 |
| **Auto-memory worktree 共享 (v2.1.63)** | breezing | 在 worktree agent 之间共享记忆 |
| **`/clear` 技能缓存重置 (v2.1.63)** | troubleshoot | 诊断技能开发时的缓存问题 |
| **`ENABLE_CLAUDEAI_MCP_SERVERS` (v2.1.63)** | setup | 关闭 claude.ai MCP server 的可选开关 |
| **Effort levels + ultrathink (v2.1.68)** | harness-work | 通过多因素评分，为复杂任务自动注入 ultrathink |
| **Agent hooks (v2.1.68)** | hooks | 通过 `type: "agent"` 实现 LLM 级代码质量防护 |
| **移除 Opus 4/4.1（v2.1.68）** | — | 从 first-party API 中移除，并自动迁移到 Opus 4.6 |
| **`${CLAUDE_SKILL_DIR}` 变量 (v2.1.69)** | 全技能 | 让技能内引用路径不依赖具体运行环境 |
| **InstructionsLoaded hook (v2.1.69)** | hooks | 跟踪会话前 instructions 的加载事件 |
| **新增 `agent_id` / `agent_type` (v2.1.69)** | hooks, breezing | 稳定识别 teammate 及其角色 |
| **`{"continue": false}` teammate 响应 (v2.1.69)** | breezing | 在全部任务完成时自动停止团队循环 |
| **`/reload-plugins` (v2.1.69)** | 全技能 | 编辑技能 / hook 后立即生效 |
| **`includeGitInstructions: false` (v2.1.69)** | work, breezing | 在不需要 git 提示时减少 token 消耗 |
| **`git-subdir` plugin source (v2.1.69)** | setup, release | 支持位于子目录中的 plugin source |
| **Auto Mode (RP Phase 1)** | breezing, work | CC 原生能力；Harness 侧目前只跟踪 PermissionDenied，判断逻辑尚未实现，默认仍使用 `bypassPermissions` |
| **Per-agent hooks (v2.1.69+)** | agents-v3/ | 在 agent frontmatter 中增加 `hooks` 字段，为 Worker 配置 PreToolUse guard，为 Reviewer 配置 Stop 日志 |
| **Agent `isolation: worktree` (v2.1.50+)** | agents-v3/worker | 在 Worker agent 定义中加入 `isolation: worktree`，并发写入时自动隔离 worktree |
| **Compaction 图片保留 (v2.1.70)** | notebookLM, harness-review | 在 summary 请求中保留图片，并提升 prompt cache 复用效果 |
| **子代理最终报告精简化 (v2.1.70)** | breezing, harness-work | 减少子代理完成报告的 token 消耗 |
| **`--resume` 不再重新注入技能列表 (v2.1.70)** | session | 会话恢复时节省约 600 token |
| **Plugin hooks 修复 (v2.1.70)** | hooks | 修复 `/plugin` 后 Stop/SessionEnd 触发、模板冲突及 WorktreeCreate/Remove 行为 |
| **Teammate 嵌套防护追加修复 (v2.1.70)** | breezing | 在 v2.1.69 适配基础上追加更多嵌套防护 |
| **PostToolUseFailure hook (v2.1.70)** | hooks | 新增在工具调用失败时触发的 hook 事件 |
| **`/loop` + Cron 调度 (v2.1.71)** | breezing, harness-work | 可通过 `/loop 5m <prompt>` 定期运行，用于自动监控任务进度 |
| **Background Agent 输出路径修复 (v2.1.71)** | breezing, parallel-workflows | 完成通知中包含输出文件路径，即使压缩后也能回收结果 |
| **`--print` 团队 agent hang 修复 (v2.1.71)** | CI 相关 | 修复 `--print` 模式下团队 agent 卡住的问题 |
| **Plugin 安装并发修复 (v2.1.71)** | breezing | 提升多实例场景下的插件状态稳定性 |
| **Marketplace 改进 (v2.1.71)** | setup | 修复 @ref 解析器、update merge conflict、MCP server 去重，以及 `/plugin uninstall` 使用 settings.local.json |
| **Subagent `background` 字段 (v2.1.71+)** | breezing, parallel-workflows | 在 agent 定义中加入 `background: true`，使其始终作为后台任务执行 |
| **Subagent `local` memory scope (v2.1.71+)** | agents-v3/ | 通过 `memory: local` 存入 `.claude/agent-memory-local/`，与 VCS 隔离敏感学习内容 |
| **Agent Teams 实验开关 (v2.1.71+)** | breezing | 通过 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` 启用 Agent Teams，且已写入官方文档 |
| **`/agents` 命令 (v2.1.71+)** | troubleshoot, setup | 提供交互式 agent 管理 UI，可创建、编辑、删除和浏览 |
| **Desktop Scheduled Tasks (v2.1.71+)** | harness-work | CC 原生能力；Harness 侧无默认配置，但可使用 CronCreate 工具 |
| **`CronCreate/CronList/CronDelete` 工具 (v2.1.71+)** | breezing, harness-work | `/loop` 背后使用的工具，可在会话中管理定时任务 |
| **`CLAUDE_CODE_DISABLE_CRON` 环境变量 (v2.1.71+)** | setup | 设为 `1` 可禁用 Cron 调度器，适合受限安全环境 |
| **`--agents` CLI flag (v2.1.71+)** | breezing, CI | 以 JSON 形式传入会话级 agent 定义，不落盘保存 |
| **`ExitWorktree` 工具 (v2.1.72)** | breezing, harness-work | 用于程序化离开 worktree 会话 |
| **Effort levels 简化 (v2.1.72)** | harness-work | 移除 `max` 持久档位，仅保留 `low/medium/high` 三档 + `○ ◐ ●` 符号，`/effort auto` 可重置默认 |
| **Agent tool `model` 参数恢复 (v2.1.72)** | breezing | 恢复按调用覆盖模型的能力 |
| **`/plan` description 参数 (v2.1.72)** | harness-plan | 支持像 `/plan fix the auth bug` 这样带描述直接进入计划模式 |
| **并行工具调用修复 (v2.1.72)** | breezing, harness-work | Read/WebFetch/Glob 失败不再取消兄弟调用（仅 Bash 错误会级联） |
| **Worktree isolation 修复 (v2.1.72)** | breezing | 修复 Task resume 时 cwd 恢复，以及 background 通知带 worktreePath |
| **`/clear` 保留后台 agent (v2.1.72)** | breezing | `/clear` 只结束前台任务，后台 agent 保持运行 |
| **一组 Hooks 修复 (v2.1.72)** | hooks | 修复 transcript_path、PostToolUse 双重显示、async hooks stdin 与 skill hooks 重复触发问题 |
| **HTML 注释隐藏 (v2.1.72)** | 全技能 | `CLAUDE.md` 中的 `<!-- -->` 在自动注入时隐藏，但 Read 工具仍可看到 |
| **新增 Bash auto-approval (v2.1.72)** | guardrails | 将 `lsof`、`pgrep`、`tput`、`ss`、`fd`、`fdfind` 加入允许列表 |
| **Prompt cache 修复 (v2.1.72)** | 全技能 | 修复 SDK `query()` 的缓存行为，最高可减少 12 倍输入 token 成本 |
| **Output Styles (v2.1.72+)** | 全技能 | 支持在 `.claude/output-styles/` 中定义自定义输出风格，`harness-ops` 提供 Plan/Work/Review 结构化输出 |
| **`permissionMode` in agent frontmatter (v2.1.72+)** | agents-v3/ | 在 agent frontmatter 中声明 `permissionMode`，spawn 时无需额外传 `mode` |
| **Agent Teams 官方最佳实践 (v2.1.72+)** | breezing | 把 5-6 tasks/teammate、`teammateMode` 和 plan approval 模式固化进 team-composition |
| **Sandboxing (`/sandbox`)** | breezing, harness-work | 提供 OS 级文件系统 / 网络隔离，作为 `bypassPermissions` 的补充层 |
| **`opusplan` 模型别名** | breezing | Plan 时用 Opus、执行时自动切到 Sonnet，适合 Lead 的 Plan → Execute 流程 |
| **`CLAUDE_CODE_SUBAGENT_MODEL` 环境变量** | breezing, harness-work | 统一指定子代理使用的模型，集中控制 Worker / Reviewer |
| **`availableModels` 设置** | setup | 通过白名单约束可用模型，支持企业级模型治理 |
| **Checkpointing (`/rewind`)** | harness-work | 跟踪会话状态、支持回滚与摘要，便于安全探索与实验 |
| **Code Review (managed service)** | harness-review | 提供多代理 PR 评审 + `REVIEW.md`，面向 Teams / Enterprise 的 Research Preview |
| **Status Line (`/statusline`)** | 全技能 | 用自定义 shell 脚本持续显示上下文占用、成本与 git 状态 |
| **1M Context Window (`sonnet[1m]`)** | harness-review, breezing | 用 100 万 token 上下文窗口做大代码库分析 |
| **Per-model Prompt Caching Control** | 全技能 | 通过 `DISABLE_PROMPT_CACHING_*` 对不同模型分别控制缓存，用于调试和成本优化 |
| **`CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING`** | harness-work | 关闭 Adaptive Reasoning，回到固定 thinking budget，便于成本可预测 |
| **Chrome Integration (`--chrome`, beta)** | harness-work, harness-review | 提供浏览器自动化，用于 UI 测试、表单输入和控制台调试；可通过 `/chrome` 在会话中切换 |
| **LSP 服务器集成 (`.lsp.json`)** | setup | CC 原生能力；Harness 不提供默认 `.lsp.json`，可通过 `/setup lsp` 单独配置 |
| **`SubagentStart`/`SubagentStop` matcher (v2.1.72+)** | breezing, hooks | 可在 settings.json 层按 agent type 监控子代理生命周期，分别跟踪 Worker / Reviewer / Scaffolder / Video Generator |
| **Agent Teams: Task Dependencies** | breezing | 自动管理任务依赖，依赖完成后 blocked 任务自动解锁，并用文件锁避免 claiming 冲突 |
| **`--teammate-mode` CLI 标志 (v2.1.72+)** | breezing | 支持在单个会话里切换 `in-process` / `tmux` 展示模式 |
| **`CLAUDE_CODE_DISABLE_BACKGROUND_TASKS` (v2.1.72+)** | setup | 设为 `1` 可禁用所有后台任务能力，适合限制后台执行的安全环境 |
| **`CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` (v2.1.72+)** | breezing, harness-work | 可调整子代理 auto-compaction 阈值（默认 95%），如设为 `50` 可更早压缩以提高长时 Worker 稳定性 |
| **`cleanupPeriodDays` 设置 (v2.1.72+)** | setup | 控制子代理 transcript 的自动清理周期（默认 30 天） |
| **`/btw` 侧问题模式 (v2.1.72+)** | 全技能 | 保留当前上下文提一个短问题，不调用工具、不写入历史，是轻量级子代理替代方案 |
| **Plugin CLI 命令组 (v2.1.72+)** | setup | 提供 `claude plugin install/uninstall/enable/disable/update` + `--scope`，便于脚本化自动化 |
| **Remote Control 强化 (v2.1.72+)** | 已调研，未来支持 | 可通过 `/remote-control`（`/rc`）在会话内启用，并支持 `--name`、`--sandbox`、`--verbose`、`/mobile` 二维码与自动重连 |
| **`skills` field in agent frontmatter (v2.1.72+)** | agents-v3/ | 支持为子代理预加载技能。当前 Worker 预注入 `harness-work` + `harness-review`，Reviewer 注入 `harness-review`，Scaffolder 注入 `harness-setup` + `harness-plan`（已实现） |
| **`modelOverrides` setting (v2.1.73)** | setup, breezing | 将模型选择器中的条目映射到 Bedrock ARN 等自定义 provider model ID |
| **`/output-style` deprecated (v2.1.73)** | 全技能 | 已迁移到 `/config`，输出风格选择统一进入配置菜单 |
| **Bedrock/Vertex Opus 4.6 default (v2.1.73)** | breezing | 云服务环境中的默认 Opus 从 4.1 升级为 4.6 |
| **`autoMemoryDirectory` setting (v2.1.74)** | session-memory, setup | 支持自定义自动记忆目录，实现项目级记忆隔离 |
| **`CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` (v2.1.74)** | hooks | SessionEnd hook 的超时时间可配置，不再固定为 1.5 秒后强杀 |
| **Full model ID fix (v2.1.74)** | agents-v3/, breezing | 修复 `claude-opus-4-6` 这类完整模型 ID 在 agent frontmatter / JSON config 中的识别 |
| **Streaming API 内存泄漏修复 (v2.1.74)** | breezing, harness-work | 修复流式响应缓冲导致 RSS 无上限增长的问题 |
| **`--remote` / Cloud Sessions** | breezing, harness-work | 支持用 `--remote` 从终端启动云端会话，执行异步任务 |
| **`/teleport` (`/tp`)** | session | 将云端会话接回本地终端 |
| **`CLAUDE_CODE_REMOTE` 环境变量** | hooks, session-env-setup | 用于识别云端 vs 本地执行，并支撑 hook 条件分支 |
| **`CLAUDE_ENV_FILE` SessionStart 持久化** | hooks, session-env-setup | 将 SessionStart hook 中设置的环境变量传递给后续 Bash 命令 |
| **Slack Integration (`@Claude`)** | — | 未来能力（面向 Teams / Enterprise）；Harness 侧暂无实现 |
| **Server-managed settings (public beta)** | setup | 支持由服务端统一下发配置，面向 Teams / Enterprise |
| **Microsoft Foundry** | setup, breezing | 新增云服务提供方 |
| **`PreCompact` hook** | hooks | 在上下文压缩前保存状态并提醒 WIP 任务（已实现） |
| **`Notification` hook event** | hooks | 提供通知触发时的自定义处理器（已实现） |
| **`/context` 命令 (v2.1.74)** | all skills | 可视化上下文消耗并给出优化建议 |
| **`maxTurns` agent 安全限制** | agents-v3/ | 通过 turn 上限避免失控：Worker 100，Reviewer 50，Scaffolder 75 |
| **Output token limits 64k/128k (v2.1.77)** | all skills | Opus 4.6 / Sonnet 4.6 默认输出 64k，上限 128k token |
| **`allowRead` sandbox 设置 (v2.1.77)** | harness-review | 在 `denyRead` 范围内重新开放特定路径读取 |
| **PreToolUse `allow` 尊重 `deny` (v2.1.77)** | guardrails | hook 中的 `allow` 不再覆盖 settings.json 里的 `deny` |
| **Agent `resume` -> `SendMessage` (v2.1.77)** | breezing | 废弃 Agent tool 的 `resume` 参数，改用 `SendMessage({to: agentId})` |
| **`/branch`（原 `/fork`）(v2.1.77)** | session | `/fork` 更名为 `/branch`，旧别名仍保留 |
| **`claude plugin validate` 增强 (v2.1.77)** | setup | 增加对 frontmatter 与 hooks.json 的语法校验 |
| **`--resume` 提速 45% (v2.1.77)** | session | fork-heavy 会话恢复更快，同时降低内存占用 |
| **Stale worktree 竞态修复 (v2.1.77)** | breezing | 防止活跃 worktree 被误删 |
| **`StopFailure` hook event (v2.1.78)** | hooks | 捕获 API 错误导致的会话停止失败 |
| **`${CLAUDE_PLUGIN_DATA}` 变量 (v2.1.78)** | hooks, setup | 提供插件更新后仍可持久保留的数据目录 |
| **Agent `effort`/`maxTurns`/`disallowedTools` frontmatter (v2.1.78)** | agents-v3/ | 支持以声明式方式控制插件 agent 的 effort、turn limit 和禁用工具 |
| **`deny: ["mcp__*"]` 修复 (v2.1.78)** | setup | 修复 settings.json deny 对 MCP 工具的拦截 |
| **`ANTHROPIC_CUSTOM_MODEL_OPTION` (v2.1.78)** | setup | 支持自定义模型选择器项 |
| **`--worktree` skills/hooks 加载修复 (v2.1.78)** | breezing | 修复使用 worktree 标志时 skills / hooks 不能正常加载的问题 |
| **Skill `effort` frontmatter (v2.1.80)** | harness-work, harness-review, harness-plan, harness-release | 让 5 个 verb skills 自身也能声明思考量，从而提升复杂流程的起步质量 |
| **Agent `initialPrompt` frontmatter (v2.1.83)** | agents-v3/ | 让 Worker / Reviewer / Scaffolder 在第一轮就更稳定地进入各自角色 |
| **`sandbox.failIfUnavailable` (v2.1.83)** | setup, guardrails | 防止 sandbox 启动失败后静默回退到 unsandboxed 模式 |
| **`CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` (v2.1.83)** | hooks, setup | 缩小 hook / Bash / MCP stdio subprocess 中的凭据泄露面 |
| **`TaskCreated` / `CwdChanged` / `FileChanged` hooks (v2.1.83-2.1.84)** | hooks, session | 增加 reactive state tracking 与 Plans / 规则重读提醒 |
| **Rules / skills `paths:` YAML list (v2.1.84)** | setup, localize-rules | 让多个 glob 以结构化方式保存，提升规则适用范围的可读性和稳定性 |
| **Hooks conditional `if` field (v2.1.85)** | hooks, guardrails | 将 `PermissionRequest` 缩到安全 Bash 与编辑类操作，减少无意义 hook 触发与误警报 |
| **Large session truncation 修复 (v2.1.78)** | session | 修复超大 session 截断问题 |
| **`--console` auth flag (v2.1.79)** | setup | 用于 Anthropic Console API 计费认证 |
| **Turn duration 显示 (v2.1.79)** | all skills | 可通过 `/config` 切换是否显示每轮执行时长 |
| **`CLAUDE_CODE_PLUGIN_SEED_DIR` 多目录支持 (v2.1.79)** | setup | 支持配置多个 seed 目录 |
| **SessionEnd hooks `/resume` 修复 (v2.1.79)** | hooks | 修复交互式会话切换时 SessionEnd 的触发 |
| **18MB startup memory 减少 (v2.1.79)** | all skills | 降低启动阶段的内存占用 |
| **MCP tool description cap 2KB (v2.1.84)** | all skills | 限制 OpenAPI 生成的超大 MCP schema，避免上下文膨胀；属于 CC 自动继承改进 |
| **`TaskCreated` hook blocking (v2.1.84)** | hooks | 让 hook 在 TaskCreate 时同步阻塞触发，用于 runtime-reactive 的状态跟踪 |
| **Idle-return prompt 75min (v2.1.84)** | session | 离席超过 75 分钟后提示 `/clear`，减少 stale session 浪费 token；属于 CC 自动继承 |
| **`X-Claude-Code-Session-Id` header (v2.1.86)** | setup | 为 API 请求加上会话 ID header，便于代理层统计；属于 CC 自动继承 |
| **Cowork Dispatch 修复 (v2.1.87)** | breezing | 修复 Cowork Dispatch 消息分发；属于 CC 自动继承 |
| **`PermissionDenied` hook event (v2.1.89)** | hooks, breezing | 在 auto mode classifier 拒绝时触发，可通过 `{retry:true}` 引导重试；已在 Breezing Worker / Lead 通知中实现 |
| **`"defer"` permission decision (v2.1.89)** | hooks, breezing | PreToolUse 返回 `"defer"` 时，可先暂停无头会话，再通过 resume 重新评估；用于 Breezing 安全阀 |
| **`updatedInput` + `AskUserQuestion` (v2.1.89)** | hooks | 允许外部 UI 收集答案后以 `allow` + 更新后的输入回灌，作为未来交互式流程的基础 |
| **Hook output >50K disk save (v2.1.89)** | hooks | 大输出改为落盘 + 预览，避免上下文膨胀 |
| **Hooks `if` compound command fix (v2.1.89)** | hooks | 修复 `ls && git push`、`FOO=bar git push` 等复合命令的 `if` 匹配问题；属于 CC 自动继承 |
| **Autocompact thrash loop fix (v2.1.89)** | all skills | 连续 3 次 compact 后又立刻再填充时，会输出 actionable error 并停止；属于 CC 自动继承 |
| **Nested CLAUDE.md re-injection fix (v2.1.89)** | all skills | 修复长会话中 CLAUDE.md 被反复注入的问题；属于 CC 自动继承 |
| **Thinking summaries default off (v2.1.89)** | all skills | 默认关闭 thinking summaries，只有设置 `showThinkingSummaries:true` 才恢复；属于 CC 自动继承 |
| **PreToolUse exit 2 JSON fix (v2.1.90)** | hooks, guardrails | 修复 JSON stdout + exit 2 的阻断行为，让 pre-tool.sh deny 更可靠；属于 CC 自动继承 |
| **PostToolUse format-on-save fix (v2.1.90)** | hooks | 修复 PostToolUse 写回文件后触发 Edit/Write 失败的问题；属于 CC 自动继承 |
| **`--resume` prompt-cache miss fix (v2.1.90)** | session | 修复 v2.1.69 之后 deferred tools/MCP/agents 使用场景下的 resume cache miss；属于 CC 自动继承 |
| **SSE/transcript performance (v2.1.90)** | all skills | 将 SSE frame 处理从 O(n²) 优化到 O(n)，并把 transcript 写入优化为线性；属于 CC 自动继承 |
| **`/powerup` interactive lessons (v2.1.90)** | — | 提供 Claude Code 功能学习的动画式演示；属于 CC 自动继承 |

## 功能详情

### Task tool 指标

可汇总子代理消耗的 token 数、工具调用次数与执行时长。
`parallel-workflows` 技能会聚合多个子代理的指标，用于成本分析。

```
metrics: {tokens: 40000, tools: 7, duration: 67s}
```

### `/debug` 命令

用于会话诊断。适合排查复杂错误和异常行为的根因。
调用后会自动触发 `troubleshoot` 技能，按结构化方式展开诊断。

### PDF 页范围指定

读取大型 PDF 时可以指定页码范围（如 `pages: "1-5"`）。
适用于 `notebookLM` 的文档处理，以及 `harness-review` 对大型规格文档的引用。

### Git log 标志

通过 `git log` 的结构化选项（如 `--format`、`--stat`、`--since`）提升信息获取效率。
可用于生成 release notes、分析提交和追踪变更。

### OAuth 认证

用于为不支持 DCR（Dynamic Client Registration）的 MCP server 配置 OAuth 认证。
主要用于 `codex-review` 技能中的 Codex CLI 连接。

### 68% 内存优化

通过 `--resume` 恢复会话时，可显著降低内存占用。
对长时间工作会话中的上下文延续尤其有帮助。

### 子代理 MCP

通过 Task tool 启动的子代理可以共享父会话的 MCP 工具。
这使得 `task-worker` 在并行实现时，多个代理可以使用相同的 MCP 工具集。

### Reduced Motion

这是一个可访问性选项，用于减少动画和运动效果。
在 `harness-ui` 生成界面时需要纳入考虑。

### TeammateIdle/TaskCompleted Hook

当 Breezing 团队成员进入 idle，或有任务完成时，会触发这一组 hook。
具体由 `scripts/hook-handlers/teammate-idle.sh` 和 `task-completed.sh` 处理。

```json
"TeammateIdle": [{"hooks": [{"type": "command", "command": "...teammate-idle", "timeout": 10}]}],
"TaskCompleted": [{"hooks": [{"type": "command", "command": "...task-completed", "timeout": 10}]}]
```

### Agent Memory (memory frontmatter)

通过在 agent 定义 YAML 中设置 `memory: project` 来开启持久记忆。
这样 `task-worker` 和 `code-reviewer` 就能跨会话学习过去的实现模式、失败经历及解决方式。

### Fast mode (Opus 4.6)

通过 `/fast` 切换到高速输出模式，底层仍使用同一套 Opus 4.6 模型。
对所有技能可用，特别适合缩短长实现任务中的等待时间。

### 自动记忆记录

会在会话结束时自动把学习内容写入记忆文件。
由 `session-memory` 技能管理，并在下一个会话中自动恢复之前的上下文。

### 技能预算缩放

`SKILL.md` 的文本预算会自动调整为当前上下文窗口的 2%。
推荐的 500 行只是经验值，实际可用上限仍取决于模型上下文窗口大小。

### Task(agent_type) 限制

调用 Task tool 时可通过 `subagent_type` 限制允许启动的子代理类型。
配合 `agents/` 中的定义，可以确保只启动预期角色的代理。

### Plugin settings.json

允许在插件的 `settings.json` 中预先定义初始化配置。
这样既能减少 init token 消耗，也能让安全策略从会话一开始就生效。

### Worktree isolation

通过 `git worktree` 让多个代理并行写同一文件时更安全。
这能减少 `breezing` 与 `parallel-workflows` 下的并发冲突。

### Background agents

以异步方式启动后台 agent，使主流程无需等待其结束即可继续。
在 `generate-video` 中可用于并行生成多个场景。

### ConfigChange hook

当配置文件（如 `settings.json`）发生变化时触发。
会通过 `scripts/hook-handlers/config-change.sh` 记录并审计相关变更。

### last_assistant_message

允许在会话结束时读取最后一条 assistant 消息。
`session-memory` 会利用它来做会话质量自评。

### Sonnet 4.6 (1M context)

Sonnet 4.6 支持最高 1M token 上下文窗口。
适用于大型代码库分析和长文档处理，并对全部技能开放。

> 补充：在 2.1.69 系列中，旧的 Sonnet 4.5 引用默认会自动迁移到 Sonnet 4.6。

### 内存泄漏修复 (v2.1.50~v2.1.63)

CC 2.1.50 修复了与 LSP 诊断数据、大型工具输出、文件历史以及 shell 执行相关的内存泄漏。
同时还加入了已完成任务的垃圾回收机制，使 `/breezing` 这类长时间团队会话的稳定性明显提升。
到 v2.1.63 又进一步修复了 MCP 重连泄漏、git root 缓存、JSON 解析缓存、Teammate 消息保留和 shell 命令前缀缓存泄漏。
Harness 侧本身也已通过 JSONL 轮转（500 -> 400 行）和原子更新做了额外防护。

### `claude agents` CLI (v2.1.50)

可以通过 `claude agents list` 查看已注册的 agent 列表。
`troubleshoot` 技能会利用它排查 agent spawn 失败问题。

```bash
claude agents list   # 查看已注册 agent 列表
```

### WorktreeCreate/WorktreeRemove hook (v2.1.50)

这是一组在创建 / 删除 worktree 时触发的生命周期 hook。
主要用于 `/breezing` 并行工作流中的自动初始化与清理。
已在 `scripts/hook-handlers/worktree-create.sh` 和 `worktree-remove.sh` 中实现。

### `claude remote-control` (v2.1.51)

这是一个可连接外部构建系统与本地服务环境的子命令。
未来可以进一步用于 Breezing 的跨会话控制和 CI 集成。

### `/simplify` (v2.1.63)

这是 CC 2.1.63 新增的“实现后自动精炼代码”命令。
在 `/work` 中被纳入 Phase 3.5 Auto-Refinement，可在实现完成后自动整理和简化代码。
配合 `code-simplifier` 插件，还能通过 `--deep-simplify` 进入更深入的重构模式。

### `/batch` (v2.1.63)

这是一个用于并行委托“横向展开任务”的命令，例如把同一类修改应用到多个文件的迁移工作。
通常会与 `/breezing` 搭配使用，让 Breezing 团队并行执行批量迁移任务。
它有助于提高重复性工作的效率，并减少人为失误。

### `code-simplifier` 插件

这是为 `/simplify` 提供深度重构模式的外部插件。
当指定 `--deep-simplify` 时，它会自动拆解复杂逻辑、去除多余抽象并改进命名。
普通 `/simplify` 适合轻量整理，而 `--deep-simplify` 则适合更深入的重构。

### HTTP hooks (v2.1.63)

这是 CC 2.1.63 新增的一种 hook 形式。在原有 `command` / `prompt` 类型之外，新增了 `http` 类型。
它可以把 JSON POST 到指定 URL，从而和外部服务（如 Slack、仪表盘、指标采集系统）联动。
更详细的说明见 [.claude/rules/hooks-editing.md](../.claude/rules/hooks-editing.md) 中的 “http Type” 小节。

### Auto-memory worktree 共享 (v2.1.63)

在 CC 2.1.63 中，当启用 `isolation: "worktree"` 时，Agent Memory 可以在多个 worktree 间共享。
这让 `/breezing` 下并行运行的 Implementer 即使各自隔离在不同 worktree，也仍能共同读取和更新同一个 `MEMORY.md`。
这样既能共享知识，也能减少多个实现者重复处理同一个问题。

### `/clear` 技能缓存重置 (v2.1.63)

这是 CC 2.1.63 新增的技能缓存重置命令。
它可以解决“编辑了技能文件，但运行时仍然使用旧缓存”的问题，这在技能开发时非常常见。
目前已纳入 `troubleshoot` 技能中的缓存问题排查流程。

### `ENABLE_CLAUDEAI_MCP_SERVERS` (v2.1.63)

这是 CC 2.1.63 新增的环境变量。将其设为 `false` 时，可以禁用 claude.ai 提供的 MCP server。
适合在安全策略要求限制外部 MCP 连接的环境中使用。
目前已加入 `setup` 技能的环境初始化检查清单。

### Agent hooks (v2.1.68)

这是 CC 2.1.68 新增的 `type: "agent"` hook。由 LLM agent 来做 hook 判断，可以动态识别正则表达式难以覆盖的代码质量问题。
在 Harness 中只限定用于 3 个位置，并通过 `model: "haiku"` 与 `matcher` 缩小范围以控制成本：

- **PreToolUse Write|Edit**：拦截密钥写入、TODO stub 和安全漏洞
- **Stop**：检查是否仍残留 WIP 任务（例如 Plans.md 中还有 `cc:WIP`）
- **PostToolUse Write|Edit**：执行异步代码评审（质量、命名、单一职责）

如果效果不足，设计上也支持退回到 `command` 型 hook。

### Effort levels + ultrathink (v2.1.68)

从 CC 2.1.68 开始，Opus 4.6 的默认推理级别变成 **medium effort**。
通过 `ultrathink` 关键字，可以在单轮中临时启用 high effort（extended thinking）。
`harness-work` 会基于多因素评分（如变更文件数、目标目录、关键词、失败历史、PM 明确指定）计算分数，并在分数达到 3 及以上时，自动在 Worker spawn prompt 开头注入 `ultrathink`。
更多细节见 `skills-v3/harness-work/SKILL.md` 中的“Effort 级别控制”部分。

### 移除 Opus 4/4.1（v2.1.68）

CC 2.1.68 从 first-party API 中移除了 Opus 4 和 Opus 4.1。
如果 Harness 中的 agent 使用了类似 `model: opus` 的配置，会自动迁移到 Opus 4.6。
由于 Worker / Reviewer 使用的是 `model: sonnet`，因此不受影响；只有使用 Opus 的 Lead 会感受到 medium effort 成为默认值这一变化。

### `${CLAUDE_SKILL_DIR}` 变量 (v2.1.69)

CC 2.1.69 新增了技能执行时可用的基准路径变量 `${CLAUDE_SKILL_DIR}`。
Harness 统一把 `SKILL.md` 指向 `references/*.md` 的路径改为 `${CLAUDE_SKILL_DIR}/references/...`，从而让 codex / opencode 镜像也保持相同引用结构。

### InstructionsLoaded hook (v2.1.69)

CC 2.1.69 新增了 `InstructionsLoaded` 事件。
Harness 为此加入了 `scripts/hook-handlers/instructions-loaded.sh`，用于在 instructions 加载完成后执行轻量跟踪与前置校验。

### 新增 `agent_id` / `agent_type` (v2.1.69)

Teammate 相关事件中新增了 `agent_id` 和 `agent_type`。
Harness 的 guardrail 也从原本依赖 `session_id`，扩展为优先依赖 `agent_id`（fallback 仍是 `session_id`），从而让角色级防护更稳定。

### `{"continue": false}` teammate 响应 (v2.1.69)

`TeammateIdle` / `TaskCompleted` 现在允许返回 `{"continue": false, "stopReason": "..."}`。
在 Harness 中，这一返回被用于“收到 stop 请求”以及“全部任务完成”这两类场景，从而明确 breezing 的停止条件。

### `/reload-plugins` (v2.1.69)

为了在编辑技能或 hook 后无需重启会话即可生效，开发流程中加入了 `/reload-plugins`。
标准步骤为：编辑 → `/reload-plugins` → 重新执行。

### `includeGitInstructions: false` (v2.1.69)

对于不需要始终嵌入 git 指令的任务，可以通过 `includeGitInstructions: false` 来减少 token 消耗。
Harness 推荐在 breezing / work 的轻量任务（例如文档更新）中使用它。

### `git-subdir` plugin source (v2.1.69)

现在支持把 plugin source 放在 monorepo 的子目录中，以 `git-subdir` 方式管理。
在 Harness 中，当前仍不强制向 `.claude-plugin/plugin.json` 添加新字段，而是在发版时显式声明 `plugin source`，优先保持兼容性。

### Compaction 图片保留 (v2.1.70)

从 CC 2.1.70 开始，在上下文压缩（Compaction）时，summary 请求会保留图片。
这样一来，即使会话中包含截图或图表，压缩后依然能保留图像上下文。
同时 prompt cache 的复用率也会提升，对所有涉及图片处理的技能都有帮助。

### 子代理最终报告简化 (v2.1.70)

子代理完成时输出的最终报告被压缩得更简洁，从而减少了 token 消耗。
当 `breezing` 或 `harness-work` 同时启动大量子代理时，这类累计节省尤为明显。

### `--resume` 不再重新注入技能列表 (v2.1.70)

在通过 `--resume` 恢复会话时，系统不再重新注入技能列表。
这大约能节省 600 token，也让 `session` 技能中的恢复流程更轻量。

### Plugin hooks 修复 (v2.1.70)

v2.1.70 修复了多项与 Plugin hooks 相关的问题：
- `Stop` / `SessionEnd` hook 在执行 `/plugin` 命令后也能正常触发
- 多个使用相同模板的 hook 之间不再冲突
- `WorktreeCreate` / `WorktreeRemove` hook 可正常工作

### Teammate 嵌套防护追加修复 (v2.1.70)

在 v2.1.69 已经加入的 Teammate 嵌套防护基础上，又做了一轮补充修复。
进一步增强了防止 agent 无限递归 spawn 其他 agent 的保护。

### PostToolUseFailure hook (v2.1.70)

CC 2.1.70 增加了 `PostToolUseFailure` 事件，这是一种在工具调用失败时触发的新 hook。
Harness 会在 `hooks` 技能和 `error-recovery` 中利用它，在连续失败场景下做自动升级处理（连续失败 3 次后停止）。

```json
"PostToolUseFailure": [{
  "hooks": [{
    "type": "command",
    "command": "...post-tool-failure.sh",
    "timeout": 10
  }]
}]
```

### `/loop` + Cron 调度 (v2.1.71)

CC 2.1.71 增加了 `/loop` 命令。像 `/loop 5m <prompt>` 这样指定时间间隔和 prompt 后，就可以做 Cron 风格的定期执行。
在 `breezing` 中，可以通过 `/loop 5m /sync-status` 做任务进度的周期性检查。
与已有的 `TeammateIdle`（被动、事件驱动）不同，`/loop` 提供了主动型定期监控能力。

### Background Agent 输出路径修复 (v2.1.71)

从 CC 2.1.71 起，Background Agent 的完成通知中会包含输出文件路径。
这让我们在上下文压缩之后，也能安全回收后台 agent 的结果。
因此 `breezing` 和 `parallel-workflows` 中的 `run_in_background: true` 终于具备了实用价值。

### `--print` 团队 agent hang 修复 (v2.1.71)

修复了 `--print` 模式下团队 agent 卡住的问题。
这提升了在 CI 流程中执行 `claude --print` 时的稳定性。

### Plugin 安装并发修复 (v2.1.71)

修复了多个 Claude Code 实例同时安装插件时的状态竞争问题。
这也提升了在 `breezing` 中多个 Teammate 同时启动时的插件加载稳定性。

### Marketplace 改进 (v2.1.71)

CC 2.1.71 对 Marketplace 做了多项改进：
- 修复 `@ref` 解析器，让 `owner/repo@vX.X.X` 这类引用解析更准确
- 修复 update 时的 merge conflict，使插件更新更稳定
- 增加 MCP server 去重，防止同一 MCP server 被重复注册
- 让 `/plugin uninstall` 使用 `settings.local.json`，从而更准确反映用户本地设置

### Per-agent hooks (v2.1.69+)

CC 2.1.69 在 agent 定义 frontmatter 中加入了 `hooks` 字段。
这意味着除了全局 `hooks.json` 之外，还可以定义只属于某个 agent 的局部 hook。

Harness 当前的使用方式：
- **Worker**：在 `PreToolUse` 中复用 `pre-tool.sh`，为 Write/Edit 增加 guardrail
- **Reviewer**：在 `Stop` 时输出评审会话结束日志

这类 agent 内部 hook 只在该 agent 生命周期内生效，结束时会自动清理。

### Agent `isolation: worktree` (v2.1.50+)

在 agent 的 frontmatter 中加上 `isolation: worktree` 后，
该 agent 启动时会自动创建 git worktree，并在独立的仓库副本中工作。
如果没有留下改动，worktree 会自动清理。

在 Harness 中，我们已为 Worker agent 启用了 `isolation: worktree`。
配合 `memory: project` 使用时，多个 worktree 之间还能共享 Agent Memory（`MEMORY.md`），让并行 Worker 共同读取和更新相同的学习内容。

### Auto Mode rollout 策略

我们把 Auto Mode 视为一个“将 Claude Code 团队执行进一步往安全侧推进”的候选迁移方向。
不过目前 shipped default 仍是 `bypassPermissions`，并且 project template 与 frontmatter 中仍只保留官方文档已列出的 permission mode。

| 层级 | 当前采用值 | 原因 |
|------|------------|------|
| project template (`permissions.defaultMode`) | `bypassPermissions` | 因为官方 documented permission modes 里还没有 `autoMode` |
| agent frontmatter (`permissionMode`) | `bypassPermissions` | 声明式设置只使用文档里已有的值 |
| teammate 执行路径 | `bypassPermissions`（当前） | 保证 shipped default 和真实 permission 继承保持一致 |
| `--auto-mode` | opt-in marker | 只在父会话使用兼容 permission mode 时才尝试 rollout |

默认命令示例：

```bash
/breezing all
/execute --breezing all
```

### Subagent `background` 字段

如果在 agent frontmatter 中加上 `background: true`，该 agent 就会始终以后台任务形式运行。
即使没有显式指定 `run_in_background: true`，只要通过 Agent tool 启动，也会自动转为后台执行。

```yaml
---
name: long-running-analyzer
background: true
---
```

在 Harness 中，这项能力可用于 `breezing` 的 Worker spawn，但当前仍由 Lead 显式控制 `run_in_background`，因此是否默认启用留到 Phase 2 之后再决定。

### Subagent `local` 记忆作用域

`memory: local` 会把内容保存在 `.claude/agent-memory-local/<name>/`，并且这个路径应加入 `.gitignore`。
它与 `project` 的差异如下：

| 作用域 | 路径 | 是否进入 VCS | 适用场景 |
|--------|------|----------------|---------|
| `user` | `~/.claude/agent-memory/<name>/` | 不进入 | 跨项目共享的个人学习 |
| `project` | `.claude/agent-memory/<name>/` | 可共享 | 团队共享的项目知识 |
| `local` | `.claude/agent-memory-local/<name>/` | 不推荐提交 | 个人专用、敏感度更高的学习内容 |

在 Harness 中，Worker 和 Reviewer 目前都使用 `memory: project`。
`local` 更适合记录个人调试模式，但由于我们优先强调团队共享，因此当前仍保持现有配置。

### Agent Teams 实验开关

Agent Teams 作为实验性能力，通过 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` 环境变量启用。
也可以在 settings.json 中设置：

```json
{
  "env": {
    "CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS": "1"
  }
}
```

由于 Harness 的 `breezing` 技能本身依赖 Agent Teams，
因此在 setup 流程中增加了一个检查步骤，用来确认这个环境变量已被正确设置。

### Desktop Scheduled Tasks

Desktop 应用中的 Scheduled Tasks 会保存到 `~/.claude/scheduled-tasks/<task-name>/SKILL.md`。
通过 YAML frontmatter 定义 `name` 与 `description`，正文部分则填写 prompt。

调度设置（频率、时间、工作目录）通过 Desktop 应用 UI 管理。
适合用来定期执行 `/harness-work` 或 `/harness-review` 之类的流程。

### `/agents` 命令

这是一个用于交互式管理 agent 的界面，支持以下操作：
- 列出全部可用 agent（built-in、user、project、plugin）
- 通过向导或 Claude 自动生成来创建新 agent
- 编辑已有 agent 的设置与工具访问范围
- 删除自定义 agent

如果只想在 CLI 中非交互地列出 agent，可使用：`claude agents`

### `--agents` CLI 标志

可在启动会话时以 JSON 的形式传入 agent 定义。这是一种不会写入磁盘的临时配置：

```bash
claude --agents '{
  "quick-reviewer": {
    "description": "Quick code review",
    "prompt": "Review for critical issues only",
    "tools": ["Read", "Grep", "Glob"],
    "model": "haiku"
  }
}'
```

这对 CI/CD 流程里临时注入 agent 配置非常有用。

### `ExitWorktree` 工具 (v2.1.72)

CC 2.1.72 增加了 `ExitWorktree` 工具，用于从 `EnterWorktree` 创建的 worktree 会话中程序化退出。
过去只能在 worktree 会话结束时通过提示手动选择；现在 agent 在实现完成后也能自动离开 worktree。

Harness 中的使用方式：
- `breezing` 的 Worker 在 `isolation: worktree` 下完成工作后，可用 `ExitWorktree` 明确关闭 worktree
- 这提高了 worktree 清理的确定性，也能与“无变更时自动删除”的现有行为结合使用

### Effort levels 简化 (v2.1.72)

CC 2.1.72 将 effort 等级简化为 `low/medium/high` 三档。
`max` 被移除，显示符号统一为 `○ ◐ ●`，并支持通过 `/effort auto` 恢复默认值（medium）。

Harness 侧的影响：
- 通过 `ultrathink` 注入 high effort 的机制仍然可用（无需调整）
- `harness-work` 的评分逻辑不需要修改，因为 `ultrathink -> high effort` 的映射仍保留
- 文档中原本提到 `max` 的地方应统一改写为 `high`

### Agent tool `model` 参数恢复 (v2.1.72)

CC 2.1.72 恢复了 Agent tool 的 `model` 参数。现在可以在单次调用中指定模型来启动子代理。
这意味着除了 agent 定义本身的 `model` 字段外，spawn 时也能临时覆盖模型。

Harness 中的潜在用法：
- 对轻量任务（如文档更新、格式修复）用 `model: "haiku"` 来节省成本
- 对安全评审或架构变更使用 `model: "opus"` 来拉高质量
- 目前 Worker / Reviewer 仍固定为 `model: sonnet`。由 Lead 按任务特性动态切模型，计划留到 Phase 2 以后评估

### `/plan` description 参数 (v2.1.72)

CC 2.1.72 让 `/plan` 命令支持可选的 description 参数。
例如 `/plan fix the auth bug` 这样就能带着描述直接进入规划模式。

Harness 中的用法：
- 可作为 `harness-plan` 技能 `create` 子命令的补充入口
- 也适合在用户只想快速进入 plan mode 时，作为更轻量的快捷方式推荐

### 并行工具调用修复 (v2.1.72)

CC 2.1.72 修复了并行调用工具时的一个关键 bug。
此前，只要 Read、WebFetch、Glob 中任一调用失败，其它并行中的 sibling 调用也会被一并取消。
修复后，只有 Bash 错误仍会级联，其他工具失败会被独立处理。

对 Harness 的影响：
- `breezing` 和 `harness-work` 在并行执行文件读取与 Web 搜索时更稳定
- 解决了“不存在文件的 Read 会把其他正常 Read 一起取消”的问题
- 提升了 Worker 在探索阶段的可靠性

### Worktree isolation 修复 (v2.1.72)

CC 2.1.72 修复了两个与 worktree isolation 相关的问题：

1. **Task resume 的 cwd 恢复**：带 `resume` 参数恢复的任务现在能正确恢复到 worktree 工作目录
2. **Background 通知中的 worktreePath**：后台任务的完成通知中现在会带上 `worktreePath` 字段

对 Harness 的影响：
- 提升了 `breezing` 中 Worker 使用 `isolation: worktree` 时，Lead 回收结果的可靠性
- 通过 `run_in_background: true` 启动的 Worker，其完成通知里现在可以直接取到 worktree 路径

### `/clear` 保留后台 agent (v2.1.72)

CC 2.1.72 调整了 `/clear` 的行为：它现在只会停止前台任务，不再影响后台运行中的 agent 或 Bash 任务。

对 Harness 的影响：
- 即使用户在 `breezing` 团队执行过程中执行 `/clear`，后台 Worker 也能继续运行
- Lead 可以用 `/clear` 整理上下文，而不用担心正在执行的任务被中断

### Hooks 修复合集 (v2.1.72)

CC 2.1.72 修复了多项与 hooks 相关的问题：

1. **transcript_path**：`--resume` / `--fork` 会话中的 `transcript_path` 现在能被正确设置
2. **PostToolUse 阻断理由重复显示**：修复了理由消息会显示两次的问题
3. **async hooks 的 stdin**：异步 hook 现在能正确接收 stdin
4. **skill hooks 重复触发**：修复了单个事件触发两次 skill hook 的问题

对 Harness 的影响：
- `pre-tool.sh` / `post-tool.sh` 这些 guardrail hook 的触发次数现在准确为 1 次，日志更可信
- `session-memory` 在 `--resume` 会话中读取 transcript 也能正常工作

### HTML 注释隐藏 (v2.1.72)

CC 2.1.72 起，`CLAUDE.md` 文件中的 HTML 注释（`<!-- ... -->`）在自动注入时会被隐藏。
但如果用 Read 工具直接读取文件，仍然能看到这些注释。

对 Harness 的影响：
- `claude-mem` 使用的 `<!-- This section is auto-generated by claude-mem. -->` 标记在自动注入时会被隐藏
- **没有实际副作用**：这些标记只是说明性注释，activity log 表本体并不在注释中，所以不会影响展示
- 以后不应把重要说明或配置写在 HTML 注释里

### 新增 Bash auto-approval (v2.1.72)

CC 2.1.72 将以下命令加入 Bash auto-approval 允许列表：
`lsof`, `pgrep`, `tput`, `ss`, `fd`, `fdfind`

对 Harness 的影响：
- Worker 现在可以在无权限提示的情况下执行进程确认（`pgrep`）和文件搜索（`fd`）
- guardrails 中的 `pre-tool.sh` 也会继续放行这些命令（不作为阻断对象）

### Prompt cache 修复 (v2.1.72)

CC 2.1.72 修复了 SDK 中 `query()` 调用会意外关闭 prompt cache 的问题。
这最多可以带来 12 倍的输入 token 成本下降。

对 Harness 的影响：
- 在 `breezing` 或 `harness-work` 中大量 spawn 子代理时，成本会显著下降
- 对于同一会话中重复进行相似 API 调用的模式，收益尤其明显

### Output Styles (v2.1.72+)

CC 的 Output Styles 能力允许直接定制系统提示本身。
这和 `CLAUDE.md`（作为用户消息注入）或 Skills（面向特定任务）属于不同层次。

Harness 提供了 `.claude/output-styles/harness-ops.md`：
- `keep-coding-instructions: true` —— 在保留编码指令的同时优化操作流
- 结构化进度汇报格式（已完成 / 当前状态 / 下一步）
- 质量门的表格化输出
- Review 判定的结构化格式
- 升级处理（3 次规则）的标准输出格式

```bash
# 启用
/output-style harness-ops
```

### `permissionMode` in agent frontmatter (v2.1.72+)

官方文档已将 `permissionMode` 正式列为 agent frontmatter 的合法字段。

Harness 中的对应调整：
- 为 Worker / Reviewer / Scaffolder 三个 agent 全部加入 `permissionMode: bypassPermissions`
- 从而实现不依赖 spawn 时 `mode` 参数的声明式权限管理
- Auto Mode 仍作为 rollout 候选保留，当前 shipped default 继续维持 `bypassPermissions`

```yaml
# agents-v3/worker.md frontmatter
permissionMode: bypassPermissions  # 追加
```

### Agent Teams 官方最佳实践 (v2.1.72+)

Claude Code 官方单独整理了 `agent-teams.md` 文档。
Harness 也把以下内容反映进了 `agents-v3/team-composition.md`：

1. **任务粒度指南**：推荐每个 teammate 负责 5-6 个 task
2. **`teammateMode` 设置**：正式支持 `"auto"` / `"in-process"` / `"tmux"`
3. **Plan Approval 模式**：官方推荐让 Worker 进入 plan mode 的流程
4. **Quality Gate Hooks**：利用 `TeammateIdle` / `TaskCompleted` 返回 exit 2 风格反馈
5. **团队规模**：推荐 3-5 个 teammates，与 Harness 中 Worker 1-3 + Reviewer 1 的默认策略一致

### Sandboxing (`/sandbox`)

这是 Claude Code 原生集成的 OS 级沙箱能力。
在 macOS 上使用 Seatbelt，在 Linux 上使用 bubblewrap，用于限制 Bash 命令的文件系统与网络访问。

**两种模式**：
- **Auto-allow mode**：沙箱内命令自动批准；越界访问会回退到常规权限流程
- **Regular permissions mode**：即使在沙箱内，所有命令仍需批准

**Harness 中的使用策略**：
- 将它定位为 `bypassPermissions` 的**补充层**，而不是直接替代
- 给 Worker agent 的 Bash 命令再加一层 OS 级安全边界
- 通过 `sandbox.filesystem.allowWrite` 明确限制 Worker 可写路径
- 通过 `sandbox.network` 限制外部访问到可信域名，降低数据外流风险

**分阶段引入计划**：

| 阶段 | Worker 权限 | Sandbox |
|------|--------------|---------|
| 当前 | `bypassPermissions` + hook guard | 未启用 |
| 验证阶段 | `bypassPermissions` + hooks + sandbox auto-allow | 仅应用于 Worker 的 Bash |
| 稳定后 | 仅保留 sandbox auto-allow（再评估是否移除 `bypassPermissions`） | 应用于所有 Bash |

```json
// settings.json（用于验证阶段）
{
  "sandbox": {
    "enabled": true,
    "filesystem": {
      "allowWrite": ["~/.claude", "//tmp"]
    }
  }
}
```

> `@anthropic-ai/sandbox-runtime` 已作为 OSS 公开，也可用于对 MCP server 做沙箱隔离。

### `opusplan` 模型别名

这是一个混合别名：在 plan mode 下自动使用 Opus，在执行模式下自动切到 Sonnet。

**Harness 中的用法**：
- 非常适合 Breezing 的 Lead 会话：Plan 阶段（任务拆分、架构决策）使用 Opus 的推理能力，Worker spawn 之后的执行协调则用 Sonnet 降低成本
- 可通过 `claude --model opusplan` 或 `/model opusplan` 启用

**通过环境变量控制**：
```bash
# 自定义 opusplan 的内部映射
ANTHROPIC_DEFAULT_OPUS_MODEL=claude-opus-4-6    # Plan 時
ANTHROPIC_DEFAULT_SONNET_MODEL=claude-sonnet-4-6  # 実行時
```

### `CLAUDE_CODE_SUBAGENT_MODEL` 環境変数

这是一个用于统一指定子代理（Worker / Reviewer）模型的环境变量。

**Harness 中的用法**：
- 当前 Worker / Reviewer 在 agent 定义里固定为 `model: sonnet`
- 使用这个环境变量后，就能不改 agent 定义而切换模型
- 非常适合在 CI 环境中做成本控制，例如用 `CLAUDE_CODE_SUBAGENT_MODEL=haiku` 来跑测试

```bash
# 让所有子代理都用 haiku 执行（降低 CI 成本）
export CLAUDE_CODE_SUBAGENT_MODEL=claude-haiku-4-5-20251001
```

### `availableModels` 設定

这是一个用来限制用户可选模型的配置项。若通过 managed / policy settings 配置，则 `/model`、`--model`、`ANTHROPIC_MODEL` 都会受到约束。

**Harness 中的用法**：
- 适合企业环境中的模型治理，防止 Worker / Reviewer 使用不在策略内的模型
- 通过 `availableModels` + `model` 的组合，可以统一控制所有用户的模型体验

```json
// managed settings
{
  "model": "sonnet",
  "availableModels": ["sonnet", "haiku", "opusplan"]
}
```

### Checkpointing (`/rewind`)

这一能力会自动追踪会话中的文件编辑，并允许回退到任意检查点。
每个用户 prompt 都会自动创建一个 checkpoint。

**使用方式**：
- 通过 `Esc + Esc` 或 `/rewind` 打开回退菜单
- 可选项包括：恢复代码 / 恢复会话 / 同时恢复 / 从这里开始摘要

**Harness 中的用法**：
- 在 `harness-work` 的自评审阶段，如果发现问题，可以直接回滚到实现前状态
- 使用“从这里开始摘要”回收冗长调试会话占用的上下文窗口
- 与 `/compact` 不同，这里的 checkpoint 支持选择性指定压缩范围

**限制**：
- 通过 Bash 命令造成的文件修改不会被追踪（如 `rm`, `mv`, `cp`）
- 外部手动修改也不会被追踪
- 它不是 Git 的替代，而更像“会话级本地 Undo”

### Code Review (managed service)

这是运行在 Anthropic 基础设施上的多代理 PR Review 服务，目前属于面向 Teams / Enterprise 的 Research Preview。

**工作方式**：
1. 在 PR 创建或更新时自动启动
2. 多个专业代理并行分析 diff 与代码库
3. 通过验证步骤过滤误报
4. 去重并排序优先级后，以行内评论形式发布

**严重度等级**：
| 标记 | 等级 | 含义 |
|------|------|------|
| 🔴 | Normal | 需要在合并前修复的 bug |
| 🟡 | Nit | 轻微问题（不阻塞） |
| 🟣 | Pre-existing | 在本 PR 之前就存在的问题 |

**`REVIEW.md`**：放在仓库根目录的评审专用说明文件。它与 `CLAUDE.md` 分离，只在 Review 场景中生效。

**Harness 中的用法**：
- 计划为 `harness-review` 的 Code Review 场景提供 `REVIEW.md` 模板生成功能
- Harness 的 Worker 自评审与 managed Code Review 互补，可形成“本地 + 远端”的双层检查
- 平均成本约为 $15-25 / review；若使用 `on-push` 触发，需要注意 push 次数会直接增加成本

### Status Line (`/statusline`)

这是显示在 Claude Code 终端底部的可定制状态栏。
系统会把 JSON 会话数据传给 shell 脚本，再将其输出文本渲染到状态栏中。

**可用数据**：
- `model.id`, `model.display_name` — 当前模型
- `context_window.used_percentage` — 上下文使用率
- `cost.total_cost_usd` — 会话成本
- `cost.total_duration_ms` — 已运行时长
- `worktree.*` — worktree 信息
- `agent.name` — agent 名称
- `output_style.name` — 输出风格名称

**Harness 中的用法**：
- 通过 `scripts/statusline-harness.sh` 提供 Harness 专属状态栏
- 持续显示模型名、上下文使用率、会话成本、git 分支与 Harness 版本
- 用 ANSI 颜色标记上下文使用率阈值（70% 黄、90% 红）

### 1M Context Window (`sonnet[1m]`)

这是 Opus 4.6 与 Sonnet 4.6 可用的 100 万 token 上下文窗口。
当输入超过 200K token 时，会触发 long-context pricing。

**Harness 中的用法**：
- 非常适合 `harness-review` 做大规模代码库分析
- 适用于 `breezing` 中同时处理大量文件的会话
- 可通过 `/model sonnet[1m]` 启用，也可通过 `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` 禁用

### Per-model Prompt Caching Control

这是一组按模型粒度控制 prompt cache 的环境变量。

| 环境变量 | 用途 |
|---------|------|
| `DISABLE_PROMPT_CACHING` | 禁用所有模型的缓存 |
| `DISABLE_PROMPT_CACHING_HAIKU` | 仅禁用 Haiku |
| `DISABLE_PROMPT_CACHING_SONNET` | 仅禁用 Sonnet |
| `DISABLE_PROMPT_CACHING_OPUS` | 仅禁用 Opus |

**Harness 中的用法**：
- 调试时，可以有选择地关闭某个模型的缓存来观察行为
- 也适合在 Bedrock / Vertex 这类缓存实现不同的云环境中做选择性控制

### `CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING`

这是一个环境变量，用于关闭 Opus 4.6 / Sonnet 4.6 的 Adaptive Reasoning，并回退到由 `MAX_THINKING_TOKENS` 控制的固定 thinking budget。

**Harness 中的用法**：
- 适用于需要更可预测 token 成本的 CI 环境
- 它并不和 `harness-work` 的 effort 评分冲突（两者可以同时使用），但通常保留 adaptive thinking，再用 ultrathink 精细控制会更有效

### Chrome Integration (`--chrome`)

这是一个 beta 能力，可与 Claude Code 的 Chrome 扩展联动，并从终端直接执行浏览器自动化。
既可以在启动会话时传入 `--chrome`，也可以在会话中用 `/chrome` 启用。

**主要能力**：
- 实时调试：读取控制台错误并快速修正原因代码
- UI 测试：表单验证、视觉回归检查、用户流程验证
- 数据提取：从网页提取结构化数据并本地保存
- GIF 记录：把浏览器操作序列录制成 GIF

**Harness 中的用法**:
- 在 `harness-work` 中，适合用于 UI 组件实现后的自动验证
- 在 `harness-review` 中，可作为 Web 应用的视觉评审手段
- 启用 `/chrome` 后，Worker 可直接执行浏览器测试

**限制**：仅支持 Google Chrome / Microsoft Edge。Brave、Arc 等暂不支持，也不支持 WSL。

### LSP 服务器集成 (`.lsp.json`)

可通过 Plugin 集成 Language Server Protocol 服务器，从而获得实时代码诊断能力。

**可用的 LSP 插件**:
| 插件 | Language Server | 安装方式 |
|------|-----------------|---------|
| `pyright-lsp` | Pyright (Python) | `pip install pyright` |
| `typescript-lsp` | TypeScript Language Server | `npm install -g typescript-language-server typescript` |
| `rust-lsp` | rust-analyzer | 参考 rust-analyzer 官方指南 |

**提供的能力**:
- 即时诊断：编辑后立即显示错误 / 警告
- 代码导航：跳转定义、查找引用、悬停信息
- 类型信息：显示符号类型与文档

**設定例** (`.lsp.json`):
```json
{
  "typescript": {
    "command": "typescript-language-server",
    "args": ["--stdio"],
    "extensionToLanguage": {
      ".ts": "typescript",
      ".tsx": "typescriptreact"
    }
  }
}
```

### `SubagentStart`/`SubagentStop` matcher

这是在 settings.json 层按 agent type 监控子代理生命周期的 hook。
官方文档已经明确支持在 matcher 中直接指定 agent 名称。

**Harness 中的实现**:
- `SubagentStart`：分别跟踪 Worker / Reviewer / Scaffolder / Video Generator 的启动
- `SubagentStop`：分别记录每个 agent 的完成
- 在现有 `subagent-tracker` Node.js 脚本上增加了 matcher 支持

```json
"SubagentStart": [
  { "matcher": "worker", "hooks": [{ "type": "command", "command": "...subagent-tracker start" }] },
  { "matcher": "reviewer", "hooks": [{ "type": "command", "command": "...subagent-tracker start" }] }
]
```

### Agent Teams: Task Dependencies

Agent Teams 现在可以为任务设置依赖关系，依赖完成后，被 blocked 的任务会自动解除阻塞。

**工作方式**:
- 任务状态分为 `pending`、`in_progress`、`completed`
- 若存在未解决依赖，则 pending 任务不可被 claim
- 依赖一旦完成，会自动 unblock，无需手动干预
- 通过文件锁防止多个 teammate 同时 claim 同一任务

**Harness 中的用法**:
- Breezing 的 Lead 在拆分任务时显式声明依赖
- 例如确保“实现 API endpoint” → “编写测试” → “更新文档”的执行顺序

### `--teammate-mode` CLI 标志

这是一个按会话指定 Agent Teams 显示模式的标志。

```bash
claude --teammate-mode in-process  # 所有 teammate 共用一个终端
claude --teammate-mode tmux        # 每个 teammate 使用独立面板
```

它会覆盖 settings.json 中的 `teammateMode` 设置。对于 VS Code 集成终端，推荐使用 `in-process`。

### `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`

这是一个设为 `=1` 后即可禁用所有后台任务能力的环境变量。

**Harness 中的用法**:
- 适合那些出于安全策略必须限制后台执行的环境
- 注意：它也会禁用 Breezing 中后台 Worker 的 spawn

### `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`

这是一个用于调整子代理 auto-compaction 阈值的环境变量（默认 95%）。

**Harness 中的用法**:
- 设为 `50` 可更早触发压缩，从而提升长时 Worker 的稳定性
- 可防止 Breezing Worker 在读取大量文件时发生上下文溢出

### `cleanupPeriodDays` 設定

这是控制子代理 transcript 自动清理周期的配置项（默认 30 天）。
transcript 会保存在 `~/.claude/projects/{project}/{sessionId}/subagents/agent-{agentId}.jsonl`。

### `/btw` 侧问题模式

这是一个在保留当前上下文的前提下发起简短问题的命令。
回答不会写入主会话历史，因此不会额外占用上下文窗口。

**与子代理的区别**:
- `/btw`：适合当前上下文内可立即回答的问题（不访问工具）
- 子代理：适合独立调查或实现任务（可访问工具）

### Plugin CLI 命令组

这是一组用于非交互管理插件的命令，适合被脚本自动化调用。

```bash
claude plugin install <plugin> [--scope user|project|local]
claude plugin uninstall <plugin> [--scope user|project|local]
claude plugin enable <plugin> [--scope user|project|local]
claude plugin disable <plugin> [--scope user|project|local]
claude plugin update <plugin> [--scope user|project|local|managed]
```

### Remote Control 增强

现在可以通过 `/remote-control`（`/rc`）在会话内部启用 Remote Control。

**新增能力**:
- `--name "My Project"`：指定会话名称
- `--sandbox` / `--no-sandbox`：启用 / 关闭沙箱
- `--verbose`：显示详细日志
- `/mobile`：显示二维码，快速连接 iOS / Android 应用
- 自动重连：在 10 分钟内自动从网络中断中恢复
- 可通过 `/config` → “Enable Remote Control for all sessions” 长期开启

### `skills` 字段 in agent frontmatter

通过在子代理 frontmatter 中加入 `skills` 字段，可以在启动时预加载技能的全部内容。
由于父会话中的技能不会自动继承，因此这里必须显式列出。

**Harness 当前实现**:
- Worker: `skills: [harness-work, harness-review]` —— 预加载实现与自评审技能
- Reviewer: `skills: [harness-review]` —— 预加载评审技能
- Scaffolder: `skills: [harness-setup, harness-plan]` —— 预加载初始化与规划技能

> 这与 skill 的 `context: fork` 是反向关系：不是 skill 控制 agent，而是 agent 主动加载 skill。

### `modelOverrides` 设置 (v2.1.73)

这是 CC 2.1.73 新增的配置，用于把模型选择器（`/model` 菜单）中的条目映射到自定义 provider model ID。
例如可以映射到 Bedrock ARN 或 Vertex AI 的模型 ID 等平台专属标识。

**Harness 中的用法**:
- 在企业环境中，如果通过 Bedrock / Vertex 使用 Anthropic 模型，可用 `modelOverrides` 把模型显示名映射到真实 provider model ID
- Worker / Reviewer 的 `model: sonnet` 可自动解析为 provider 对应 ARN
- 配合 `availableModels`，可以统一管理整个团队的模型体验

```json
// settings.json
{
  "modelOverrides": {
    "sonnet": "arn:aws:bedrock:us-east-1::foundation-model/anthropic.claude-sonnet-4-6-20250514-v1:0",
    "opus": "arn:aws:bedrock:us-east-1::foundation-model/anthropic.claude-opus-4-6-20250610-v1:0"
  }
}
```

### `/output-style` 弃用 (v2.1.73)

CC 2.1.73 将 `/output-style` 标记为弃用，输出风格的选择被整合进 `/config` 菜单。
现有的 `/output-style harness-ops` 依然可以继续工作，但官方更推荐改走 `/config`。

**Harness 中的影响**:
- 文档里原本提到 `/output-style harness-ops` 的地方，建议更新为“通过 `/config` 选择”
- `.claude/output-styles/harness-ops.md` 本身仍然有效，配置文件位置也未变化
- 如果某些技能内部还调用 `/output-style`，应考虑逐步迁移到 `/config`

### Bedrock/Vertex 默认切到 Opus 4.6 (v2.1.73)

CC 2.1.73 将云服务提供方（Amazon Bedrock / Google Vertex AI）上的默认 Opus 模型从 4.1 升级到了 4.6。
虽然 first-party API 在 v2.1.68 时就已默认使用 Opus 4.6，但现在云端 provider 路径也统一了。

**Harness 中的影响**:
- 在 Bedrock / Vertex 环境中，Lead（使用 Opus 时）也会默认采用 medium effort
- `opusplan` 别名在 Bedrock / Vertex 环境中同样会指向 Opus 4.6
- 仍可通过 `ANTHROPIC_DEFAULT_OPUS_MODEL` 环境变量显式覆盖

### `autoMemoryDirectory` 设置 (v2.1.74)

这是 CC 2.1.74 新增的配置项，用于自定义 auto-memory 的保存目录。
它允许将默认的 `~/.claude/` 路径改成项目专属目录。

**Harness 中的用法**:
- 如果同时在多个项目中使用 Harness，可按项目隔离 auto-memory
- 在 CI 环境里，可以把记忆保存在临时目录，并在会话结束时清理
- 这一层与 Agent Memory（`memory: project`）不同；auto-memory 更偏向用户级学习

```json
// settings.json（项目级）
{
  "autoMemoryDirectory": ".claude/auto-memory"
}
```

### `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` (v2.1.74)

这是 CC 2.1.74 新增的环境变量，用于以毫秒为单位配置 `SessionEnd` hook 的超时时间。
过去它会在 1.5 秒后固定被 kill，因此较重的清理逻辑常常还没跑完就被中断。

**Harness 中的用法**:
- 当 `SessionEnd` hook 中要执行 `harness-mem` 的会话记录或 JSONL 轮转时，可以确保获得足够超时
- 推荐值是 `5000`（5 秒）；若清理逻辑更复杂，可调高到 `10000`（10 秒）

```bash
export CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS=5000
```

### Full model ID 修复 (v2.1.74)

CC 2.1.74 让 `claude-opus-4-6`、`claude-sonnet-4-6` 等完整模型 ID（以连字符分隔）能够在 agent frontmatter 和 JSON config 中被正确识别。
此前，通常只有 `opus`、`sonnet` 这类别名能稳定工作。

**Harness 中的影响**:
- 现在可以在 agent 定义的 `model` 字段里直接写完整模型 ID（例如 `model: claude-sonnet-4-6`）
- 在 `--agents` CLI flag 的 JSON 中也能使用完整模型 ID
- 当前 Harness 仍主要使用别名（`sonnet`, `opus`），因此不会立即受影响；但在 Bedrock / Vertex 环境中需要精确绑定模型时很有价值

```yaml
# agents-v3/worker.md frontmatter（完整模型 ID 示例）
model: claude-sonnet-4-6
```

### Streaming API 内存泄漏修复 (v2.1.74)

CC 2.1.74 修复了流式 API 响应缓冲区导致 RSS（Resident Set Size）无限增长的问题。
这解决了长时间流式会话中 Node.js 进程内存不断膨胀的故障。

**Harness 中的影响**:
- 提升了 `breezing` 长时间团队会话的稳定性
- 让 `harness-work` 中包含大量读写文件的长时 Worker 会话内存消耗更稳定
- 这是对 v2.1.50~v2.1.63 那轮内存泄漏修复（LSP 诊断、工具输出、文件历史等）的进一步补强
- 配合 Harness 自己的 JSONL 轮转策略（独立的内存管理措施），形成双层稳定性保障

### `--remote` / Cloud Sessions

通过 CC 的 `--remote` 标志，可以直接从终端启动云端会话。
任务会在 Anthropic 管理的隔离 VM 中执行，并可在完成后直接创建 PR。

**Harness 中的用法**:
- 把 `breezing` 中的大型任务委托到云端，节省本地资源
- 通过 `--remote` 并行启动多个任务（每个任务对应一个独立的云端会话）
- 再通过 `/teleport` 把云端结果带回本地，接上后续 `/harness-review`

```bash
# 在云端执行任务
claude --remote "Fix the authentication bug in src/auth/login.ts"

# 完成后拉回本地
/teleport
```

### `/teleport` (`/tp`)

这是一个把云端会话带回本地终端的命令。
可以通过 `/teleport` 或 `/tp` 交互式选择会话，也可以直接执行 `claude --teleport <session-id>`。

**前提条件**:
- 本地 git working directory 必须保持干净
- 必须从同一个仓库中执行
- 必须使用同一个 Claude.ai 账号完成认证

### `CLAUDE_CODE_REMOTE` 环境变量

在云端会话中会自动设置 `CLAUDE_CODE_REMOTE=true`。
Harness 的 `session-env-setup.sh` 会把它持久化为 `HARNESS_IS_REMOTE`，供其他 hook handler 判断是否应跳过本地专用逻辑。

```bash
# hook 脚本中检测云端环境的示例
if [ "$HARNESS_IS_REMOTE" = "true" ]; then
  # 在云端环境中跳过本地专用处理
  exit 0
fi
```

### `CLAUDE_ENV_FILE` 的 SessionStart 持久化

CC 的 `SessionStart` hook 支持向 `CLAUDE_ENV_FILE` 指向的文件写入 `KEY=VALUE`，
从而把环境变量传递给之后所有 Bash 命令。

Harness 的 `session-env-setup.sh` 正是借助这一机制，将 `HARNESS_VERSION`、`HARNESS_AGENT_TYPE`、`HARNESS_IS_REMOTE` 等信息扩展到整个会话中。

### Slack Integration (`@Claude`)

当你在 Slack 频道中 `@Claude` 并提到一个编码任务时，系统会自动创建一个云端会话。
这一能力默认建立在与 GitHub 仓库联动的前提之上。

**与 Harness 的关系**:
- 只要把 Harness 的 HTTP hooks（`type: "http"`）配置到 Slack Webhook URL，就能在任务完成时自动发 Slack 通知
- 即使是从 Slack 触发的云端会话，`.claude/settings.json` 中的 hook 也会照常生效，因此 Harness guardrail 同样适用

### Server-managed settings (public beta)

这是一项通过 Claude.ai 管理后台，把 Claude Code 设置统一下发给整个团队的能力，主要面向 Teams / Enterprise。

**Harness 中的用法**:
- 统一管理全团队的 `permissions.deny` 规则
- 通过服务端下发 Harness hook 设置（但首次启用时仍会弹出安全确认对话框）
- 结合 `availableModels` + `model` 控制整个团队的模型体验

### Microsoft Foundry

这是一个基于 Azure 的新云服务提供方，作为 Bedrock / Vertex 之后的第三种第三方 provider 被加入。
可以通过 `modelOverrides` 把模型映射到 Foundry 的 model ID。

### `PreCompact` hook

这是一个会在上下文压缩开始前立即触发的 hook 事件。Harness 当前已按两层方式实现：

1. **`pre-compact-save.js`**：持久化会话状态（进度、指标）
2. **agent hook**：检查是否残留 `cc:WIP` 任务，并注入警告消息

```json
"PreCompact": [
  { "hooks": [
    { "type": "command", "command": "...pre-compact-save.js" },
    { "type": "agent", "prompt": "Check Plans.md for WIP tasks...", "model": "haiku" }
  ]}
]
```

### `Notification` hook event

这是一个在 Claude Code 发出通知时触发的 hook 事件，已写入插件参考文档。
可用于把通知转发到外部监控工具或仪表盘。

### `--plugin-dir` 规格变更 (v2.1.76, breaking)

**变更点**：`--plugin-dir` 现在一次只接受一个路径。多个目录需要重复传入。

```bash
# 旧写法（已不再支持）
claude --plugin-dir path1,path2

# 新写法
claude --plugin-dir path1 --plugin-dir path2
```

**对 Harness 的影响**：在只使用 Harness 插件的常见配置下基本没有影响。
只有在同时启用多个插件时，才需要调整命令写法。

---

## Claude Code 2.1.76 新功能

### MCP Elicitation 支持

**工作概览**：这是一种允许 MCP 服务器在任务执行过程中向用户请求结构化输入的协议。
它可以通过表单字段或浏览器 URL 弹出交互式对话。

**Harness 中的用法**:
- 由于 Breezing 的后台 Worker / Reviewer 无法进行 UI 交互，Harness 会通过 `Elicitation` hook 自动跳过
- 在普通会话中则保持原样，由用户直接对话回答
- `elicitation-handler.sh` 会记录这些事件

**限制事项**:
- 后台 agent 无法直接响应 elicitation，因此必须依赖 hook 自动处理
- 前提是 MCP 服务器本身支持 elicitation

### `Elicitation`/`ElicitationResult` hook

**工作概览**：这是围绕 MCP Elicitation 前后增加的两类新 hook 事件。
其中 `Elicitation` 在响应返回给 MCP 服务器前触发，`ElicitationResult` 在返回之后触发。

**Harness 中的用法**:
- `Elicitation`：在 Breezing 会话中做自动跳过判定并记录日志
- `ElicitationResult`：记录最终结果（写入 `.claude/state/elicitation-events.jsonl`）
- 在 hooks.json 中为这两个事件都注册了处理器

**限制事项**:
- 如果在 `Elicitation` hook 中直接 block（deny），输入将无法传回 MCP 服务器
- 推荐 timeout：Elicitation 10s / ElicitationResult 5s

### `PostCompact` hook

**工作概览**：这是一个在上下文压缩完成后触发的新 hook 事件，与已存在的 `PreCompact` 成对出现。

**Harness 中的用法**:
- 在压缩后重新注入上下文（恢复 WIP 任务状态）
- 将事件记录到 `.claude/state/compaction-events.jsonl`
- 提升长时间会话中的状态延续性
- 形成 PreCompact（保存状态）→ PostCompact（恢复状态）的对称结构

**限制事项**:
- 推荐 timeout：15s
- 如果压缩失败（例如触发 circuit breaker），PostCompact 可能不会触发

### `-n`/`--name` CLI 标志

**工作概览**：这是一个在会话启动时设置显示名称的 CLI 标志。
例如可使用 `claude -n "auth-refactor"`，让会话列表更容易识别。

**Harness 中的用法**:
- 自动为 Breezing 会话生成 `breezing-{timestamp}` 形式的名称
- 便于在会话列表中筛选与追踪
- 也便于日志分析时更快定位目标会话

**代码示例**:
```bash
claude -n "breezing-$(date +%Y%m%d-%H%M%S)"
```

### `worktree.sparsePaths` 设置

**工作概览**：在大型 monorepo 中使用 `claude --worktree` 时，可以通过 git sparse-checkout 只检出所需目录，从而显著提高 worktree 创建性能。

**Harness 中的用法**:
- 用于缩短 Breezing 并行 Worker 的启动时间（尤其是在大型仓库中）
- 可在 `.claude/settings.json` 中这样配置：
```json
{
  "worktree": {
    "sparsePaths": ["src/", "tests/", "package.json"]
  }
}
```

**限制事项**:
- 未被 sparse-checkout 检出的路径，Worker 将无法访问
- 所有存在依赖关系的目录都必须包含在 `sparsePaths` 中

### `/effort` 斜杠命令

**工作概览**：用于在会话中切换 effort 级别（`low/medium/high`）的斜杠命令。使用 `/effort auto` 可恢复默认值。

**Harness 中的用法**:
- 可与 harness-work 的多因素评分联动，按任务复杂度控制 effort
- 遇到复杂任务时，可手动切到 `/effort high`（启用 ultrathink）
- 简单任务则可用 `/effort low` 降低 token 消耗

### `--worktree` 起動高速化

**工作概览**：通过直接读取 git refs，并在远程分支已可用时跳过冗余的 `git fetch`，来缩短 `--worktree` 的启动时间。

**Harness 中的用法**:
- 自动降低 Breezing Worker 的启动开销
- 尤其适合需要同时启动大量 Worker 的场景

### 保留后台 agent 的部分结果

**工作概览**：即使后台 agent 被 kill，已产生的部分结果也会保留在会话上下文中。

**Harness 中的用法**:
- 当 Breezing Worker 因超时或手动停止而中断时，Lead 仍能接收到部分工作结果
- 可基于 Worker 的中间产物重新分配任务
- 减少“全部重做”的浪费

### stale worktree 自动清理

**工作概览**：中断的并行执行所遗留的 stale worktree 会被自动清理。

**Harness 中的用法**:
- 补充 `worktree-remove.sh` 的手动清理机制
- Breezing 会话崩溃后也能自动恢复
- 避免无意义的磁盘占用

### 自动压缩 circuit breaker

**工作概览**：当自动压缩连续失败时，会在第 3 次后停止的断路器机制被引入，用于防止无限重试带来的 token 浪费。

**Harness 中的用法**:
- 与 Harness 的“3 次规则”（CI 失败最多重试 3 次）保持一致
- 防止长时间 Breezing 会话中出现意外成本上升
- 断路器触发后，可联动 `PostToolUseFailure` hook 进行升级处理

### Deferred Tools 模式修复

**工作概览**：修复了通过 `ToolSearch` 加载的工具在压缩后丢失输入 schema、导致数组和数值参数因类型错误而被拒绝的问题。

**Harness 中的用法**:
- 提升长时间会话中经 `ToolSearch` 调用工具的稳定性
- 让 Breezing 在压缩后仍能正常使用 MCP 工具

### `/context` 命令 (v2.1.74)

**工作概览**：分析上下文窗口的消耗情况，找出挤占上下文的工具和记忆项，并给出可执行的优化建议，例如断开不需要的 MCP 服务器、清理膨胀的记忆等。

**Harness 中的用法**:
- 定位长时间 Breezing 会话中“为什么频繁压缩”的原因
- 优化大量 hook 与 MCP 服务器并存时的上下文占用
- 在会话中直接执行 `/context` 即可立刻得到分析结果

**限制事项**:
- 仅可在交互会话中使用，不支持批处理模式
- 子 agent 内不可用

### `maxTurns` agent 安全限制

**工作概览**：这是一个用于限制子 agent 最大轮次的 frontmatter 字段。达到设定轮次后，agent 会自动停止并返回结果，是 CC 官方文档推荐的安全机制。

**Harness 中的用法**:
- Worker: `maxTurns: 100`，适合复杂实现任务，在保留足够余量的同时防止失控
- Reviewer: `maxTurns: 50`，专注只读分析，50 轮还无法完成通常就说明有问题
- Scaffolder: `maxTurns: 75`，复杂度介于脚手架构建与状态更新之间

**设计判断**:
- 达到上限后，Lead 仍可回收中间结果并继续判断
- 与 `bypassPermissions` 搭配时，可作为失控场景下的安全阀

### `Notification` hook 实现

**工作概览**：这是 Claude Code 发送通知时触发的 hook 事件，可拦截 `permission_prompt`（权限确认）、`idle_prompt`（空闲通知）、`auth_success`（认证成功）等事件。

**Harness 中的用法**:
- 用 `notification-handler.sh` 把全部通知事件记录到 `.claude/state/notification-events.jsonl`
- 追踪 Breezing 后台 Worker 触发的 `permission_prompt`，用于事后分析
- `hooks-editing.md` 自 v3.10.3 起已文档化，这次则补齐了 hooks.json 中的实际实现

**日志格式**:
```json
{"event":"notification","notification_type":"permission_prompt","session_id":"...","agent_type":"worker","timestamp":"2026-03-15T..."}
```

### Output token limits 64k/128k (v2.1.77)

CC 2.1.77 将 Opus 4.6 与 Sonnet 4.6 的默认最大输出 token 提升到 64k，并把上限扩展到了 128k。

**对 Harness 的影响**:
- 长实现代码或大规模重构的输出更不容易被截断
- Worker agent 一次输出大量文件变更时，可靠性更高
- 但 128k 输出也会提高成本，需要同步关注成本控制

### `allowRead` sandbox 設定 (v2.1.77)

现在可以先用 `sandbox.filesystem.denyRead` 大范围阻止读取，再通过 `allowRead` 对特定路径重新放行。

**Harness 中的用法**:
- 在 Reviewer agent 的沙箱中先对 `/etc/` 执行 `denyRead`，再只对特定配置文件开放 `allowRead`
- 为安全审查提供“受限读取”能力，而不是放开整个敏感目录

### PreToolUse `allow` 也会遵守 `deny` (v2.1.77)

CC 2.1.77 起，即使 PreToolUse hook 返回 `"allow"`，`settings.json` 里的 `deny` 权限规则仍会继续生效。此前 hook 的 `allow` 会覆盖全局 `deny`。

**对 Harness 的影响**:
- guardrails 的安全模型进一步加强
- 只要在 `settings.json` 中设置 `deny: ["mcp__codex__*"]`，就能无视 PreToolUse hook 的判断稳定拦截
- 相比 `.claude/rules/codex-cli-only.md` 中基于 hook 的 MCP 封锁，`settings.json` 的 `deny` 会成为更推荐的做法

### Agent `resume` → `SendMessage` (v2.1.77)

CC 2.1.77 废弃了 Agent tool 的 `resume` 参数。要恢复已停止的 agent，需要改用 `SendMessage({to: agentId})`。`SendMessage` 会自动在后台重新启动该 agent。

**对 Harness 的影响**:
- `breezing` 技能中的 Lead 与 Worker/Reviewer 通信时需要使用 `SendMessage`
- `team-composition.md` 的 Lead Phase B 已将 `SendMessage` 记录为正式通信方式

### `/branch` (旧 `/fork`) (v2.1.77)

CC 2.1.77 将 `/fork` 命令重命名为 `/branch`，但 `/fork` 仍会继续作为别名生效。

### `claude plugin validate` 強化 (v2.1.77)

CC 2.1.77 起，`claude plugin validate` 会校验技能、agent、命令的 YAML frontmatter，以及 `hooks.json` 的语法。

**Harness 中的用法**:
- 可在 CI 流水线中加入 `claude plugin validate`，尽早发现 frontmatter 错误
- 也可作为 `tests/validate-plugin.sh` 的补充校验

### `StopFailure` hook event (v2.1.78)

CC 2.1.78 新增 `StopFailure` 事件，会在会话因 API 错误（如限流 429、认证失败 401）而停止失败时触发。

**Harness 中的用法**:
- 用 `stop-failure.sh` 将错误信息写入 `.claude/state/stop-failures.jsonl`
- 用于分析 Breezing Worker 因限流导致的停止失败
- 作为一个 10 秒超时的轻量 handler 实现，无需承担恢复逻辑

### Hooks conditional `if` field (v2.1.85)

CC 2.1.85 支持在 hook 定义中加入 `if` 条件，用来更细粒度地约束“什么输入才会触发 hook”。它使用 Permission rule 语法，因此可以像 `Bash(git status*)` 这样同时指定工具名与输入模式。

**Harness 中的用法**:
- 将 `PermissionRequest` 拆成两路：`Edit|Write|MultiEdit` 始终评估，`Bash` 则先用 `if` 预筛选为安全命令候选
- 保留 `hooks/permission.sh` 本身的安全判断，同时减少不必要的 Bash permission hook 启动次数
- 把 `MultiEdit` 也纳入 matcher，补上原来只在 core guardrail 里处理的自动批准遗漏

**用户体验改进**:
- 以前：Bash 权限确认会广泛触发 hook，即使最终被放过也要付出启动成本
- 现在：只有 safe-read / test 类 Bash 才会触发 hook，在减少响应噪音与无效评估的同时保留自动批准精度

### `${CLAUDE_PLUGIN_DATA}` 変数 (v2.1.78)

CC 2.1.78 新增了 `${CLAUDE_PLUGIN_DATA}` 目录变量，可作为插件升级后仍会保留的状态存储目录。

**Harness 的潜在用法**:
- 目前仍使用 `${CLAUDE_PLUGIN_ROOT}/.claude/state/`，但这部分数据可能在插件更新时被清掉
- 长期来看，可考虑把指标、通知日志等持久数据迁移到 `${CLAUDE_PLUGIN_DATA}`
- 迁移模式示例：`STATE_DIR="${CLAUDE_PLUGIN_DATA:-${CLAUDE_PLUGIN_ROOT}/.claude/state}"`

### Agent frontmatter: `effort`/`maxTurns`/`disallowedTools` (v2.1.78)

CC 2.1.78 正式支持在插件 agent 定义的 frontmatter 中声明 `effort`、`maxTurns` 和 `disallowedTools`。

**Harness 当前状态**:
- `maxTurns`：已在 v3.10.4 中实现（Worker: 100，Reviewer: 50，Scaffolder: 75）
- `disallowedTools`：Worker 已设置为 `[Agent]`，Reviewer 已设置为 `[Write, Edit, Bash, Agent]`
- `effort`：暂未使用，后续可通过在 Worker/Reviewer 定义中加入 `effort` 字段来声明默认 thinking 级别

### `deny: ["mcp__*"]` 修正 (v2.1.78)

CC 2.1.78 修复了 `settings.json` 中 `deny` 权限规则对 MCP 服务器工具不生效的问题。

**Harness 中的用法**:
- 可把 `.claude/rules/codex-cli-only.md` 中推荐的 Codex MCP 封锁，从 hook 方案迁移到 `settings.json` 的 `deny`
- `"permissions": { "deny": ["mcp__codex__*"] }` 会是更干净的模式

### `--console` 认证标志 (v2.1.79)

CC 2.1.79 新增 `claude auth login --console` 标志，用于支持 Anthropic Console API 计费体系下的认证。

### SessionEnd hooks `/resume` 修正 (v2.1.79)

CC 2.1.79 修复了交互式 `/resume` 切换会话时 `SessionEnd` hook 不触发的问题。此前切换会话时可能导致清理逻辑漏跑。

### `PermissionDenied` hook event (v2.1.89)

CC 2.1.89 起，auto mode classifier 拒绝命令时会触发 `PermissionDenied` hook。若返回 `{retry: true}`，即可告知模型该操作允许重试。被拒绝的命令也会显示在 `/permissions` 的 Recent 标签页中。

**Harness 中的用法**:
- 新增 `permission-denied-handler.sh`，把拒绝事件以 telemetry 形式写入 `permission-denied.jsonl`
- 当 Breezing Worker 被拒绝时，通过 `systemMessage` 通知 Lead 并提示改走替代方案
- 利用 `agent_id` / `agent_type` 字段追踪“哪个 agent 因为什么被拒绝”

**用户体验改进**:
- 以前：auto mode 的拒绝只会弹通知，不会留下记录，容易反复碰到同类拒绝
- 现在：拒绝模式会被持续积累，Breezing 中 Lead 也能第一时间感知并应对

### `"defer"` permission decision (v2.1.89)

CC 2.1.89 起，PreToolUse hook 可以返回 `"defer"` 作为权限决策。在无头会话（`-p` 模式）中返回 defer 后，会话会临时暂停，并在使用 `claude -p --resume` 恢复时重新评估该 hook。

**Harness 的潜在用法**:
- 作为 Breezing Worker 遇到生产环境写入、外部服务请求等高风险操作时的安全阀
- 可在 `pre-tool.sh` 的 guardrail 中加入“defer 条件”，让 Worker 暂停后交给 Lead 判断
- 目前先做功能说明，具体 defer 规则等积累更多运营模式后再设计

### Hook output >50K disk save (v2.1.89)

CC 2.1.89 起，当 hook 输出超过 50K 字符时，不再直接注入上下文，而是改为落盘，并以“文件路径 + 预览”的形式引用。

**对 Harness 的影响**:
- 可能产生大量输出的 hook（如 `quality-pack`、`ci-status-checker`）需要按这一行为设计
- 目前 Harness hook 输出较轻，直接影响不大，但需要作为未来扩展的设计约束保留下来

### PreToolUse exit 2 JSON fix (v2.1.90)

CC 2.1.90 修复了 PreToolUse hook 在向 stdout 输出 JSON 并以 exit code 2 退出时的阻止行为。此前这一模式存在“看似 deny 但未真正拦截”的 bug。

**对 Harness 的影响**:
- `pre-tool.sh` 在 deny 时正是使用 “JSON + exit 2” 模式，因此从 v2.1.90 起 guardrail 的 deny 会更可靠
- 如果过去出现过“明明 deny 了但工具还是执行了”的情况，很可能就是这个 bug 导致的

## 相关文档

- [CLAUDE.md](../CLAUDE.md) - 开发指南（Feature Table 的摘要版）
- [CLAUDE-skill-catalog.md](./CLAUDE-skill-catalog.md) - 技能目录
- [CLAUDE-commands.md](./CLAUDE-commands.md) - 命令参考
- [ARCHITECTURE.md](./ARCHITECTURE.md) - 架构概览
