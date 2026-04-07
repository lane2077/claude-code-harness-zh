---
name: session-memory
description: "管理跨会话学习和记忆持久化。用户询问之前的会话、历史记录，或希望从上次继续时使用。不要用于：实现工作、评审或临时信息查询。"
description-en: "Manages cross-session learning and memory persistence. Use when user asks about previous sessions, history, or to continue from before. Do NOT load for: implementation work, reviews, or ad-hoc information."
description-zh: "管理跨会话学习和记忆持久化。用户询问之前的会话、历史记录，或希望从上次继续时使用。不要用于：实现工作、评审或临时信息查询。"
description-ja: "管理跨会话学习和记忆持久化。用户询问之前的会话、历史记录，或希望从上次继续时使用。不要用于：实现工作、评审或临时信息查询。"
allowed-tools: ["Read", "Write", "Edit"]
user-invocable: false
---

# Session Memory Skill

这是一个管理跨会话学习与记忆的技能。
它会记录并复用过去的工作内容、决策和学到的模式。

---

## 触发语

这个技能会在以下表达出现时自动触发：

- “上次做了什么？”“从上次继续”
- “给我看看历史记录”“看看之前做过什么”
- “介绍一下这个项目”
- "what did we do last time?", "continue from before"

---

## 概要

这个技能会把工作历史保存在 `.claude/memory/` 中，
从而实现跨会话延续知识。

同时也会明确“重要信息应该落到哪里”（详见 `docs/MEMORY_POLICY.md`）。

---

## 记忆结构

```
.claude/
├── memory/
│   ├── session-log.md      # 每个会话的日志
│   ├── decisions.md        # 重要决策
│   ├── patterns.md         # 学到的模式
│   └── context.json        # 项目上下文
└── state/
    └── agent-trace.jsonl   # Agent Trace（工具执行历史）
```

### 推荐用法（SSOT / 本地分离）

- **SSOT（建议共享）**: `decisions.md` / `patterns.md`
  - 聚合“决策（Why）”和“可复用解法（How）”
  - 每条记录建议带 **标题 + 标签**（例如 `#decision #db`），并在开头放 **Index**
- **建议本地保留**: `session-log.md` / `context.json` / `.claude/state/`
  - 这类内容容易产生噪音和膨胀，原则上不进 Git（必要时再单独判断）

---

## 自动记录的信息

### session-log.md

每条会话记录都会借助 `${CLAUDE_SESSION_ID}` 环境变量附加 session ID。
这样可以提高跨会话的可追踪性。

```markdown
## 会话: 2024-01-15 14:30 (session: abc123def)

### 已执行任务
- [x] 实现用户认证功能
- [x] 创建登录页面

### 生成的文件
- src/lib/auth.ts
- src/app/login/page.tsx

### 重要决策
- 认证方案: 使用 Supabase Auth

### 下次交接事项
- 登出功能尚未实现
- 还需要补密码重置
```

> **Note**: `${CLAUDE_SESSION_ID}` 是 Claude Code 自动设置的环境变量。
> 每个会话都会分配唯一 ID，方便日志追踪和问题排查。

### decisions.md

```markdown
## 技术选型

| 日期 | 决定事项 | 理由 |
|------|---------|------|
| 2024-01-15 | Supabase Auth | 有免费额度，setup 简单 |
| 2024-01-14 | Next.js App Router | 当前最佳实践 |

## 架构

- 组件: `src/components/`
- 工具函数: `src/lib/`
- 类型定义: `src/types/`
```

### patterns.md

```markdown
## 本项目的模式

### 组件命名
- PascalCase
- 例: `UserProfile.tsx`, `LoginForm.tsx`

### API 端点
- `/api/v1/` 前缀
- RESTful 设计

### 错误处理
- 使用 try-catch 包裹
- 错误信息优先使用简体中文
```

### context.json

