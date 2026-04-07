---
name: session-init
description: "通过环境检查和任务状态概览初始化会话。用户提到开始会话、开始工作或状态检查时使用。不要用于：实现工作、评审或会话中途任务。"
description-en: "Initializes session with environment checks and task status overview. Use when user mentions starting a session, beginning work, or status checks. Do NOT load for: implementation work, reviews, or mid-session tasks."
description-zh: "通过环境检查和任务状态概览初始化会话。用户提到开始会话、开始工作或状态检查时使用。不要用于：实现工作、评审或会话中途任务。"
description-ja: "通过环境检查和任务状态概览初始化会话。用户提到开始会话、开始工作或状态检查时使用。不要用于：实现工作、评审或会话中途任务。"
allowed-tools: ["Read", "Write", "Bash"]
user-invocable: false
---

# Session Init Skill

这是一个在会话开始时用于检查环境并掌握当前任务状态的技能。

---

## 触发语

当用户说出以下短语时，会触发本技能：

- “开始会话”
- “开始工作”
- “开始今天的任务”
- “帮我确认一下当前状态”
- “我现在该做什么？”
- "start session"
- "what should I work on?"

---

## 概要

Session Init 技能会在 Claude Code 会话开始时自动检查以下内容：

1. **Git 状态**：当前分支、未提交的改动
2. **Plans.md**：进行中的任务、已下发的任务
3. **AGENTS.md**：角色分工与禁止事项
4. **上一个会话**：交接信息
5. **最新 snapshot**：进度快照摘要与相较上次的变化

---

## 执行步骤

### Step 0: 文件状态检查（自动整理）

在会话开始前，先检查文件规模：

```bash
# 检查 Plans.md 行数
if [ -f "Plans.md" ]; then
  lines=$(wc -l < Plans.md)
  if [ "$lines" -gt 200 ]; then
    echo "⚠️ Plans.md 当前有 ${lines} 行，建议用“整理一下”做一次清理"
  fi
fi

# 检查 session-log.md 行数
if [ -f ".claude/memory/session-log.md" ]; then
  lines=$(wc -l < .claude/memory/session-log.md)
  if [ "$lines" -gt 500 ]; then
    echo "⚠️ session-log.md 当前有 ${lines} 行，建议用“整理会话日志”做一次清理"
  fi
fi
```

如果需要整理，只做提示，不影响继续工作。

### Step 0.5: 旧本地记忆兼容处理（可选）

当前标准做法是 Step 0.7 的 Unified Harness Memory。
原则上不需要再检查旧本地记忆兼容层，只有在做特殊迁移确认时才单独参考。

> **说明**：日常使用中，这一步通常直接跳过，把共用数据库中的 Resume Pack 当作唯一的恢复入口。

### Step 0.7: Unified Harness Memory Resume Pack（必需）

从 Codex / Claude / OpenCode 共用数据库（`~/.harness-mem/harness-mem.db`）中提取恢复上下文。

必需调用：

```text
harness_mem_resume_pack(project, session_id?, limit=5, include_private=false)
```

使用规则：
- `project` 必须指定当前项目名
- `session_id` 按 `$CLAUDE_SESSION_ID` → `.claude/state/session.json` 中的 `.session_id` 顺序获取
- `harness_mem_sessions_list(project, limit=1)` 只能用于只读的 resume 确认，不能用于 `record_checkpoint` / `finalize_session` 这类写操作
- 获取到的结果要注入到会话起始上下文里
- 若获取失败，则调用 `harness_mem_health()` 检查 daemon 状态，并在明确报错后继续
- 恢复顺序为 `scripts/harness-memd doctor` → `scripts/harness-memd cleanup-stale` → `scripts/harness-memd start`

### Step 1: 环境确认

并行执行以下检查：

```bash
# Git 状态
git status -sb
git log --oneline -3
```

```bash
# Plans.md
cat Plans.md 2>/dev/null || echo "Plans.md not found"
```

```bash
# AGENTS.md 关键内容
head -50 AGENTS.md 2>/dev/null || echo "AGENTS.md not found"
```

### Step 2: 掌握任务状态

从 Plans.md 中提取以下内容：

- `cc:WIP` - 从上次延续下来的任务
- `pm:待处理` - PM 新下发的任务（兼容旧状态 `pm:依頼中` / `cursor:依頼中`）
- `cc:TODO` - 尚未开始但已分配的任务

### Step 3: 输出状态报告

```markdown
## 🚀 会话开始

**时间**: {{YYYY-MM-DD HH:MM}}
**分支**: {{branch}}
**会话 ID**: ${CLAUDE_SESSION_ID}

---

### 📋 今日的任务

**优先任务**:
- {{`pm:待处理`（兼容旧状态 `pm:依頼中` / `cursor:依頼中`）或 `cc:WIP` 的任务}}

**其他任务**:
- {{`cc:TODO` 任务列表}}

---

### ⚠️ 注意事项

{{从 AGENTS.md 提取的关键限制与禁止事项}}

---

**现在开始工作吗？**
```

---

## 输出格式

在会话开始时，简洁地给出以下信息：

| 项目 | 内容 |
|------|------|
| 当前分支 | 如 `staging` |
| 优先任务 | 最重要的 1-2 项 |
| 注意事项 | 禁止事项摘要 |
| 下一步动作 | 明确的建议 |

---

## 相关命令

- `/work` - 执行任务（支持并行）
- `/sync-status` - 查看 Plans.md 的进度摘要
- `/maintenance` - 自动整理文件

---

## 注意事项

- **一定要先查看 AGENTS.md**：先理解角色分工，再开始工作
- **如果没有 Plans.md**：提示使用 `/harness-init`
- **如果上次工作中断了**：先确认是否继续
