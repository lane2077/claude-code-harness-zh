---
name: harness-work
description: "Harness v3 统一执行技能（Codex 原生版）。负责执行 Plans.md 任务，覆盖从单个任务到完整并行团队运行。用户提到 实现、执行、harness-work、全部做完、breezing、团队执行、parallel 时触发。不要用于规划、评审、发布或初始化。"
description-en: "Unified execution skill for Harness v3 (Codex native). Implements Plans.md tasks from single task to full parallel team runs."
description-zh: "Harness v3 统一执行技能（Codex 原生版）。负责执行 Plans.md 中的任务，范围从单个任务到完整并行团队运行。"
description-ja: "Harness v3 统一执行技能（Codex 原生版）。负责执行 Plans.md 任务，覆盖从单个任务到完整并行团队运行。"
argument-hint: "[all] [task-number|range] [--parallel N] [--no-commit] [--breezing]"
effort: high
---

# Harness Work (v3) — Codex Native

> **这个 SKILL.md 是 Codex CLI 原生版。**
> Claude Code 版本请参考 `skills-v3/harness-work/SKILL.md`。
> 子 agent API 使用 Codex 的 `spawn_agent` / `send_input` / `wait_agent` / `close_agent`。

Harness v3 的统一执行技能。

## Quick Reference

| 用户输入 | 模式 | 行为 |
|------------|--------|------|
| `harness-work` | **solo** | 执行下一个未完成任务 |
| `harness-work all` | **sequential** | 串行执行全部未完成任务 |
| `harness-work 3` | solo | 立即执行任务 3 |
| `harness-work --parallel 3` | parallel | 用 companion `task` 做 3 路并行（Bash `&` + `wait`） |
| `harness-work --breezing` | breezing | 通过 `spawn_agent` 团队执行（仅在显式指定时） |

## Execution Mode Selection

> **重要**：在 Codex 中，只有当用户明确要求团队执行或并行工作时，才允许使用 `spawn_agent`。
> 不要仅凭任务数量就自动升级模式。

| 条件 | 模式 | 理由 |
|------|--------|------|
| 无参数 / 指定 1 个任务 | **Solo** | 直接实现最快 |
| `all` / 范围指定（无 flag） | **Sequential** | 串行处理更安全 |
| `--parallel N` | **Parallel** | 通过 companion `task` 做 Bash 并行（仅显式指定时） |
| `--breezing` | **Breezing** | 用 `spawn_agent` 做团队执行（仅显式指定时） |

### 规则

1. **显式 flag 永远覆盖默认行为**
2. **`--breezing` 与 `--parallel` 只有在显式指定时才生效**，不要按任务数量自动升级
3. `--parallel` 与 `--breezing` 互斥，不能同时指定

## 选项

| 选项 | 说明 | 默认值 |
|----------|------|----------|
| `all` | 以所有未完成任务为目标 | - |
| `N` or `N-M` | 指定任务编号 / 范围 | - |
| `--parallel N` | companion `task` Bash 並列数 | - |
| `--sequential` | 直列実行強制 | - |
| `--no-commit` | 禁止向 main 做最终提交（仅限 Solo/Sequential；Breezing/Parallel 不支持） | false |
| `--breezing` | 启用 Lead/Worker/Reviewer 团队执行 | false |
| `--no-tdd` | 跳过 TDD 阶段 | false |

## 范围对话框（无参数时）

```
harness-work
要做到哪里？
1) 下一个任务：执行 Plans.md 中下一个未完成任务 → Solo 模式
2) 全部：把剩余任务全部串行执行
3) 指定编号：输入任务编号（例如：3，5-7）
```

如果带了参数，则立即执行（跳过对话）。

## 执行模式细节

### Solo 模式

1. 读取 Plans.md，识别目标任务
   - **如果 Plans.md 不存在**：自动调用 `harness-plan create --ci`，先生成 Plans.md 再继续
   - 如果表头缺少 DoD / Depends 列：直接停止
   - **如果会话里有未写入的任务**：从最近的会话上下文提取需求，并自动以 `cc:TODO` 追加到 Plans.md
1.5. **任务背景确认**（30 秒）：
   - 根据任务“内容”和“DoD”，用 1 行推断其目标并显示
   - 如果对推断有信心：直接进入实现
   - 如果没有把握：只向用户确认 1 个问题