```json
{
  "project_name": "my-blog",
  "created_at": "2024-01-14",
  "stack": {
    "frontend": "next.js",
    "backend": "next-api",
    "database": "supabase",
    "styling": "tailwind"
  },
  "current_phase": "阶段 2: 核心功能",
  "last_session": "2024-01-15T14:30:00Z"
}
```

---

## 处理流程

### 会话开始时

1. 读取 `.claude/memory/context.json`
2. 查看上一次会话日志
3. **从 Agent Trace 取得最近的编辑历史**
4. 识别未完成任务
5. 生成上下文摘要

**Agent Trace 活用**:
```bash
# 获取上次编辑的文件列表
tail -50 .claude/state/agent-trace.jsonl | jq -r '.files[].path' | sort -u

# 获取项目信息
tail -1 .claude/state/agent-trace.jsonl | jq '.metadata'
```

### 会话中

1. 把重要决策记录到 `decisions.md`
2. 把新模式追加到 `patterns.md`
3. 把文件生成情况记录到 `session-log.md`

### 会话结束时

1. 生成会话摘要
2. 更新 `context.json`
3. 记录给下一次的交接事项

---

## 记忆优化（CC 2.1.49+）

从 Claude Code 2.1.49 起，会话恢复时的内存占用已 **降低 68%**。

### 推荐工作流

```bash
# 长时间工作建议使用 --resume
claude --resume

# 大型任务建议拆分后再恢复会话
claude --resume "从上次继续"
```

| 场景 | 建议 |
|---------|------|
| 长时间实现 | 每 1-2 小时恢复一次会话 |
| 大规模重构 | 按功能拆分会话 |
| 内存不足警告 | 立即用 `--resume` 恢复 |

> 💡 由于内存效率明显提升，建议更积极地使用会话恢复。

---

## 使用例

### 从上次继续开始

```
用户: “从上次继续”

Claude Code:
📋 上一次会话（2024-01-15）

已完成任务:
- 用户认证功能
- 登录页面

未完成:
- 登出功能
- 密码重置

只要说“帮我做登出功能”，就能继续往下实现。
```

### 查看项目当前情况

```
用户: “介绍一下这个项目”

Claude Code:
📁 项目: my-blog

技术栈:
- Next.js + Tailwind CSS + Supabase

当前阶段: 核心功能开发
进度: 已完成 40%

最近的决策:
- 采用 Supabase Auth
- 使用 App Router
```

---

## 与 Claude Code 自动记忆的关系（D22）

Claude Code 2.1.32+ 自带“自动记忆”功能，会把跨会话学习自动保存到 `~/.claude/projects/<project>/memory/MEMORY.md`。

它与 Harness 的记忆系统以**三层架构**共存：

| 层 | 系统 | 内容 | 管理 |
|----|---------|------|------|
| **Layer 1** | Claude Code 自动记忆 | 通用学习（避免失误、工具使用方式） | 隐式 / 自动 |
| **Layer 2** | Harness SSOT | 项目特有的决策与模式 | 显式 / 手动 |
| **Layer 3** | Agent Memory | 按 agent 拆分的任务学习 | 由 agent 定义 |

**使用分工**:
- 如果 Layer 1 的经验对整个项目都重要，就通过 `/memory ssot` 升级到 Layer 2
- 日常性学习交给 Layer 1 处理（不要禁用）
- 使用 Agent Teams 时，要注意并发写入

详情见：[D22: 三层记忆架构](../../.claude/memory/decisions.md#d22-三层记忆架构)

---

## 注意事项

- **自动保存**: 建议通过 `hooks/Stop` 在会话结束时自动把摘要追加到 `session-log.md`（如果还没接入，也可以手动运作）
- **隐私**: 不要记录敏感信息
- **Git 方针**: `decisions.md` / `patterns.md` 建议共享，`session-log.md` / `context.json` / `.claude/state/` 建议本地保存（详见 `docs/MEMORY_POLICY.md`）
- **容量管理**: 当日志变大时，建议执行“整理会话日志”
