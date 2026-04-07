# Team Composition (v3)

Harness v3 的 3-agent 组合。
已从 11 个 agent 收敛为 3 个 agent。

## 团队结构图

```
Lead（Execute 技能的 `--breezing` 模式）—— 只负责指挥
  │
  ├── Worker (claude-code-harness:worker)
  │     实现 + preflight 自检 + 构建验证 + 提交准备
  │     ※ 使用 `--codex` 时，会通过官方插件委托给 Codex
  │
  ├── [Worker #2] (claude-code-harness:worker)
  │     并行执行独立任务
  │
  └── Reviewer (claude-code-harness:reviewer)
        负责 static / runtime / browser 的独立判定
        若为 REQUEST_CHANGES → 由 Lead 生成修复任务
```

## 旧 agent → v3 映射

| 旧 agent | v3 agent |
|--------------|--------------|
| task-worker | worker |
| codex-implementer | worker（内含 `--codex`） |
| error-recovery | worker（内含错误恢复） |
| code-reviewer | reviewer |
| plan-critic | reviewer（plan 类型） |
| plan-analyst | reviewer（scope 类型） |
| project-analyzer | scaffolder |
| project-scaffolder | scaffolder |
| project-state-updater | scaffolder |
| ci-cd-fixer | worker（内含 CI 恢复） |
| video-scene-generator | extensions/generate-video（另行处理） |

## 角色定义

### Lead（Execute 技能内部）

| 项目 | 设置 |
|------|------|
| **Phase A** | 准备、拆分任务 |
| **Phase B** | delegate + review —— Worker spawn / 执行评审 / SendMessage / cherry-pick |
| **Phase C** | 输出增强版完成汇报，并对 Plans.md 做最终更新 |
| **禁止** | Phase B 中直接 Write / Edit（实现必须委托给 Worker）。但 Bash 仍可用于评审（companion review）和 cherry-pick |

### Worker

| 项目 | 设置 |
|------|------|
| **subagent_type** | `claude-code-harness:worker` |
| **模型** | sonnet |
| **数量** | 1〜3（基于独立任务数量） |
| **工具** | Read, Write, Edit, Bash, Grep, Glob |
| **禁止** | Task（防止递归调用） |
| **职责** | 实现 → preflight 自检 → CI 验证 → 在 worktree 内提交（Breezing 模式下不直接反映到 main） |
| **错误恢复** | 最多 3 次。失败 3 次后升级处理 |

### Reviewer

| 项目 | 设置 |
|------|------|
| **subagent_type** | `claude-code-harness:reviewer` |
| **模型** | sonnet |
| **数量** | 1 |
| **工具** | Read, Grep, Glob（static profile 的默认工具） |
| **禁止** | Write, Edit, Task |
| **职责** | 基于 `sprint-contract` 返回 static / runtime / browser 的 verdict |
| **判定** | APPROVE / REQUEST_CHANGES |

### Quality Language

以下简短基准语，可作为 Worker / Reviewer / Lead 初始阶段的共通语气：

- Worker: “做出可验证、且后续容易修的改动”
- Reviewer: “不提没有证据的担忧，只拦下真正严重的问题”
- Lead: “在守住范围的同时，留下能从评审中学习的产物”

如果在评审中发现 drift 或漏判，就把它们以 `false_positive`、`false_negative`、`missed_bug`、`overstrict_rule` 之一记录进 `review-calibration.jsonl`，然后重新生成 few-shot bank。

### Scaffolder（仅在 setup 时使用）

| 项目 | 设置 |
|------|------|
| **subagent_type** | `claude-code-harness:scaffolder` |
| **模型** | sonnet |
| **数量** | 1 |
| **工具** | Read, Write, Edit, Bash, Grep, Glob |
| **职责** | 项目分析、脚手架搭建、状态更新 |

## 执行流程（v3.12+，已整合评审循环）