2. 把任务更新为 `cc:WIP`，并记录 `TASK_BASE_REF=$(git rev-parse HEAD)`
3. **TDD 阶段**（当不存在 `[skip:tdd]` 且测试框架存在时）：
   a. 先编写测试文件（Red）
   b. 确认测试失败
4. 实现代码（Green）
5. 自动执行 `git commit`（可通过 `--no-commit` 跳过）
6. **自动评审阶段**（参见“评审循环”）— 评审 `TASK_BASE_REF..HEAD` 的差异
7. 把任务更新为 `cc:完了 [hash]`
8. 输出**富文本完成汇报**（参见“完成汇报格式”）
9. **失败时自动重规划**（仅在测试 / CI 失败时触发）

### Sequential 模式（指定 `all` 时的默认模式）

按依赖顺序，以 Solo 模式逐个处理 Plans.md 中的任务。
每完成一个任务，就更新 Plans.md，然后继续下一个任务。

### Parallel 模式（仅在显式指定 `--parallel N` 时）

用 Bash 的 `&` + `wait` 并行执行相互独立的任务。
通过官方插件的 companion `task` 执行，并用 worktree 隔离每个 Worker。

> **约束**：可能修改同一文件的任务不能并行化。
> 需要通过 `git worktree add` 为每个 Worker 隔离工作目录，并由 Lead 在评审后执行 cherry-pick。

```bash
# 为每个 Worker 隔离 worktree（注意 `-b <branch> <path>` 的顺序）
git worktree add -b worker-a-$$ /tmp/worker-a-$$
git worktree add -b worker-b-$$ /tmp/worker-b-$$

# 任务 A（先 cd 到 worktree，再调用 companion）
PROMPT_A=$(mktemp /tmp/codex-prompt-XXXXXX.md)
cat > "$PROMPT_A" << EOF
任务 A 的内容...

完成后请把以下 JSON 输出到 stdout：
{"commit": "<hash>", "files_changed": ["path1", "path2"], "summary": "..."}
EOF
(cd /tmp/worker-a-$$ && cat "$PROMPT_A" | bash "${PROJECT_ROOT}/scripts/codex-companion.sh" task --write) > /tmp/out-a-$$.json 2>>/tmp/harness-codex-$$.log &

# 任务 B（先 cd 到 worktree，再调用 companion）
PROMPT_B=$(mktemp /tmp/codex-prompt-XXXXXX.md)
cat > "$PROMPT_B" << EOF
任务 B 的内容...

完成后请把以下 JSON 输出到 stdout：
{"commit": "<hash>", "files_changed": ["path1", "path2"], "summary": "..."}
EOF
(cd /tmp/worker-b-$$ && cat "$PROMPT_B" | bash "${PROJECT_ROOT}/scripts/codex-companion.sh" task --write) > /tmp/out-b-$$.json 2>>/tmp/harness-codex-$$.log &

wait
rm -f "$PROMPT_A" "$PROMPT_B"

# Lead 从各 Worker 输出的 JSON 中提取 commit hash，并逐个评审 → cherry-pick
# ... 评审与 cherry-pick 处理 ...

# 删除 worktree
git worktree remove /tmp/worker-a-$$
git worktree remove /tmp/worker-b-$$
```

### Breezing 模式（仅在显式指定 `--breezing` 时）

通过 Lead / Worker / Reviewer 角色分离来执行团队模式。
使用 Codex 的原生 subagent API。

> **`--breezing` 只在显式指定时使用**。只有当用户明确说“用团队执行”或“用 breezing”时才启用。

```
Lead (this agent)
├── Worker (spawn_agent) — 负责实现
│   每个 Worker 都在 git worktree 隔离出的工作目录中运行
└── Reviewer (companion review --base) — 负责评审
```

**Phase A: Pre-delegate（准备）**:
1. 读取 Plans.md，识别目标任务
2. 解析依赖图，决定执行顺序（依据 Depends 列）
3. 为每个任务创建对应的 git worktree
4. 用 `scripts/generate-sprint-contract.sh` 生成 `sprint-contract.json`
5. 用 `scripts/enrich-sprint-contract.sh` 补充 Reviewer 视角，并通过 `scripts/ensure-sprint-contract-ready.sh` 在未批准时中止

