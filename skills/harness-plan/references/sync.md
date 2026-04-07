# sync 子命令 —— 进度同步流程

对照实际实现状态与 Plans.md，检测并更新差异。

## Step 0: 校验 Plans.md

检查 Plans.md 是否存在以及格式是否正确。若有问题，则立即提示并停止。

| 状态 | 提示 |
|------|------|
| Plans.md 不存在 | `未找到 Plans.md。请先用 /harness-plan create 创建。` → **停止** |
| 表头里缺少 DoD / Depends 列（v1 格式） | `Plans.md 仍是旧格式（3 列）。请使用 /harness-plan create 重新生成 v2（5 列）版本。已有任务会自动继承。` → **停止** |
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

# Agent trace（最近编辑过的文件）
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
| 编辑了 Plans.md 没写到的文件 | Agent Trace vs 任务描述 |
| 实际编辑文件与任务描述不一致 | 预期文件 vs 实际编辑 |
| 长时间没有编辑的任务 | Agent Trace 时间序列 vs WIP 持续时长 |

## Step 2: 检测差异

| 检查项 | 检测方式 |
|------------|----------|
| 明明已完成却仍是 `cc:WIP` | 提交历史 vs 标记 |
| 明明已经开始却仍是 `cc:TODO` | 变更文件 vs 标记 |
| 标记为 `cc:完了` 但实际未提交 | git status vs 标记 |

### Artifact Hash 向后兼容

同时识别 `cc:完了 [a1b2c3d]`（带 commit hash）与 `cc:完了`（不带 hash）两种格式。

**匹配规则**：
- `cc:完了` → 视为无 hash 的完成状态
- `cc:完了 [xxxxxxx]` → 视为带 hash 的完成状态，并保留 7 位短 hash
- 带 hash 时，可通过 `git log --oneline` 校验该提交是否存在

> **向后兼容**：不带 hash 的旧格式依然有效，不会破坏已有 Plans.md。

## Step 3: 提出 Plans.md 更新建议

检测到差异后，提出更新建议并执行：

```
Plans.md 需要更新

| Task | 当前 | 修改后 | 原因 |
|------|------|--------|------|
| XX   | cc:WIP | cc:完了 | 已提交 |
| YY   | cc:TODO | cc:WIP | 已编辑文件 |

要更新吗？ (`yes` / `no`)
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

## Step 5: 提出下一步建议

```
下一步要做什么

**优先级 1**: {{任务}}
- 原因: {{已被请求 / 等待解除阻塞}}

**推荐**: `harness-work`, `harness-review`
```

## 异常检测

| 情况 | 警告 |
|------|------|
| 多个 `cc:WIP` | 多个任务正在同时进行 |
| `pm:依頼中` 未处理 | 需要先处理 PM 的请求 |
| 偏差过大 | 任务管理已经跟不上实际进度 |
| WIP 超过 3 天未更新 | 需要确认是否被阻塞 |

## Step 6: Retrospective（默认开启）

执行 `sync` 时，只要存在 1 个以上 `cc:完了` 任务，就会自动执行回顾。
可以通过 `--no-retro` 显式跳过。

### Step R1: 收集已完成任务

```bash
# 从 Plans.md 中提取 `cc:完了` / `pm:確認済` 任务
grep -E 'cc:完了|pm:確認済' Plans.md

# 最近的已完成提交历史
git log --oneline --since="7 days ago"

# 変更規模
git diff --stat HEAD~10
```

### Step R2: 四项回顾分析

| 项目 | 分析方法 |
|------|---------|
| **估算精度** | 从 Plans.md 的任务描述推测应改动文件数，再与 `git diff --stat` 的实际文件数比较 |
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

把回顾结果写入 harness-mem，方便下一次执行 `create` 时复用。
记录位置：`.claude/agent-memory/` 下对应的 agent memory。