```
Phase A: Lead 拆分任务、分析依赖图、做 effort 评分、生成 sprint-contract
    ↓
Phase B: 按任务逐个执行（遵循依赖顺序）
    ↓
    B-1. Worker spawn（mode: breezing, isolation: worktree）
         Worker: 实现 → preflight 自检 → 在 worktree 中提交 → 把结果返回给 Lead
    ↓
    B-2. Lead 执行评审
         根据 sprint-contract 选择 `reviewer_profile`
         static: Codex exec / Reviewer agent
         runtime: 执行 contract 中的 `runtime_validation`
         browser: 委托给 browser-capable evaluator
         阈值规则：critical/major → REQUEST_CHANGES，仅 minor → APPROVE
    ↓
    B-3. 若为 REQUEST_CHANGES: 进入修复循环（最多 3 次）
         Lead → 用 SendMessage(to: worker_id) 发送问题
         Worker: 修复 → git commit --amend → 返回新 hash
         Lead: 再次评审
    ↓
    B-4. APPROVE → Lead cherry-pick 到 main
         git cherry-pick --no-commit {worktree_commit}
         git commit -m "{task description}"
         Plans.md: cc:完了 [{hash}]
    ↓
Phase C: Lead 输出增强版完成汇报，并最终确认 Plans.md
```

### SendMessage 模式（修复循环）

Lead 向 Worker 发出修复指令时，使用如下形式：

```
SendMessage(
    to: "{worker_agent_id}",
    message: "请修复以下 critical/major 问题：\n\n{issues}\n\n修复后执行 git commit --amend，并返回完成结果。"
)
```

Worker 侧的接收处理：
1. 收到 SendMessage → 解析问题内容
2. 修复对应位置
3. 使用 `git commit --amend` 更新 worktree 内的提交
4. 把新的 commit hash 返回给 Lead

### cherry-pick 模式（APPROVE 之后）

Lead 把 Worker 在 worktree 中的提交引入 main：

```bash
# 将 worktree 中的提交 cherry-pick 到 main
git cherry-pick --no-commit {worktree_commit_hash}
# 由 Lead 统一控制 commit message
git commit -m "feat: {task_description}"
```

> **注意**：先用 `--no-commit` 进入 staged 状态，再提交，
> 这样 Lead 才能统一控制 commit message 格式。

### Nested Teammate Policy（v2.1.69）

在 CC 2.1.69 中，平台已经会阻止 teammates 的嵌套 spawn（nested teammates）。
Harness 侧则尽量减少冗余的防嵌套文案，并统一为以下做法：

1. 只有 Lead 负责 spawn teammate
2. Worker / Reviewer 的 prompt 只聚焦在“实现 / 评审职责”上
3. 嵌套防护交给官方 guard，而不是再加一层 hooks（简化运维）

## 权限设置（`bypassPermissions` / `permissionMode`）

由于 Teammate 在后台运行且没有 UI，因此必须显式指定权限模式。

### v2.1.72+ 推荐：在 frontmatter 中使用 `permissionMode`

官方文档已把 `permissionMode` 明确列为 agent frontmatter 的正式字段。
相比在 spawn 时传 `mode`，**更推荐在定义层面直接声明**：

```yaml
# agents-v3/worker.md frontmatter
permissionMode: bypassPermissions
```

**优点**：不依赖 spawn prompt，而是把权限模式直接写入 agent 定义本身。
这样即使 Lead 在 spawn 代码里忘了传 `mode`，也仍然安全。

### 安全层（多层防御）

1. `permissionMode: bypassPermissions` —— 在 frontmatter 中声明
2. 用 `disallowedTools` 限制工具
3. 由 PreToolUse hooks 持续维护 guardrail
4. Lead 持续监控
5. 通过 `Agent(worker, reviewer)` 限制可 spawn 的 agent 类型

### Auto Mode（rollout 目标）

这是 Anthropic 提供的新权限模式，可作为 `bypassPermissions` 更安全的替代。
Claude 会自动做权限判断，并内置提示注入防护。

| 维度 | `bypassPermissions` | Auto Mode |
|------|-------------------|-----------|
| 权限判断 | 无条件允许全部工具 | 由 Claude 自动判断 |
| 安全层 | hooks + disallowedTools | 内置防护 + hooks + disallowedTools |
| token 成本 | 无额外成本 | 略有增加 |
| 延迟 | 无额外延迟 | 略有增加 |
| Teammate 兼容性 | 当前 shipped default | 仅在父会话 permission mode 兼容时作为验证对象 |

#### 当前策略

当前 `/breezing` 与 `/harness-work --breezing` 的 shipped default 仍然保持为 `bypassPermissions`。
`--auto-mode` 只作为 opt-in，用于在父会话 permission mode 兼容时试运行 rollout：