**Phase B: Delegate（Worker spawn → 评审 → cherry-pick）**:

对每个任务按**顺序**执行以下流程（依赖顺序）：

```
for task in execution_order:
    # B-0. 隔离工作目录
    worktree_path = "/tmp/worker-{task.number}-$$"
    branch_name = "worker-{task.number}-$$"
    git worktree add -b {branch_name} {worktree_path}
    TASK_BASE_REF = git rev-parse HEAD  # 该任务专属的 base ref

    # B-1. 生成 sprint-contract
    contract_path = bash("scripts/generate-sprint-contract.sh {task.number}")
    contract_path = bash("scripts/enrich-sprint-contract.sh {contract_path} --check \"从 reviewer 视角确认 DoD\" --approve")
    bash("scripts/ensure-sprint-contract-ready.sh {contract_path}")

    # B-2. 启动 Worker（Codex native subagent）
    Plans.md: task.status = "cc:WIP"

    worker_id = spawn_agent({
        message: "请在工作目录 {worktree_path} 中执行。\n\n任务: {task.内容}\nDoD: {task.DoD}\ncontract_path: {contract_path}\n\n请完成实现，并在结束后执行 git commit。\n\n完成时请返回以下 JSON:\n{\"commit\": \"<hash>\", \"files_changed\": [\"path1\"], \"summary\": \"...\"}",
        fork_context: true
    })
    wait_agent({ ids: [worker_id] })
    # 从 Worker 输出中取得 commit hash、files_changed、summary

    # B-3. Lead 执行评审（companion review --base TASK_BASE_REF）
    # 只评审该任务独有的 diff（以 TASK_BASE_REF 为起点）
    # 使用官方插件的结构化评审
    verdict = companion_review(TASK_BASE_REF)  # static review（详见“评审循环”）
    profile = jq(contract_path, ".review.reviewer_profile")
    browser_mode = jq(contract_path, ".review.browser_mode // \"scripted\"")
    review_input = "review-output.json"
    if profile == "runtime":
        # 在 worktree 内执行 runtime checks（针对 Worker 成果，而非 Lead 当前 cwd）
        review_input = bash("cd {worktree_path} && scripts/run-contract-review-checks.sh {contract_path}")
        runtime_verdict = jq(review_input, ".verdict")
        if runtime_verdict == "REQUEST_CHANGES":
            verdict = "REQUEST_CHANGES"
        elif runtime_verdict == "DOWNGRADE_TO_STATIC":
            # 没有 runtime 校验命令 → 回退到 static review 结果
            review_input = "review-output.json"
    if profile == "browser":
        # browser artifact 只是 PENDING_BROWSER scaffold，后续由 reviewer agent 真正执行 browser 检查。
        # review-result 中仍写 static review 的 verdict，而不是 PENDING_BROWSER。
        browser_artifact = bash("scripts/generate-browser-review-artifact.sh {contract_path}")
        # review_input 继续保持为 static review
    # 确认 review_input 中没有残留 DOWNGRADE_TO_STATIC
    if review_input != "review-output.json" and jq(review_input, ".verdict") == "DOWNGRADE_TO_STATIC":
        review_input = "review-output.json"
    bash("scripts/write-review-result.sh {review_input} {commit_hash}")

    # B-4. 修复循环（当 verdict 为 REQUEST_CHANGES 时，最多 3 次）
    review_count = 0
    while verdict == "REQUEST_CHANGES" and review_count < 3:
        # Worker 已完成但尚未 close，因此可以直接用 send_input 下达修复指令
        send_input({
            id: worker_id,
            message: "问题列表: {issues}\n请修复后执行 git commit --amend，并重新输出 JSON。"
        })
        wait_agent({ ids: [worker_id] })
        # 重新评审（以 TASK_BASE_REF 为起点的差异）
        diff_text = git("-C", worktree_path, "diff", TASK_BASE_REF, "HEAD")
        verdict = codex_exec_review(diff_text)
        review_count++

    close_agent({ id: worker_id })

    # B-5. 处理结果
    if verdict == "APPROVE":
        # 将 worktree 中的 commit cherry-pick 到 main
        commit_hash = git("-C", worktree_path, "rev-parse", "HEAD")
        git cherry-pick --no-commit {commit_hash}
        git commit -m "{task.内容}"
        Plans.md: task.status = "cc:完了 [{short_hash}]"
    else:
        → 升级给用户（Plans.md 保持 cc:WIP）
        # 跳过 B-5 之后的步骤，并停止后续任务

    # B-6. 清理 Worktree
    git worktree remove {worktree_path}
    git branch -D {branch_name}

    # B-7. Progress feed
    print("📊 Progress: Task {completed}/{total} 完成 — {task.内容}")
```

