# CLAUDE.md - Claude Harness Development Guide

This file provides guidance for Claude Code when working in this repository.

## Project Overview

**Claude harness** is a plugin for autonomous operation of Claude Code in a "Plan → Work → Review" workflow.

**Special note**: This project is self-referential — it uses the harness itself to improve the harness.

## Claude Code 2.1.79+ Feature Utilization Guide

Harness makes full use of new features introduced in Claude Code 2.1.79.

| Feature | Skill | Purpose |
|---------|-------|---------|
| **Agent Memory (memory frontmatter)** | task-worker, code-reviewer | Persistent learning |
| **TeammateIdle/TaskCompleted Hook** | breezing | Automated team monitoring |
| **Skill budget scaling** | All skills | Auto-adjusts to 2% of context window |
| **Fast mode (Opus 4.6)** | All skills | High-speed output mode |
| **Worktree isolation** | breezing, parallel-workflows | Safe parallel writes to the same file |
| **`/simplify` Auto-Refinement** | work | Automatic code simplification after implementation |
| **HTTP hooks (v2.1.63)** | hooks | 提供 JSON POST 模板；配置 `HARNESS_WEBHOOK_URL` 后可启用实际用例 |
| **Effort levels + ultrathink (v2.1.68)** | harness-work | Multi-factor scoring injects ultrathink for complex tasks |
| **Agent hooks (v2.1.68)** | hooks | LLM-based code quality guard (type: "agent") |
| **`${CLAUDE_SKILL_DIR}` variable (v2.1.69)** | all skills | Stable skill-local reference path resolution |
| **InstructionsLoaded hook (v2.1.69)** | hooks | Pre-session instruction load tracking and environment checks |
| **`agent_id` / `agent_type` fields (v2.1.69)** | hooks, breezing | Robust teammate identity and role-aware guarding |
| **`{"continue": false}` teammate response (v2.1.69)** | breezing | Stop team loop when all tasks are completed or stop is requested |
| **`/reload-plugins` (v2.1.69)** | all skills | Immediate reflection after skill/hook edits without restarting |
| **`includeGitInstructions: false` (v2.1.69)** | breezing, work | Reduce prompt token overhead for git-instruction-light tasks |
| **`git-subdir` plugin source (v2.1.69)** | setup, release | Support plugin source managed from repository subdirectories |
| **Sonnet 4.5 → 4.6 auto-migration** | all skills | Legacy Sonnet references migrate to 4.6 behavior automatically |
| **WorktreeCreate/Remove hook (v2.1.50)** | breezing | Worktree lifecycle auto-setup and cleanup |
| **Auto Mode (RP Phase 1)** | breezing, work | CC 原生功能；Harness 侧目前只跟踪 PermissionDenied，尚未实现自主决策逻辑 |
| **Per-agent hooks (v2.1.69+)** | agents-v3/ | Worker PreToolUse guard + Reviewer Stop log in agent frontmatter |
| **Agent `isolation: worktree` (v2.1.50+)** | agents-v3/worker | Auto worktree isolation for parallel writes with shared Agent Memory |
| **`/loop` + Cron scheduling (v2.1.71)** | breezing, harness-work | Periodic task monitoring with `/loop 5m /sync-status` |
| **PostToolUseFailure hook (v2.1.70)** | hooks | Auto-escalation after 3 consecutive failures |
| **Background Agent output fix (v2.1.71)** | breezing | Safe background agent usage with output path in completion notification |
| **Compaction image retention (v2.1.70)** | all skills | Images preserved during context compaction |
| **Subagent `background` field (v2.1.71+)** | breezing | Always-background agent execution via frontmatter |
| **Subagent `local` memory scope (v2.1.71+)** | agents-v3/ | Non-VCS agent memory in `.claude/agent-memory-local/` |
| **Agent Teams experimental flag (v2.1.71+)** | breezing | `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` env var for official Agent Teams |
| **`/agents` command (v2.1.71+)** | setup, troubleshoot | Interactive agent management UI (create/edit/delete) |
| **Desktop Scheduled Tasks (v2.1.71+)** | harness-work | CC 原生功能；Harness 侧没有默认配置（但可使用 CronCreate 工具） |
| **`--agents` CLI flag (v2.1.71+)** | breezing, CI | Session-level JSON agent definitions without disk persistence |
| **`ExitWorktree` tool (v2.1.72)** | breezing, work | Programmatic worktree exit for agent workflows |
| **Effort levels simplified (v2.1.72)** | harness-work | 持久化级别简化为 `low/medium/high`（`○ ◐ ●`）；`max` 保留为 Opus 4.6 会话级选项 |
| **Agent tool `model` param restored (v2.1.72)** | breezing | Per-invocation model overrides re-enabled |
| **`/plan` description argument (v2.1.72)** | harness-plan | `/plan fix the auth bug` enters plan mode with context |
| **Parallel tool call fix (v2.1.72)** | breezing, work | Failed Read/WebFetch/Glob no longer cancel sibling calls |
| **Worktree isolation fixes (v2.1.72)** | breezing | Task resume cwd restore + background notification worktreePath |
| **`/clear` preserves background agents (v2.1.72)** | breezing | `/clear` only kills foreground tasks; background agents survive |
| **Hooks fixes (v2.1.72)** | hooks | transcript_path fix, skill hooks double-fire fix, async stdin fix |
| **HTML comments hidden in CLAUDE.md (v2.1.72)** | all | `<!-- -->` hidden from auto-injection; visible via Read tool |
| **Sandboxing (`/sandbox`)** | breezing, work | OS-level filesystem/network isolation complementing bypassPermissions |
| **`opusplan` model alias** | breezing | Auto-switches Opus (plan) ↔ Sonnet (execute) for Lead sessions |
| **`CLAUDE_CODE_SUBAGENT_MODEL` env var** | breezing, work | Centralized subagent model control for Worker/Reviewer |
| **Checkpointing (`/rewind`)** | work | Session state tracking, rewind, and selective summarization |
| **Code Review (managed, RP)** | harness-review | Multi-agent PR review with `REVIEW.md` guidance. Teams/Enterprise |
| **Status Line (`/statusline`)** | all skills | Custom shell-script status bar for context/cost/git monitoring |
| **1M Context (`sonnet[1m]`)** | harness-review, breezing | 1M token context window for large codebase analysis |
| **Chrome Integration (`--chrome`, beta)** | harness-work, harness-review | Browser automation for UI testing, console debugging, data extraction |
| **`modelOverrides` setting (v2.1.73)** | setup, breezing | Map model picker entries to custom provider model IDs (Bedrock ARNs, etc.) |
| **`/output-style` deprecated (v2.1.73)** | all skills | Use `/config` instead; output style selection moved to config menu |
| **Bedrock/Vertex Opus 4.6 default (v2.1.73)** | breezing | Default Opus on cloud providers updated from 4.1 to 4.6 |
| **`autoMemoryDirectory` setting (v2.1.74)** | session-memory, setup | Custom auto-memory storage path for project-specific memory isolation |
| **`CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` (v2.1.74)** | hooks | Configurable SessionEnd hooks timeout (was fixed 1.5s kill) |
| **Full model ID fix (v2.1.74)** | agents-v3/, breezing | `claude-opus-4-6` etc. now recognized in agent frontmatter and JSON config |
| **Streaming API memory leak fix (v2.1.74)** | breezing, work | Unbounded RSS growth in streaming response buffers fixed |
| **LSP server integration (`.lsp.json`)** | setup | CC 原生功能；Harness 侧没有提供 `.lsp.json` 默认配置 |
| **`SubagentStart`/`SubagentStop` matcher** | breezing, hooks | Agent type-specific lifecycle monitoring with matcher filtering |
| **Agent Teams: Task Dependencies** | breezing | Auto-unblocking dependent tasks with file-lock claiming |
| **`--teammate-mode` CLI flag** | breezing | Per-session display mode override (`in-process`/`tmux`) |
| **`skills` field in agent frontmatter** | agents-v3/ | Preload skill content into subagent context at startup |
| **`--remote` / Cloud Sessions** | breezing, harness-work | Terminal-to-cloud async task execution with `/teleport` retrieval |
| **`CLAUDE_ENV_FILE` SessionStart persistence** | hooks | Persist env vars from SessionStart hooks to subsequent Bash commands |
| **`PreCompact` hook** | hooks | Pre-compaction state save + WIP task warning (implemented) |
| **Slack Integration (`@Claude`)** | — | 未来功能（面向 Teams / Enterprise）；Harness 侧尚未实现 |
| **Analytics Dashboard** | — | 规划中（尚未实现）；PR attribution、metrics、leaderboard 后续支持 |
| **OpenTelemetry Monitoring** | hooks, breezing | 当前输出自定义 JSONL trace；仅在配置 `OTEL_EXPORTER_OTLP_ENDPOINT` 时计划支持 OTel 格式转换 |
| **`/security-review` command** | harness-review | Analyze pending changes for security vulnerabilities (injection, auth, data exposure) |
| **`/insights` command** | session-memory | Session analysis report: project areas, interaction patterns, friction points |
| **`/stats` command** | session | Daily usage visualization, session history, streaks, model preferences |
| **Prompt Suggestions** | all skills | Git-history-based context-aware autocomplete; Tab to accept, Enter to submit |
| **PR Review Status footer** | breezing, harness-review | Clickable PR link with color-coded review status (green/yellow/red/gray/purple) |
| **`CLAUDE_CODE_TASK_LIST_ID` env var** | breezing | Named task list sharing across sessions: `CLAUDE_CODE_TASK_LIST_ID=my-project claude` |
| **`fastModePerSessionOptIn` setting** | setup, breezing | Admin control: fast mode resets each session, users must `/fast` to re-enable |
| **1M Context Window (`opus[1m]`) (v2.1.75)** | breezing, harness-review | Opus 4.6 的 1M 上下文窗口；Max / Team / Enterprise 下会自动升级 |
| **Memory file timestamps (v2.1.75)** | session-memory, memory | 为记忆文件记录最后更新时间，支持基于新鲜度做判断 |
| **Async hook suppression (v2.1.75)** | breezing, hooks | 默认隐藏异步 hook 完成消息，可通过 `--verbose` 显示 |
| **`/effort max` session-only (v2.1.75+)** | harness-work, harness-plan | Opus 4.6 专用最深推理模式；只在当前会话启用，不持久化 |
| **MCP Elicitation support (v2.1.76)** | hooks, breezing | 支持来自 MCP server 的结构化输入请求；Breezing 下会自动跳过 |
| **`Elicitation`/`ElicitationResult` hooks (v2.1.76)** | hooks | 在 MCP elicitation 前后进行拦截和日志记录 |
| **`PostCompact` hook (v2.1.76)** | hooks, breezing | 在压缩完成后重新注入上下文，与 PreCompact 成对使用 |
| **`-n`/`--name` CLI flag (v2.1.76)** | breezing | 支持设置会话显示名，方便在会话列表中区分 |
| **`worktree.sparsePaths` setting (v2.1.76)** | breezing, setup | 支持 monorepo 下的 worktree sparse-checkout，加快并行 worker 启动 |
| **`/effort` slash command (v2.1.76)** | harness-work | 支持在会话中切换 effort 级别（low/medium/high） |
| **`--worktree` startup speedup (v2.1.76)** | breezing | 直接读取 git refs，跳过冗余 fetch |
| **Background agent partial-result retention (v2.1.76)** | breezing | 即使被 kill，也会把部分结果保留在上下文中 |
| **Automatic stale worktree cleanup (v2.1.76)** | breezing | 自动删除被中断的并行执行 worktree |
| **Autocompaction circuit breaker (v2.1.76)** | all skills | 连续失败 3 次后自动停止，避免无限重试 |
| **`--plugin-dir` spec change (v2.1.76, breaking)** | setup | 多个目录需重复传入 `--plugin-dir` |
| **Deferred Tools schema fix (v2.1.76)** | all skills | 保证压缩后 ToolSearch 的 schema 仍然可用 |
| **`/context` command (v2.1.74)** | all skills | 可视化上下文消耗并给出优化建议，减少长会话膨胀 |
| **`maxTurns` agent safety limit** | agents-v3/ | Worker: 100，Reviewer: 50，Scaffolder: 75，用于防止失控 |
| **`Notification` hook implementation** | hooks | 记录通知事件（如 permission_prompt、idle_prompt），提升 Breezing 可观测性 |
| **Output token limits 64k/128k (v2.1.77)** | all skills | Opus 4.6 / Sonnet 4.6 默认输出 64k，上限 128k token |
| **`allowRead` sandbox setting (v2.1.77)** | harness-review | 允许在 `denyRead` 范围内重新放行特定路径读取 |
| **PreToolUse `allow` respects `deny` (v2.1.77)** | guardrails | hook 的 `allow` 不再覆盖 settings.json 中的 `deny` 规则，安全性更强 |
| **Agent `resume` -> `SendMessage` (v2.1.77)** | breezing | 废弃 Agent tool 的 `resume` 参数，改用 `SendMessage({to: agentId})` |
| **`/branch` (was `/fork`) (v2.1.77)** | session | `/fork` 更名为 `/branch`，但旧别名仍然可用 |
| **`claude plugin validate` enhanced (v2.1.77)** | setup | 增强 frontmatter 与 hooks.json 的语法校验 |
| **`--resume` 45% faster (v2.1.77)** | session | fork-heavy 场景下的会话恢复最高提速 45%，并减少 100-150MB 内存 |
| **Stale worktree race fix (v2.1.77)** | breezing | 修复活跃 agent 的 worktree 被误删的竞争条件 |
| **`StopFailure` hook event (v2.1.78)** | hooks | 捕获 API 错误（限流、认证失败等）导致的会话停止失败 |
| **`${CLAUDE_PLUGIN_DATA}` variable (v2.1.78)** | hooks, setup | 提供在插件更新后仍能持久保存的数据目录变量 |
| **Agent `effort`/`maxTurns`/`disallowedTools` frontmatter (v2.1.78)** | agents-v3/ | 允许在插件 agent 定义中声明式配置 effort、turn limit 与禁用工具 |
| **`deny: ["mcp__*"]` permission fix (v2.1.78)** | setup | 修复 settings.json 中 deny 规则对 MCP 工具的拦截 |
| **`ANTHROPIC_CUSTOM_MODEL_OPTION` env var (v2.1.78)** | setup | 为 `/model` 选择器添加自定义模型条目 |
| **`--worktree` skills/hooks loading fix (v2.1.78)** | breezing | 修复使用 worktree 标志时 skills / hooks 无法正常加载的问题 |
| **Large session truncation fix (v2.1.78)** | session | 修复 `cc log` / `--resume` 在超大 session 下的截断问题 |
| **`--console` auth flag (v2.1.79)** | setup | 用于 Anthropic Console API 计费认证的 `claude auth login --console` |
| **Turn duration toggle (v2.1.79)** | all skills | 通过 `/config` 切换是否显示每回合执行时长 |
| **`CLAUDE_CODE_PLUGIN_SEED_DIR` multiple dirs (v2.1.79)** | setup | 支持用平台分隔符指定多个 seed 目录 |
| **SessionEnd hooks fix in `/resume` (v2.1.79)** | hooks | 修复交互式 `/resume` 切换时 SessionEnd hook 不触发的问题 |
| **18MB startup memory reduction (v2.1.79)** | all skills | 启动时内存占用减少约 18MB |
| **Hooks conditional `if` field (v2.1.85)** | hooks, guardrails | 将 `PermissionRequest` 限定为安全 Bash 与编辑类操作，减少无意义 hook 触发 |
| **`TaskCreated` hook blocking (v2.1.84)** | hooks | 使 hook 在 `TaskCreate` 时同步阻塞触发，便于 runtime-reactive 跟踪 |
| **Rules `paths:` YAML list (v2.1.84)** | setup | 让规则定义中的 `paths:` 支持 YAML 列表，便于管理多个 glob |
| **MCP tool description cap 2KB (v2.1.84)** | all skills | 防止 OpenAPI 生成的超大 MCP schema 挤占上下文 |
| **`PermissionDenied` hook event (v2.1.89)** | hooks, breezing | 跟踪 auto mode 拒绝事件并通知 Breezing Lead；支持 `{retry:true}` 引导重试 |
| **`"defer"` permission decision (v2.1.89)** | hooks, breezing | 允许头less session 暂停后由 Lead 判断，再通过 resume 重评 |
| **Hook output >50K disk save (v2.1.89)** | hooks | 将大输出 hook 从直接注入上下文改为落盘 + 预览 |
| **Hooks `if` compound command fix (v2.1.89)** | hooks | 修复 `ls && git push` 这类复合命令无法正确匹配 `if` 条件的问题 |
| **Autocompact thrash loop fix (v2.1.89)** | all skills | 连续 3 次 compact 后又立刻再填充时自动停止，避免 thrash |
| **Nested CLAUDE.md re-injection fix (v2.1.89)** | all skills | 修复长会话中 CLAUDE.md 被重复注入的问题 |
| **PreToolUse exit 2 JSON fix (v2.1.90)** | hooks, guardrails | 修复 JSON stdout + exit 2 的拦截行为，让 pre-tool.sh deny 更可靠 |
| **PostToolUse format-on-save fix (v2.1.90)** | hooks | 修复 hook 写回文件后导致 Edit/Write 失败的问题 |
| **`--resume` prompt-cache miss fix (v2.1.90)** | session | 修复 v2.1.69 之后的回归问题：resume 时 prompt cache miss |
| **SSE/transcript performance (v2.1.90)** | all skills | 将 SSE frame 处理从 O(n²) 优化到 O(n)，并提升 transcript 写入性能 |