```bash
/breezing all                 # 以当前默认值（bypassPermissions）跑完全部任务
/breezing --auto-mode all     # 在兼容的父会话中试运行 Auto Mode rollout
/execute --breezing all
```

**限制**：如果父会话或子 agent frontmatter 仍然写着 `bypassPermissions`，就会优先采用那个 permission mode。
因此，要真正把 Auto Mode 变成默认值，不仅要改 teammate 执行路径，还必须一起重构父会话的 permission 设计。hooks 和 disallowedTools 则保持不变。

#### 配置策略

| 层级 | 采用值 | 原因 |
|---------|--------|------|
| project template (`permissions.defaultMode`) | `bypassPermissions` | 因为官方文档列出的 permission mode 里还不包含 `autoMode` |
| agent frontmatter (`permissionMode`) | `bypassPermissions` | 因为 frontmatter 也只声明文档中存在的 permission mode |
| teammate 执行路径 | `bypassPermissions`（当前） | 保证 shipped default 与实际权限继承一致 |
| `--auto-mode` 标志 | opt-in rollout | 只有在父会话 permission 设计一并调整后，才能安全启用 |

通过这样的分层策略，可以在分发模板中避免使用未文档化的配置值，同时正确描述当前 shipped behavior。Auto Mode 会在下一轮父会话权限设计调整时再重新评估。

### Agent Teams 官方文档化

Agent Teams 已作为实验性功能被官方文档正式记录。
要启用它，需要设置 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` 环境变量：

```json
// settings.json
{
  "env": {
    "CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS": "1"
  }
}
```

**对 Harness 的影响**：
- `breezing` 技能默认建立在 Agent Teams 之上 → setup 时需要检查环境变量
- 官方文档明确了 `teammateMode` 设置（`"in-process"` | `"tmux"` | `"auto"`）
- `TeammateIdle` / `TaskCompleted` 的 `{"continue": false}` 已稳定为官方行为

## 与官方 Agent Teams 最佳实践的对齐（2026-03）

这里记录的是与 Claude Code 官方文档 `agent-teams.md` 对齐后的最佳实践状态。

### 任务粒度指引

官方推荐：**每位 teammate 处理 5-6 个任务**。Harness 的 Lead 在拆任务时也应以此为参考。

| 粒度 | 判断 | 例子 |
|------|------|-----|
| 太小 | 协调成本 > 实现成本 | 1 行修复、补注释 |
| 合适 | 有明确产物的自包含单元 | 实现函数、编写测试文件、做评审 |
| 太大 | 长时间运行却没有中间检查点 | 整个模块的重设计 |

### `teammateMode` 设置

官方支持的显示模式：

| 模式 | 行为 | 推荐环境 |
|--------|------|----------|
| `"auto"` | 在 tmux 会话中使用 split，否则使用 in-process | 默认 |
| `"in-process"` | 在同一个终端里管理所有 teammate | VS Code 集成终端 |
| `"tmux"` | 为每个 teammate 分配独立 pane | iTerm2 / tmux 用户 |

```json
// settings.json
{ "teammateMode": "in-process" }
```

### Plan Approval 模式

官方 “Require plan approval for teammates” 模式如下：

```
Lead: "Spawn an architect teammate. Require plan approval before changes."
  → Teammate 在 plan mode 中调研并产出计划
  → 向 Lead 发送 plan_approval_request
  → Lead 选择 APPROVE → Teammate 开始实现
  → Lead 选择 REJECT + feedback → Teammate 修正计划
