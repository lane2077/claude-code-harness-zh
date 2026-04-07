---
name: breezing
description: "团队执行模式（Codex 原生版）— 作为 harness-work 的团队协作别名。用户提到 breezing、团队执行、全部做完 时触发。"
description-en: "Team execution mode (Codex native) — backward-compatible alias for harness-work with team orchestration using Codex native subagent API."
description-zh: "团队执行模式（Codex 原生版）。作为带团队编排的 harness-work 兼容别名使用，底层采用 Codex 原生 subagent API。"
description-ja: "团队执行模式（Codex 原生版）— 作为 harness-work 的团队协作别名。用户提到 breezing、团队执行、全部做完 时触发。"
argument-hint: "[all|N-M|--max-workers N|--no-discuss]"
user-invocable: true
effort: high
---

# Breezing — Team Execution Mode (Codex Native)

> **这个 SKILL.md 是 Codex CLI 原生版。**
> Claude Code 版本请参考 `skills-v3/breezing/SKILL.md`。
> 子 agent API 使用 Codex 的 `spawn_agent` / `send_input` / `wait_agent` / `close_agent`。

**向后兼容别名**：会以团队执行模式运行 `harness-work --breezing`。

## Quick Reference

```bash
breezing                        # 先确认范围再执行
breezing all                    # 跑完 Plans.md 中全部任务
breezing 3-6                    # 跑完任务 3 到 6
breezing --max-workers 2 all     # 把独立任务的同时 spawn 上限设为 2
breezing --no-discuss all       # 跳过规划讨论，直接跑完所有任务
```

## Options

| Option | Description | Default |
|--------|-------------|---------|
| `all` | 以所有未完成任务为目标 | - |
| `N` or `N-M` | 指定任务编号 / 范围 | - |
| `--max-workers N` | 独立任务的同时 spawn 数上限（breezing 专属选项） | 1（串行） |
| `--no-commit` | 不支持（Breezing 必须依赖 Worker 临时 commit 和 Lead cherry-pick） | - |
| `--no-discuss` | 跳过规划讨论 | false |

## Execution

**这个技能会委托给 `harness-work --breezing` 执行。** 请按以下设置运行：

1. **把参数传给 `harness-work --breezing`**（`--max-workers N` 作为 breezing 专属选项解释，和 `harness-work` 的 `--parallel` 不是一回事）
2. **强制启用团队执行模式** — Lead → Worker spawn → companion review Reviewer 三方分离
3. **Lead 只负责 delegate** — 不直接写代码

### 与 `harness-work` 的区别

| 特征 | `harness-work` | `breezing`（本技能） |
|------|-----------------|------------------------|
| 默认模式 | Solo / Sequential | **Breezing（团队执行）** |
| 并行手段 | companion `task` Bash 并行 | **通过 `spawn_agent` 委派子 agent** |
| Lead 角色 | 协调 + 实现 | **delegate（只负责协调）** |
| 评审 | Lead 自评 | **companion review 独立评审** |
| 默认范围 | 下一个任务 | **全部** |

### Team Composition（Codex Native）

| Role | 执行方式 | 权限 | 职责 |
|------|---------|------|------|
| Lead | (self) | 继承当前会话权限 | 协调、指挥、分配任务、cherry-pick |
| Worker ×N | `spawn_agent({message, fork_context})` | 继承当前会话权限 | 实现（通过 git worktree 隔离） |
| Reviewer | companion `review --base` | read-only | 独立评审 |

## Flow Summary

```
breezing [scope] [--max-workers N] [--no-discuss]
    │
    ↓ Load harness-work --breezing
    │
Phase 0: Planning Discussion（`--no-discuss` 时跳过）
Phase A: Pre-delegate（团队初始化 + 准备 worktree）
Phase B: Delegate（Worker 实现 + companion review 评审）
Phase C: Post-delegate（整体验证 + 更新 Plans.md + commit）
```

### Phase 0: Planning Discussion（结构化 3 问检查）

在执行全部任务前，用下面 3 个问题确认计划是否健康。
指定 `--no-discuss` 时会全部跳过。

**Q1. 范围确认**:
> “将执行 {{N}} 个任务，这个范围合适吗？”

