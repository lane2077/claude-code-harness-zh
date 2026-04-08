---
name: session-memory
description: "管理跨会话学习和记忆持久化。用户询问之前的会话、历史记录，或希望从上次继续时使用。不要用于：实现工作、评审或临时信息查询。"
description-en: "Manages cross-session learning and memory persistence. Use when user asks about previous sessions, history, or to continue from before. Do NOT load for: implementation work, reviews, or ad-hoc information."
description-zh: "管理跨会话学习和记忆持久化。用户询问之前的会话、历史记录，或希望从上次继续时使用。不要用于：实现工作、评审或临时信息查询。"
description-ja: "管理跨会话学习与记忆持久化。用户询问之前的会话、历史记录，或希望从上次继续时使用。不要用于：实现工作、评审或临时信息查询。"
allowed-tools: ["Read", "Write", "Edit"]
user-invocable: false
---

# Session Memory Skill

这是一个管理跨会话学习与记忆的技能。
它会记录并查阅过去的工作内容、决策事项和学到的模式。

---

## 触发短语

这个技能会在以下短语出现时自动触发：

- 「上次做了什么？」「从上次继续」
- 「给我看看历史记录」「之前做过哪些工作」
- 「介绍一下这个项目」
- "what did we do last time?", "continue from before"

---

## 概要

这个技能会把工作历史保存在 `.claude/memory/` 下，
从而实现跨会话的知识延续。

同时，它也会明确“重要信息应该保存到哪里”（详见 `docs/MEMORY_POLICY.md`）。

---

## 记忆结构

```
.claude/
├── memory/
│   ├── session-log.md      # 按会话记录的日志
│   ├── decisions.md        # 重要决策
│   ├── patterns.md         # 学到的模式
│   └── context.json        # 项目上下文
└── state/
    └── agent-trace.jsonl   # Agent Trace（工具执行历史）
```

### 推荐做法（SSOT / 本地分离）

- **SSOT（建议共享）**: `decisions.md` / `patterns.md`  
  - 集中沉淀“决策（Why）”和“可复用方案（How）”
  - 每条记录都建议带上 **标题 + 标签**（例如 `#decision #db`），并在开头维护 **Index**
- **建议本地保留**: `session-log.md` / `context.json` / `.claude/state/`  
  - 这些文件容易产生噪音并膨胀，通常不建议纳入 Git（必要时再单独判断）

---

## 会自动记录的信息

### session-log.md

每条会话记录都会使用 `${CLAUDE_SESSION_ID}` 环境变量附上 session ID。
这样可以提升跨会话追踪能力。

```markdown
## 会话: 2024-01-15 14:30 (session: abc123def)

### 已执行任务
- [x] 实现用户认证功能
- [x] 创建登录页

### 生成的文件
- src/lib/auth.ts
- src/app/login/page.tsx

### 重要决策
- 认证方案：采用 Supabase Auth

### 留给下次的交接
- 登出功能尚未实现
- 还需要补密码重置
```

> **Note**: `${CLAUDE_SESSION_ID}` 是 Claude Code 自动设置的环境变量。
> 每个会话都会分配唯一 ID，方便追踪日志和排查问题。

### decisions.md

```markdown
## 技術選定

| 日付 | 決定事項 | 理由 |
|------|---------|------|
| 2024-01-15 | Supabase Auth | 有免费额度，接入简单 |
| 2024-01-14 | Next.js App Router | 当前最佳实践 |

## 架构

- 组件: `src/components/`
- 工具函数: `src/lib/`
- 型定義: `src/types/`
```

### patterns.md

```markdown
## 这个项目里的模式

### 组件命名
- PascalCase
- 例: `UserProfile.tsx`, `LoginForm.tsx`

### API 端点
- 使用 `/api/v1/` 前缀
- RESTful 設計

### 错误处理
- 用 try-catch 包裹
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
2. 查看上次会话日志
3. **从 Agent Trace 获取最近的编辑记录**
4. 找出未完成任务
5. 生成上下文摘要

**Agent Trace 用法**:
```bash
# 获取上次编辑过的文件列表
tail -50 .claude/state/agent-trace.jsonl | jq -r '.files[].path' | sort -u

# 获取项目信息
tail -1 .claude/state/agent-trace.jsonl | jq '.metadata'
```

### 会话进行中

1. 把重要决策记到 `decisions.md`
2. 把新模式追加到 `patterns.md`
3. 把文件生成情况记录到 `session-log.md`

### 会话结束时

1. 生成会话摘要
2. 更新 `context.json`
3. 记录留给下次的交接事项

---

## 记忆优化（CC 2.1.49+）

从 Claude Code 2.1.49 开始，会话恢复时的内存使用量已 **降低 68%**。

### 推荐工作流

```bash
# 长时间工作建议使用 --resume
claude --resume

# 大任务建议拆分，并通过恢复会话继续
claude --resume "从上次继续"
```

| 场景 | 建议 |
|---------|------|
| 长时间实现 | 每 1-2 小时恢复一次会话 |
| 大规模重构 | 按功能拆分会话 |
| 内存不足警告 | 立即通过 `--resume` 恢复 |

> 💡 由于内存效率已显著改善，建议积极使用会话恢复。

---

## 使用例

### 从上次继续开始

```
用户: “从上次继续”

Claude Code:
📋 上次会话（2024-01-15）

已完成任务:
- 用户认证功能
- 登录页面

未完成:
- 登出功能
- 密码重置

如果你说“做一下登出功能”，我就会继续往下实现。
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

Claude Code 2.1.32+ 提供“自动记忆”功能，会把跨会话学习自动保存到 `~/.claude/projects/<project>/memory/MEMORY.md`。

它与 Harness 的记忆系统以**三层架构**方式共存：

| 层 | 系统 | 内容 | 管理方式 |
|----|---------|------|------|
| **Layer 1** | Claude Code 自动记忆 | 通用经验（避免犯错、工具使用方式） | 隐式、自动 |
| **Layer 2** | Harness SSOT | 项目特有的决策和模式 | 显式、手动 |
| **Layer 3** | Agent Memory | 按代理维度保存的任务学习 | 代理定义 |

**使用方式**:
- 如果 Layer 1 的经验对整个项目都重要，就通过 `/memory ssot` 升级到 Layer 2
- 日常学习交给 Layer 1 即可（不要关闭）
- 使用 Agent Teams 时要注意并行写入问题

详情见：[D22: 三层记忆架构](../../.claude/memory/decisions.md#d22-3-layer-memory-architecture)

---

## 注意事項

- **自动保存**: 建议通过 `hooks/Stop` 在会话结束时自动把摘要追加到 `session-log.md`（未接入时也可以手动维护）
- **隐私**: 不要记录敏感信息
- **Git 策略**: `decisions.md` / `patterns.md` 建议共享，`session-log.md` / `context.json` / `.claude/state/` 建议本地保存（详见 `docs/MEMORY_POLICY.md`）
- **容量管理**: 如果日志变大，建议执行“整理一下会话日志”