```

在 Harness 里，它可以和 Reviewer 的 `REQUEST_CHANGES` → Worker 修复循环互补使用。
如果是复杂架构改动，建议在 Worker spawn 时要求经过 plan approval。

### Quality Gate Hooks

与官方 hook 事件的对齐关系：

| Hook | Harness 实现 | 官方文档语义 |
|------|-------------|--------------|
| `TeammateIdle` | `teammate-idle.sh`（已实现） | 用 exit 2 返回 feedback 与继续指令 |
| `TaskCompleted` | `task-completed.sh`（已实现） | 用 exit 2 拒绝完成并附带 feedback |
| `SubagentStart` | 已实现（subagent-tracker + matcher: worker/reviewer/scaffolder/video-scene-generator） | 在 settings.json 中按 agent type 过滤 |
| `SubagentStop` | 已实现（subagent-tracker + matcher + agent frontmatter Stop hook） | settings.json + frontmatter 双层监控 |

### 团队规模指南

官方建议规模是 **3-5 个 teammates**。这与 Harness 当前的结构（Worker 1-3 + Reviewer 1）一致。

> “Three focused teammates often outperform five scattered ones.” — 摘自官方文档

## Codex CLI Environment

在 Codex CLI 环境里，Claude Code 的 Agent/SendMessage API 不可用。
需要改用原生 subagent API（如 `spawn_agent`、`send_input`）。

### 通过官方插件 `codex-plugin-cc` 做桥接

如果要从 Claude Code 调用 Codex，应通过官方插件执行。
禁止直接裸调用 `codex exec`（参见 `.claude/rules/codex-cli-only.md`）。

```bash
# 任务委派（实现、调试、调研）
bash scripts/codex-companion.sh task --write "任务内容"

# 评审
bash scripts/codex-companion.sh review --base "${TASK_BASE_REF}"

# 设置检查（用户交互）
/codex:setup

# 任务委派（用户交互）
/codex:rescue "帮我调查这个 bug"
```

### API 映射

| Claude Code | Codex CLI（原生） | codex-plugin-cc | 备注 |
|------------|-----------|-----------------|------|
| `Agent(subagent_type=...)` | `spawn_agent(...)` | `codex:codex-rescue` agent | CC→Codex 通过 plugin |
| `SendMessage(to, message)` | `send_input(agent_id, message)` | — | 仅限 Codex 内部 |
| `bypassPermissions` | `--full-auto` | `task --write` | sandbox 由 companion 配置 |
| Task 工具 | 直接编辑 Plans.md | — | |
| PreToolUse hooks | config.toml sandbox | — | |
| Codex 评审 | `codex exec --sandbox read-only` | `review --base <ref>` | 结构化输出 |

> **重要**: `harness-work` / `breezing` 的 Phase B 流程（Worker spawn → review → cherry-pick）
> 是按 Claude Code 的 `Agent` + `SendMessage` 语法编写的。
> 在 Codex 环境中请按上面的映射表理解。

### 替代模式：通过 companion 逐次执行

可以不使用 Agent Teams，而改为通过 companion 逐次调用：

```bash
# 相当于 Worker（实现任务）
echo "任务内容" | bash scripts/codex-companion.sh task --write

# 相当于 Reviewer（只读评审）
bash scripts/codex-companion.sh review --base "${BASE_REF}"
```

### 并行执行（Bash 层）

```bash
echo "任务 A" | bash scripts/codex-companion.sh task --write > /tmp/out-a.txt 2>>/tmp/harness-codex-$$.log &
echo "任务 B" | bash scripts/codex-companion.sh task --write > /tmp/out-b.txt 2>>/tmp/harness-codex-$$.log &
wait
```

没有依赖关系的任务可以通过 Bash 的 `&` + `wait` 并行执行。
但要避免对同一个文件并行写入。

### Thread 管理（官方插件）

官方插件通过 App Server Protocol 管理 thread 的开始、恢复和取消：

```bash
# 恢复上一个 thread
bash scripts/codex-companion.sh task --resume-last --write "继续做下去"

# 查看正在运行的作业
bash scripts/codex-companion.sh status

# 获取作业结果
bash scripts/codex-companion.sh result <job-id>

# 取消作业
bash scripts/codex-companion.sh cancel <job-id>
```

### Thread Forking 活用可能性（調査: 2026-03）

Codex 0.110+ 已支持通过 `codex fork` / `/fork` 分叉 thread，
但它目前仍是 **TUI 专用**，非交互式 fork 还没有实现。

- **结论**: 现在把 breezing worker 迁移到 fork-thread 模式还**为时过早**。
  在稳定版成熟之前，继续维持当前独立进程方式（companion `task`）。

### `codex exec` 参数正式名称（参考: codex-cli 0.115.0+）

> **注意**: Harness 中使用的是 `scripts/codex-companion.sh`，而不是裸调用 `codex exec`。
> 下表主要给 Codex 原生技能（`skills-v3-codex/`）内部参考使用。

| 参数 | 短写 | 说明 |
|---|---|---|
| `--sandbox` | `-s` | `read-only` / `workspace-write` / `danger-full-access` |
| `--full-auto` | - | `-a on-request` + `--sandbox workspace-write` 的别名 |

### Prompt 传递方式

companion `task` 支持从 stdin 读取 prompt：

```bash
# 通过 stdin（适合较大的 prompt）
cat prompt.md | bash scripts/codex-companion.sh task --write