**Phase C: Post-delegate（整合与汇报）**:
1. 汇总所有任务的 commit log
2. 输出**富文本完成汇报**
3. 最终确认 Plans.md（所有任务是否都已变成 `cc:完了`）

## CI 失败时的处理

1. 查看日志并定位错误
2. 实施修复
3. 如果同一原因连续失败 3 次，则停止自动修复循环
4. 汇总失败日志、尝试过的修复和剩余问题，并升级处理

## 失败任务自动再建工单

如果任务完成后测试 / CI 失败，则自动生成修复任务草案，并在获得批准后写回 Plans.md。

| 条件 | 动作 |
|------|----------|
| `cc:完了` 后测试失败 | 提示修复任务草案，并等待批准 |
| CI 失败（未满 3 次） | 直接执行修复 |
| CI 失败（第 3 次） | 提示修复任务草案 + 升级处理 |

## 评审循环

这是在实现完成后自动执行的质量验证阶段。
会统一应用于**所有模式**（Solo / Sequential / Parallel / Breezing）。

### 执行评审（通过官方 companion 插件）

使用官方插件 `codex-plugin-cc` 的 companion review。
通过结构化输出（遵循 `review-output.schema.json`）获取 verdict。

> **差异起点**：使用每个任务独有的 `TASK_BASE_REF`（开始该任务时的 HEAD）。
> 评审对象不是累计差异，而是该任务本身的改动。

```bash
# 在任务开始时记录 base ref（在更新 cc:WIP 前执行）
TASK_BASE_REF=$(git rev-parse HEAD)

# ... 実装完了後 ...

# 执行官方插件的结构化评审
bash scripts/codex-companion.sh review --base "${TASK_BASE_REF}"
REVIEW_EXIT=$?
```

**verdict 映射**（官方插件 → Harness 形式）：

| 官方插件 | Harness | 对 verdict 的影响 |
|---|---|---|
| `approve` | `APPROVE` | - |
| `needs-attention` | `REQUEST_CHANGES` | - |
| `findings[].severity: critical` | `critical_issues[]` | 只要 1 条就 → REQUEST_CHANGES |
| `findings[].severity: high` | `major_issues[]` | 只要 1 条就 → REQUEST_CHANGES |
| `findings[].severity: medium/low` | `recommendations[]` | 不影响 verdict |

根据 companion review 输出判断 verdict：
- `verdict` 为 `approve` → `APPROVE`
- `verdict` 为 `needs-attention` → `REQUEST_CHANGES`
- `findings` 中存在 `critical` / `high` severity → `REQUEST_CHANGES`

### APPROVE / REQUEST_CHANGES 判定标准

| 严重度 | 定义 | 对 verdict 的影响 |
|--------|------|-----------------|
| **critical** | 安全漏洞、数据丢失风险、可能导致生产故障 | 只要 1 条就 → REQUEST_CHANGES |
| **major** | 破坏现有功能、与规格明显冲突、测试不通过 | 只要 1 条就 → REQUEST_CHANGES |
| **minor** | 命名改进、注释不足、风格不统一 | 不影响 verdict |
| **recommendation** | 最佳实践建议、未来改进建议 | 不影响 verdict |

> **重要**：如果只有 minor / recommendation，必须返回 **APPROVE**。

### 修复循环（当 verdict 为 REQUEST_CHANGES 时）

