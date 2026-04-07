---
name: harness-sync
description: "同步 Plans.md 与实际实现进度。负责检测漂移、更新标记并执行回顾。用户提到以下内容时使用：harness-sync、sync-status、同步进度、我做到哪了、查看进度、哪些已经完成。支持使用 --snapshot 保存进度快照。不要用于规划、实现、评审或发布。"
description-en: "Progress sync between Plans.md and actual implementation. Detects drift, updates markers, runs retrospective. Use when user mentions: harness-sync, sync-status, sync progress, where am I, check progress, what's done. Supports --snapshot for progress snapshots. Do NOT load for: planning, implementation, review, or release."
description-zh: "同步 Plans.md 与实际实现进度。负责检测漂移、更新标记并执行回顾。用户提到以下内容时使用：harness-sync、sync-status、同步进度、我做到哪了、查看进度、哪些已经完成。支持使用 --snapshot 保存进度快照。不要用于规划、实现、评审或发布。"
description-ja: "同步 Plans.md 与实际实现进度。负责检测漂移、更新标记并执行回顾。用户提到以下内容时使用：harness-sync、sync-status、同步进度、我做到哪了、查看进度、哪些已经完成。支持使用 --snapshot 保存进度快照。不要用于规划、实现、评审或发布。"
allowed-tools: ["Read", "Edit", "Bash", "Grep", "Glob"]
argument-hint: "[--snapshot|--no-retro]"
effort: medium
---

# Harness Sync

对照 Plans.md 与实际实现状态，检测并更新差异。
这是旧 `sync-status` 与 `harness-plan sync` 子命令的独立版。

## Quick Reference

| 用户输入 | 动作 |
|------------|------|
| `harness-sync` | 同步进度 + retrospective（默认开启） |
| `harness-sync --no-retro` | 只同步进度（跳过 retrospective） |
| `harness-sync --snapshot` | 保存快照（记录当前进度时点） |
| “我现在做到哪了？” / “查看进度” | 同上 |

## 选项

| 选项 | 说明 | 默认值 |
|----------|------|----------|
| `--snapshot` | 将当前进度保存为快照 | false |
| `--no-retro` | 跳过 retrospective | false（默认执行） |

## Step 0: 校验 Plans.md

检查 Plans.md 是否存在以及格式是否正确。若有问题，则立即提示并停止。

| 状态 | 提示 |
|------|------|
| Plans.md 不存在 | `未找到 Plans.md。请先用 harness-plan create 创建。` → **停止** |
| 表头里缺少 DoD / Depends 列（v1 格式） | `Plans.md 仍是旧格式（3 列）。请用 harness-plan create 重新生成 v2（5 列）版本，现有任务会自动继承。` → **停止** |
| v2 格式（5 列） | 直接进入 Step 1 |

## Step 1: 收集现状（并行）

```bash
# Plans.md 的状态
cat Plans.md

# Git 变更状态
git status
git diff --stat HEAD~3

# 最近的提交历史
git log --oneline -10

# Agent trace（最近编辑的文件）
tail -20 .claude/state/agent-trace.jsonl 2>/dev/null | jq -r '.files[].path' | sort -u
```

## Step 1.5: 分析 Agent Trace

从 Agent Trace 中提取最近编辑历史，并与 Plans.md 中的任务进行对照：

```bash
# 最近编辑的文件列表
RECENT_FILES=$(tail -20 .claude/state/agent-trace.jsonl 2>/dev/null | \
  jq -r '.files[].path' | sort -u)

# 项目信息
PROJECT=$(tail -1 .claude/state/agent-trace.jsonl 2>/dev/null | \
  jq -r '.metadata.project')
```

**对照点**：

| 检查项 | 检测方式 |
|------------|----------|
| 编辑了 Plans.md 中未提到的文件 | Agent Trace vs 任务描述 |
| 实际编辑文件与任务描述不一致 | 预期文件 vs 实际编辑 |
| 长时间未编辑的任务 | Agent Trace 时间序列 vs WIP 时长 |

## Step 2: 检测差异

| 检查项 | 检测方式 |
|------------|----------|
| 已完成却仍是 `cc:WIP` | 提交历史 vs 标记 |
| 已开始却仍是 `cc:TODO` | 变更文件 vs 标记 |
| 标记为 `cc:完了` 却还没提交 | git status vs 标记 |

## Step 3: 提出 Plans.md 更新建议

检测到差异后，提出建议并执行：

```
Plans.md 需要更新

| Task | 当前 | 修改后 | 原因 |
|------|------|--------|------|
| XX   | cc:WIP | cc:完了 | 已提交 |
| YY   | cc:TODO | cc:WIP | 已编辑文件 |

要更新吗？（yes / no）
```

## Step 4: 输出进度摘要