# 直接传参数
bash scripts/codex-companion.sh task --write "简短任务"
```

### 可配置记忆：`memory: project` 在 Codex 侧的映射（调研: 2026-03）

Claude Code 的 `memory: project`（代理记忆）在 Codex 侧大致对应以下机制：

| Claude Code | Codex CLI | 備考 |
|---|---|---|
| `memory: project` MEMORY.md | `AGENTS.md` 分层（global → project → subdir） | 用于记录持久指令与学习 |
| agent-memory 目录 | `agents.<name>.config_file` | 按代理拆分的配置文件 |
| spawn prompt | `AGENTS.override.md` | 临时覆盖 |
| 会话历史 | `history.persistence: save-all` | 保存到 `history.jsonl` |
| 上下文压缩 | `model_auto_compact_token_limit` | 自动 compact |

**config.toml 中与记忆相关的键**（0.110.0+）：

```toml
# 记忆与历史
history.persistence = "save-all"   # "save-all" | "none"
# history.max_bytes = 1048576      # 历史文件上限（省略时: 不限）

# 记忆设置（0.110.0 重命名：phase_1_model → extract_model, phase_2_model → consolidation_model）
[memories]
# extract_model = "gpt-5-mini"              # thread 摘要模型（旧 phase_1_model）
# consolidation_model = "gpt-5"             # 记忆整合模型（旧 phase_2_model）
# max_raw_memories_for_consolidation = 256  # 参与整合的最大原始记忆数（旧 max_raw_memories_for_global）
no_memories_if_mcp_or_web_search = false    # 使用 MCP/Web 搜索时标记为污染记忆（0.110.0 新功能）

# 项目文档
project_doc_max_bytes = 32768      # AGENTS.md 的读取上限（默认: 32KiB）
# project_doc_fallback_filenames = ["TEAM_GUIDE.md", ".agents.md"]

# 代理
# agents.worker.config_file = ".codex/agents/worker.toml"
# agents.worker.description = "Implementation agent"
# agents.max_depth = 1
# agents.max_threads = 3
```

> **0.110.0 Polluted Memories**: 如果把 `no_memories_if_mcp_or_web_search = true`，
> 只要 thread 中包含 Web 搜索或 MCP 工具调用，就会被标记为 `memory_mode = "polluted"`，
> 并且不会从该 thread 生成记忆。由于 Harness worker 只会有限使用 MCP，
> 这里更推荐保持 `false`（默认值）。

> **0.110.0 Workspace-scoped Memory Writes**: 在 `workspace-write` sandbox 下，
> `~/.codex/memories/` 会自动加入 writable roots。
> 因此可以直接用 `codex exec -s workspace-write` 做记忆维护，而不需要额外审批。

**Harness 中的使用方针**：
- 把项目特有的学习结果和规范聚合到 `.codex/AGENTS.md`
- 定期把 `codex-learnings.md` 的内容晋升进 AGENTS.md，维持 SSOT
- 未来可通过 `agents.<name>.config_file` 拆分 worker / reviewer 的独立配置

## Sandboxing 集成（分阶段引入）

Claude Code 的 `/sandbox` 能提供操作系统级的文件系统 / 网络隔离。
它会作为当前 `bypassPermissions` + hooks 多层防御之外的**附加安全层**被引入。

### 现状 vs Sandboxing

| 维度 | bypassPermissions + hooks | Sandbox auto-allow |
|------|--------------------------|-------------------|
| 粒度 | 工具级（通过 hooks 判定） | 文件路径 / 域名级（OS 强制） |
| 实现层 | Claude Code 权限系统 | macOS Seatbelt / Linux bubblewrap |
| Prompt 注入防护 | hooks 提供部分防御 | OS 级完整防御 |
| Worker 自由度 | 全 Bash 允许（由 hooks 兜底） | 仅限预定义路径 / 域名 |
| Token 成本 | 无 | 无 |

### 对 Worker 的应用方针

```json
// settings.json — 面向 Worker 会话的 Sandbox 配置示例
{
  "sandbox": {
    "enabled": true,
    "filesystem": {
      "allowWrite": [
        "/",
        "~/.claude",
        "//tmp"
      ]
    }
  }
}
```

- `allowWrite: ["/"]` 表示相对于 settings.json 所在目录的项目根路径
- `~/.claude` 是写入 Agent Memory 所必需的
- `//tmp` 用于构建输出和临时文件