Full details: [docs/CLAUDE-feature-table.md](docs/CLAUDE-feature-table.md)

## Development Rules

### Commit Messages

Follow [Conventional Commits](https://www.conventionalcommits.org/): `feat:` / `fix:` / `docs:` / `refactor:` / `test:` / `chore:`

### Version Management

Keep `VERSION` and `.claude-plugin/plugin.json` in sync.
Normal feature/docs PRs must leave both files unchanged and record changes under `CHANGELOG.md`'s `[Unreleased]` section.
Use `./scripts/sync-version.sh bump` only when cutting a release.

### CHANGELOG

Details: [.claude/rules/changelog.md](.claude/rules/changelog.md) (Keep a Changelog format; include Before/After tables for major changes)

### Language

All responses should be in **Simplified Chinese** by default. Japanese remains only for backward compatibility surfaces.

### Code Style

- Use clear and descriptive names
- Add comments for complex logic
- Keep commands/agents/skills single-responsibility

## Repository Structure

`.claude-plugin/` Plugin manifest / `agents/` Sub-agents / `skills/` Skills / `hooks/` Hooks / `scripts/` Shell scripts / `docs/` Documentation / `tests/` Validation

## Using Skills (Important)

**Before starting work:** If a relevant skill exists, launch it with the Skill tool first.

> For heavy tasks, skills spawn sub-agents from `agents/` in parallel via the Task tool.

### Top Skill Categories (Top 5)

| Category | Purpose | Trigger Examples |
|---------|---------|-----------------|
| work | Task implementation (auto-scope detection, --codex support) | "implement", "do it all", "/work" |
| breezing | Full auto-run with Agent Teams (--codex support) | "run with team", "breezing" |
| harness-review | Code review, quality checks | "review", "security", "performance" |
| setup | Setup integration hub (init, harness-mem, Codex CLI, etc.) | "setup", "initialize", "harness-mem", "codex-setup" |
| memory | SSOT management, memory search, SSOT promotion | "SSOT", "decisions.md", "memory search", "claude-mem" |

Full category list and hierarchy: [docs/CLAUDE-skill-catalog.md](docs/CLAUDE-skill-catalog.md)

## Development Flow

0. **When editing skills/hooks**: run `/reload-plugins` to refresh runtime cache immediately
1. **Plan**: Use `/plan-with-agent` to add tasks to Plans.md
2. **Implement**: `/work` (Claude implements) or `/breezing` (team full-run). Both support `--codex`
3. **Review**: Runs automatically (manual: `/harness-review`)
4. **Validate**: Run `./tests/validate-plugin.sh` for structural validation

## Testing

```bash
./tests/validate-plugin.sh          # Validate plugin structure
./scripts/ci/check-consistency.sh   # Consistency check
```

Details: [docs/CLAUDE-commands.md](docs/CLAUDE-commands.md)

## Notes

- **Watch for self-reference**: Running `/work` on this plugin means editing its own code
- **Hooks run automatically**: PreToolUse/PostToolUse guards are active
- **VERSION sync**: Leave version files untouched in normal PRs; update them only for releases

## Key Commands (for development)

| Command | Purpose |
|---------|---------|
| `/plan-with-agent` | Add improvement tasks to Plans.md |
| `/work` | Implement tasks (auto-scope detection, --codex support) |
| `/breezing` | Full team parallel run with Agent Teams (--codex support) |
| `/harness-review` | Review changes |
| `/validate` | Validate plugin |
| `/remember` | Record learnings |

Details & handoff: [docs/CLAUDE-commands.md](docs/CLAUDE-commands.md)

## SSOT (Single Source of Truth)

- `.claude/memory/decisions.md` - Decisions (Why)
- `.claude/memory/patterns.md` - Reusable patterns (How)

## Test Tampering Prevention

> **Absolutely prohibited**: Tampering with tests to fake "success"

Details: [.claude/rules/test-quality.md](.claude/rules/test-quality.md) / [.claude/rules/implementation-quality.md](.claude/rules/implementation-quality.md)