```markdown
## 进度摘要

**项目**: {{project_name}}

| 状态 | 数量 |
|----------|------|
| 未开始 (`cc:TODO`) | {{count}} |
| 进行中 (`cc:WIP`) | {{count}} |
| 已完成 (`cc:完了`) | {{count}} |
| PM 已确认 (`pm:確認済`) | {{count}} |

**进度率**: {{percent}}%

### 最近编辑的文件（Agent Trace）
- {{file1}}
- {{file2}}
```

## Step 4.5: 保存快照（指定 `--snapshot` 时）

当指定 `--snapshot` 时，会把当前进度状态保存成带时间戳的快照。

### 保存位置

以 JSON 形式保存在 `.claude/state/snapshots/` 目录中：

```bash
SNAPSHOT_DIR="${PROJECT_ROOT}/.claude/state/snapshots"
mkdir -p "${SNAPSHOT_DIR}"
SNAPSHOT_FILE="${SNAPSHOT_DIR}/progress-$(date -u +%Y%m%dT%H%M%SZ).json"
```

### 快照内容

```json
{
  "timestamp": "2026-03-08T10:30:00Z",
  "phase": "Phase 26",
  "progress": {
    "total": 16,
    "todo": 5,
    "wip": 3,
    "done": 6,
    "confirmed": 2
  },
  "progress_rate": 50,
  "recent_commits": ["abc1234 feat: ...", "def5678 fix: ..."],
  "recent_files": ["skills/harness-work/SKILL.md", "..."],
  "notes": ""
}
```

### 差异对比

如果存在上一次快照，则显示差异：

```markdown
## 快照差异

| 指标 | 上次 ({{prev_time}}) | 本次 | 变化 |
|------|---------------------|------|------|
| 进度率 | {{prev}}% | {{current}}% | +{{diff}}%pt |
| 已完成任务 | {{prev_done}} | {{current_done}} | +{{diff_done}} |
| WIP 任务 | {{prev_wip}} | {{current_wip}} | {{diff_wip}} |
```

> **设计意图**：snapshot 适合用户在想“我要把现在状态存下来”时手动使用。
> 它和 breezing 中自动推送的 Progress Feed（26.2.3）是两套不同能力。

## Step 5: 提出下一步建议

```
下一步要做什么

**优先级 1**: {{任务}}
- 原因: {{已被请求 / 等待解除阻塞}}

**推荐**: harness-work, harness-review
```

## 异常检测

| 情况 | 警告 |
|------|------|
| 多个 `cc:WIP` | 有多个任务在同时进行 |
| `pm:依頼中` 未处理 | 需要优先处理 PM 的请求 |
| 漂移过大 | 任务管理已经跟不上实际进度 |
| WIP 超过 3 天未更新 | 需要确认是否已被阻塞 |

## Step 6: Retrospective（默认开启）

只要存在 1 个以上 `cc:完了` 任务，就会自动执行 retrospective。
可通过 `--no-retro` 显式跳过。

### Step R1: 收集已完成任务

```bash
# 从 Plans.md 中提取 `cc:完了` / `pm:確認済` 的任务
grep -E 'cc:完了|pm:確認済' Plans.md

# 最近的已完成提交历史
git log --oneline --since="7 days ago"

# 变更规模
git diff --stat HEAD~10
```

### Step R2: 四项回顾分析

| 项目 | 分析方法 |
|------|---------|
| **估算精度** | 根据 Plans.md 的任务描述推测应改动的文件数，再与 `git diff --stat` 的实际文件数比较 |
| **阻塞原因** | 统计带有 `blocked` 标记任务的原因模式（技术问题 / 外部依赖 / 需求不清） |
| **质量标记命中率** | 检查标了 `[feature:security]` 等标签的任务，是否真的出现对应问题 |
| **范围波动** | 比较 Plans.md 首次提交时的任务数与当前任务数（新增 / 删除数量） |

### Step R3: 输出回顾摘要

```markdown
## 回顾摘要

**期间**: {{start_date}} 〜 {{end_date}}

| 指标 | 值 |
|------|-----|
| 已完成任务 | {{count}} 件 |
| 出现阻塞 | {{blocked_count}} 件 |
| 范围波动 | +{{added}} / -{{removed}} 件 |
| 估算精度 | 预估 {{est}} 个文件 → 实际 {{actual}} 个文件 |

### 学到的内容
- {{1-2 行总结}}

### 下次可改进的点
- {{1-2 行改进行动}}
```

### Step R4: 记录到 harness-mem

把回顾结果写入 harness-mem，便于下一次执行 `create` 时复用。
记录位置：`.claude/agent-memory/` 下对应的代理记忆。

## 相关技能

- `harness-plan` — 计划创建与任务管理
- `harness-work` — 任务实现
- `harness-review` — 代码评审