```
review_count = 0
MAX_REVIEWS = 3

while verdict == "REQUEST_CHANGES" and review_count < MAX_REVIEWS:
    1. 解析评审意见（只处理 critical / major）
    2. 针对每条意见完成修复
    3. git commit --amend
    4. 再次执行 companion review（以 TASK_BASE_REF 为起点）
    review_count++

if review_count >= MAX_REVIEWS and verdict != "APPROVE":
    → 升级给用户
    → 显示“已经修复 3 次，但仍残留以下 critical / major 问题”+ 问题列表
    → 等待用户决定（继续 / 中断）
```

### 在 Breezing 模式中的适用方式

1. Worker 在 worktree 中实现并提交 → 用 `wait_agent` 等待完成
2. Lead 用 companion review 执行评审（以 TASK_BASE_REF 为起点）
3. 如果是 REQUEST_CHANGES → 用 `send_input` 给 Worker 发修复指令 → Worker 执行 amend
4. 修复后重新评审（最多 3 次）
5. 用 `close_agent` 结束 Worker
6. 若为 APPROVE → Lead cherry-pick 到 main → 把 Plans.md 更新为 `cc:完了 [{hash}]`

### Worker 输出契约

必须在 Worker prompt 中明确要求：完成时返回以下 JSON：

```json
{
  "commit": "a1b2c3d",
  "files_changed": ["src/foo.ts", "tests/foo.test.ts"],
  "summary": "为 foo 模块添加 bar 功能"
}
```

Lead 会解析这段 JSON，拿到 commit hash 和文件列表。
如果 Worker 没有返回 JSON，则回退到 `git log --oneline -1` 获取最近一次 commit。

## 完成汇报格式

任务完成时自动输出的可视化摘要。

### Solo 模板

```
┌─────────────────────────────────────────────┐
│  ✓ Task {N} 完成: {任务名}                      │
├─────────────────────────────────────────────┤
│  ■ 做了什么                                   │
│    • {变更内容 1}                              │
│    • {变更内容 2}                              │
│  ■ 会带来什么变化                              │
│    Before: {旧行为}                            │
│    After:  {新行为}                            │
│  ■ 变更文件 ({N} files)                        │
│    {文件路径 1}                                │
│  ■ 剩余任务                                    │
│    Plans.md 中还有 {M} 个未完成任务             │
│  commit: {hash} | review: {APPROVE}           │
└─────────────────────────────────────────────┘
```

### Breezing 模板

```
┌─────────────────────────────────────────────┐
│  ✓ Breezing 完成: {N}/{M} 个任务             │
├─────────────────────────────────────────────┤
│  1. ✓ {任务名 1}              [{hash1}]      │
│  2. ✓ {任务名 2}              [{hash2}]      │
│  ■ 整体变更                                   │
│    {N} files changed, {A} insertions(+),     │
│    {D} deletions(-)                          │
│  ■ 剩余任务                                    │
│    Plans.md 中还有 {K} 个未完成任务             │
└─────────────────────────────────────────────┘
```

## 与 Claude Code 版的差异

| 项目 | Claude Code 版 | Codex 原生版（本文件） |
|------|---------------|-------------------------------|
| Worker spawn | `Agent(subagent_type="worker")` | `spawn_agent({message, fork_context})` |
| 等待完成 | `Agent` 返回值 | `wait_agent({ids: [id]})` |
| 修复指示 | `SendMessage(to: agentId)` | `send_input({id, message})` |
| 结束 Worker | 自动（Agent tool 返回值） | 用 `close_agent({id})` 显式结束 |
| Worktree 隔离 | `isolation="worktree"` 自动管理 | 手动执行 `git worktree add` |
| 权限 | `bypassPermissions` | companion `task --write` / `spawn_agent`: 继承会话权限 |
| 评审 | Codex exec → Reviewer agent fallback | companion `review --base`（结构化输出） |
| verdict 获取 | 解析 Agent 响应 | 使用 companion review 的 verdict 字段（approve/needs-attention） |
| 模式自动升级 | 按任务数自动判定 | 仅依赖显式 flag（不会自动升级） |
| Effort 制御 | `ultrathink` + `/effort` | `model_reasoning_effort` in config.toml |
| Auto-Refinement | `/simplify` | 无 |

## 相关技能

- `harness-plan` — 规划要执行的任务
- `harness-sync` — 同步实现状态与 Plans.md
- `harness-review` — 评审实现结果
- `harness-release` — 版本升级与发布
