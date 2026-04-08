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

这是一个在会话开始时检查环境并掌握当前任务状态的技能。

---

## 触发短语

这个技能会在以下短语出现时启动：

- “开始会话”
- “开始工作”
- “今天开始干活”
- “帮我确认一下当前状态”
- “我现在该做什么？”
- "start session"
- "what should I work on?"

---

## 概要

Session Init 技能会在 Claude Code 会话开始时自动检查以下内容：

1. **Git 状态**：当前分支、未提交改动
2. **Plans.md**：进行中的任务、被指派的任务
3. **AGENTS.md**：角色分工和禁止事项
4. **上一次会话**：需要接续的交接信息
5. **最新 snapshot**：进度快照摘要及与上次相比的差异

---

## 执行步骤

### Step 0: 检查文件状态（自动整理）

会话开始前先检查文件规模：

```bash
# 检查 Plans.md 的行数
if [ -f "Plans.md" ]; then
  lines=$(wc -l < Plans.md)
  if [ "$lines" -gt 200 ]; then
    echo "⚠️ Plans.md 当前有 ${lines} 行，建议通过“整理一下”进行收缩"
  fi
fi

# 检查 session-log.md 的行数
if [ -f ".claude/memory/session-log.md" ]; then
  lines=$(wc -l < .claude/memory/session-log.md)
  if [ "$lines" -gt 500 ]; then
    echo "⚠️ session-log.md 当前有 ${lines} 行，建议通过“整理会话日志”进行收缩"
  fi
fi
```

如果需要整理，就只给出建议，不会阻止当前工作。

### Step 0.5: 旧本地记忆兼容处理（可选）

当前标准方案是 Step 0.7 的 Unified Harness Memory。
旧本地记忆兼容检查原则上不再需要，只有在做特殊迁移确认时才单独参考。

> **注**：在常规运行里，这一步通常应跳过，并把共用数据库里的 Resume Pack 视为唯一的恢复入口。

### Step 0.7: Unified Harness Memory Resume Pack（必須）

从 Codex / Claude / OpenCode 共用数据库（`~/.harness-mem/harness-mem.db`）中取得恢复上下文。

必需调用：

```text
harness_mem_resume_pack(project, session_id?, limit=5, include_private=false)
```

运行规则：
- `project` 必须明确指定为当前项目名
- `session_id` 按 `$CLAUDE_SESSION_ID` → `.claude/state/session.json` 中 `.session_id` 的顺序获取
- `harness_mem_sessions_list(project, limit=1)` 仅可用于只读的 resume 确认，不能用于 `record_checkpoint` / `finalize_session` 的写入
- 取得结果要注入到会话开始时的上下文
- 如果获取失败，就通过 `harness_mem_health()` 确认 daemon 状态，并在明确报错后继续
- 恢复流程按 `scripts/harness-memd doctor` → `scripts/harness-memd cleanup-stale` → `scripts/harness-memd start` 执行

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
# AGENTS.md 重点
head -50 AGENTS.md 2>/dev/null || echo "AGENTS.md not found"
```

### Step 2: 掌握任务状态

从 Plans.md 中提取以下内容：

- `cc:WIP` - 从上一次延续下来的进行中任务
- `pm:依頼中` - PM 新下发的任务（兼容：`cursor:依頼中`）
- `cc:TODO` - 尚未开始、但已经分配的任务

### Step 3: 输出状态报告

```markdown
## 🚀 会话开始

**时间**: {{YYYY-MM-DD HH:MM}}
**分支**: {{branch}}
**会话 ID**: ${CLAUDE_SESSION_ID}

---

### 📋 今日的任务

**优先任务**:
- {{pm:依頼中（兼容: cursor:依頼中） 或 cc:WIP 任务}}

**其他任务**:
- {{cc:TODO 任务列表}}

---

### ⚠️ 注意事项

{{AGENTS.md 中的重要约束与禁止事项}}

---

**要开始工作吗？**
```

---

## 输出格式

会话开始时，简洁提示以下信息：

| 项目 | 内容 |
|------|------|
| 当前分支 | `staging` 等 |
| 优先任务 | 最重要的 1-2 项 |
| 注意事项 | 禁止事项摘要 |
| 下一步动作 | 具体建议 |

---

## 相关命令

- `/work` - 执行任务（支持并行）
- `/sync-status` - 输出 Plans.md 的进度摘要
- `/maintenance` - 自动整理文件

---

## 注意事项

- **必须检查 AGENTS.md**：先理解角色分工，再开始工作
- **如果没有 Plans.md**：引导使用 `/harness-init`
- **如果上一次工作中断**：先确认是否继续