**Q2. 依赖关系确认**（仅当 Plans.md 有 Depends 列时）:
> “任务 {{X}} 依赖 {{Y}}。当前执行顺序正确吗？”

**Q3. 风险标记**（仅当存在 `[needs-spike]` 任务时）:
> “任务 {{Z}} 带有 [needs-spike] 标记。要先做 spike 吗？”

### Phase A: Pre-delegate

1. 读取 Plans.md，确定目标任务
2. 解析依赖图，决定执行顺序
3. 为每个任务创建 git worktree

### Phase B: Delegate（Codex Native Subagent Orchestration）

```
for task in execution_order:
    # B-0. 隔离工作目录
    worktree_path = "/tmp/worker-{task.number}-$$"
    branch_name = "worker-{task.number}-$$"
    git worktree add -b {branch_name} {worktree_path}
    TASK_BASE_REF = git rev-parse HEAD

    # B-1. 生成 sprint-contract
    contract_path = bash("scripts/generate-sprint-contract.sh {task.number}")
    contract_path = bash("scripts/enrich-sprint-contract.sh {contract_path} --check \"从 reviewer 视角确认 DoD\" --approve")
    bash("scripts/ensure-sprint-contract-ready.sh {contract_path}")

    # B-2. 启动 Worker
    Plans.md: task.status = "cc:WIP"

    worker_id = spawn_agent({
        message: "请在工作目录 {worktree_path} 中执行。\n\n任务: {task.内容}\nDoD: {task.DoD}\ncontract_path: {contract_path}\n\n请完成实现，并在结束后执行 git commit。\n\n完成时请返回以下 JSON:\n{\"commit\": \"<hash>\", \"files_changed\": [...], \"summary\": \"...\"}",
        fork_context: true
    })
    wait_agent({ ids: [worker_id] })

    # B-3. Lead 执行评审（以 TASK_BASE_REF 为起点）
    # 使用官方插件 companion review（参见 harness-work 中的“评审循环”）:
    #   bash scripts/codex-companion.sh review --base {TASK_BASE_REF}
    #   → verdict 映射: approve→APPROVE, needs-attention→REQUEST_CHANGES
    VERDICT = review_task(worktree_path, TASK_BASE_REF)  # static review（参见 harness-work）
    PROFILE = jq(contract_path, ".review.reviewer_profile")
    BROWSER_MODE = jq(contract_path, ".review.browser_mode // \"scripted\"")
    REVIEW_INPUT = "review-output.json"
    if PROFILE == "runtime":
        # 在 worktree 内执行 runtime checks
        REVIEW_INPUT = bash("cd {worktree_path} && scripts/run-contract-review-checks.sh {contract_path}")
        RUNTIME_VERDICT = jq(REVIEW_INPUT, ".verdict")
        if RUNTIME_VERDICT == "REQUEST_CHANGES":
            VERDICT = "REQUEST_CHANGES"
        elif RUNTIME_VERDICT == "DOWNGRADE_TO_STATIC":
            REVIEW_INPUT = "review-output.json"  # 回退到 static review
    if PROFILE == "browser":
        # browser artifact 只是 PENDING_BROWSER scaffold，后续由 reviewer agent 执行。
        BROWSER_ARTIFACT = bash("scripts/generate-browser-review-artifact.sh {contract_path}")
        # REVIEW_INPUT 继续保持为 static review
    if REVIEW_INPUT != "review-output.json" and jq(REVIEW_INPUT, ".verdict") == "DOWNGRADE_TO_STATIC":
        REVIEW_INPUT = "review-output.json"
    bash("scripts/write-review-result.sh {REVIEW_INPUT} {commit_hash}")

    # B-4. 修复循环（当 verdict 为 REQUEST_CHANGES 时，最多 3 次）
    review_count = 0
    while VERDICT == "REQUEST_CHANGES" and review_count < 3:
        send_input({
            id: worker_id,
            message: "问题列表: {issues}\n请修复后执行 git commit --amend，并重新输出 JSON。"
        })
        wait_agent({ ids: [worker_id] })
        VERDICT = review_task(worktree_path, TASK_BASE_REF)
        review_count++

    # B-5. 结束 Worker
    close_agent({ id: worker_id })

    # B-6. 处理结果
    if VERDICT == "APPROVE":
        commit_hash = git("-C", worktree_path, "rev-parse", "HEAD")
        git cherry-pick --no-commit {commit_hash}
        git commit -m "{task.内容}"
        Plans.md: task.status = "cc:完了 [{short_hash}]"
    else:
        → 升级给用户处理（Plans.md 保持 cc:WIP）
        → 后续任务也一并停止

    # B-7. 清理 Worktree
    git worktree remove {worktree_path}
    git branch -D {branch_name}

    # B-8. Progress feed
    print("📊 Progress: Task {completed}/{total} 完成 — {task.内容}")
```