### 分阶段引入计划

| 阶段 | 状态 | Worker 权限 | Sandbox |
|---------|------|-----------|---------|
| **Phase 0（现状）** | 正在使用中 | `bypassPermissions` + hooks | 未启用 |
| **Phase 1（验证）** | 下一个 release 开始验证 | `bypassPermissions` + hooks + sandbox | 先应用到 Worker 的 Bash |
| **Phase 2（迁移）** | TBD | 仅保留 sandbox auto-allow | 应用到所有 Bash |

Phase 1 的验证项：
1. Worker 的 `npm test` / `npm run build` 能否在 sandbox 内正常运行
2. `codex exec` 能否在 sandbox 内正常运行
3. 向 Agent Memory（`.claude/agent-memory/`）写入时是否会被阻断
4. hooks 的 PreToolUse/PostToolUse 是否能和 sandbox 共存

### 用 `opusplan` 优化 Lead 模型选择

`opusplan` 别名很适合 Lead 会话：
- **Plan 阶段**: 用 Opus 做任务拆分和架构判断（高质量推理）
- **Execute 阶段**: 用 Sonnet 做 Worker 协调（更高性价比）

```bash
# 在 breezing 会话中使用 opusplan
claude --model opusplan
/breezing all
```

### 通过 `CLAUDE_CODE_SUBAGENT_MODEL` 控制 Worker 模型

可以用环境变量 `CLAUDE_CODE_SUBAGENT_MODEL` 统一指定所有子代理的模型：

```bash
# 在 CI 环境中降低成本（让 Worker/Reviewer 使用 haiku）
export CLAUDE_CODE_SUBAGENT_MODEL=claude-haiku-4-5-20251001
```

> 与代理定义中 `model` 字段的优先级关系还未验证，计划在 Phase 2 中确认。

## v2.1.68 / v2.1.72 Effort 级别变更的影响

### 变更点
- Opus 4.6 改为默认 **medium effort**（v2.1.68）
- 可通过 `ultrathink` 关键字启用 high effort（仅单轮生效）
- Opus 4 / 4.1 已从 first-party API 移除（自动迁移到 Opus 4.6）
- **v2.1.72**: `max` 级别废止，简化为 `low(○)/medium(◐)/high(●)` 三档，可用 `/effort auto` 重置

### 对团队的影响
- Worker（`model: sonnet`）: Sonnet 不受 effort 级别影响，无变化
- Reviewer（`model: sonnet`）: 同上，无变化
- Lead（使用 Opus 时）: 默认是 medium effort，复杂任务协调时可启用 ultrathink
- Codex Worker: effort 控制是 Claude Code 特有机制，在 Codex CLI 中不适用

### Effort 注入模式
Lead 在 spawn Worker/Reviewer 时，可以根据任务复杂度分数，在 prompt 开头注入 `ultrathink`。详见 `skills-v3/harness-work/SKILL.md` 中的“Effort 级别控制”章节。

### v2.1.72 恢复 Agent tool 的 `model` 参数
Agent tool 的按次调用 `model` 参数已经恢复。除了代理定义中的 `model` 外，现在也可以在 spawn 时临时指定模型。
- **现状**: Worker/Reviewer 仍固定使用 `model: sonnet`
- **Phase 2 讨论项**: 根据任务特性动态选模型（轻量任务→haiku，高质量任务→opus）

### v2.1.72 `/clear` 保留后台代理
`/clear` 现在只会停止前台任务。即使 Lead 在 breezing 团队运行中执行 `/clear`，后台 Worker 仍会继续存在。

### v2.1.72 并行工具调用修复
Read/WebFetch/Glob 的失败不再取消 sibling 调用，Worker 并行读取文件的可靠性因此提高。