### 独立任务并行 spawn（指定 `--max-workers N` 时）

当存在多个互不依赖的任务时，可以用 `--max-workers N` 控制同时 spawn 的数量：

> **`wait_agent` 的语义**: `wait_agent({ids: [a, b]})` 只会返回最先完成的那一个，不会等待全部完成。
> 因此如果要等所有 Worker，都需要在循环里逐个调用 `wait_agent`。

```
# 并行 spawn 独立任务 A、B（各自 worktree 已隔离）
worker_a = spawn_agent({ message: "工作目录: /tmp/worker-a-$$ ...", fork_context: true })
worker_b = spawn_agent({ message: "工作目录: /tmp/worker-b-$$ ...", fork_context: true })

# 分别等待每个 Worker 完成 → 评审 → cherry-pick（串行）
# 由于 wait_agent 只返回第一个完成的 Worker，其他 Worker 仍会继续运行
for worker_id in [worker_a, worker_b]:
    wait_agent({ ids: [worker_id] })    # 等待这个 Worker 完成
    VERDICT = review_task(worktree_path, TASK_BASE_REF)  # harness-work 参照
    # 修复循环（如有需要）...
    close_agent({ id: worker_id })
    if VERDICT == "APPROVE":
        cherry-pick → Plans.md 更新
```

> **约束**: 只有 Depends 为 `-` 的独立任务才能并行化。
> 评审 → cherry-pick 必须串行执行，因为对 main 的写入会发生冲突。

### Worker 输出契约

必须在 Worker prompt 中明确要求：完成时返回以下 JSON：

```json
{
  "commit": "a1b2c3d",
  "files_changed": ["src/foo.ts", "tests/foo.test.ts"],
  "summary": "为 foo 模块添加 bar 功能"
}
```

Lead 会解析这个 JSON，取得 commit hash 和文件列表。

### Progress Feed（Phase B 中的进度通知）

```
📊 Progress: Task 1/5 完成 — "为 harness-work 增加失败再建工单"
📊 Progress: Task 2/5 完成 — "为 harness-sync 增加 --snapshot"
```

### 完成汇报（Phase C）

全部任务完成后，Lead 按以下步骤生成富文本完成汇报：

1. 用 `git log --oneline {session_base_ref}..HEAD` 收集全部 cherry-pick commit
2. 用 `git diff --stat {session_base_ref}..HEAD` 获取整体改动规模
3. 提取 Plans.md 中剩余任务
4. 按 Breezing 模板输出

## 与 Claude Code 版的差异

| 项目 | Claude Code 版 | Codex 原生版（本文件） |
|------|---------------|-------------------------------|
| Worker spawn | `Agent(subagent_type="worker", isolation="worktree")` | `spawn_agent({message, fork_context})` + `git worktree add` |
| 等待完成 | `Agent` 返回值 | `wait_agent({ids: [id]})` |
| 修复指示 | `SendMessage(to: agentId, message: "...")` | `send_input({id, message})` |
| 结束 Worker | 自动 | `close_agent({id})` |
| 评审 | Codex exec → Reviewer agent fallback | companion `review --base`（结构化输出） |
| 权限 | `bypassPermissions` + hooks | companion `task --write` / `spawn_agent`: 继承会话权限 |
| Agent Teams | `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` 环境变量 | Codex native（标准功能） |
| Worktree | `isolation="worktree"` 自动管理 | `git worktree add/remove` 手动管理 |
| 模式升级 | 任务 4 件以上自动升级 | 仅在显式指定 `--breezing` 时启用 |

## Related Skills

- `harness-work` — 从单个任务到团队执行的主体技能
- `harness-sync` — 进度同步
- `harness-review` — 代码评审
