---
name: workflow-guide
description: "提供 Cursor ↔ Claude Code 2-Agent 工作流指导。用户询问工作流、协作方式或流程时使用。不要用于：实现工作、工作流搭建或实际执行交接。"
description-en: "Provides guidance on Cursor ↔ Claude Code 2-agent workflow. Use when user asks about workflow, collaboration, or process. Do NOT load for: implementation work, workflow setup, or executing handoffs."
description-zh: "提供 Cursor ↔ Claude Code 2-Agent 工作流指导。用户询问工作流、协作方式或流程时使用。不要用于：实现工作、工作流搭建或实际执行交接。"
description-ja: "提供 Cursor ↔ Claude Code 2-Agent 工作流指导。用户询问工作流、协作方式或流程时使用。不要用于：实现工作、工作流搭建或实际执行交接。"
allowed-tools: ["Read"]
user-invocable: false
---

# Workflow Guide Skill

这是一个提供 Cursor ↔ Claude Code 双 agent 工作流指导的技能。

---

## 触发语

当出现以下表达时，这个技能会被触发：

- “跟我讲讲工作流”
- “怎么和 Cursor 配合？”
- “告诉我整个流程”
- “我该怎么推进？”
- "how does the workflow work?"
- "explain 2-agent workflow"

---

## 概要

这个技能用于解释 Cursor（PM）和 Claude Code（Worker）的角色分工与协作方式。

---

## 双 Agent 工作流

### 角色分工

| Agent | 角色 | 职责 |
|-------------|------|------|
| **Cursor** | PM（项目经理） | 任务分配、评审、生产部署决策 |
| **Claude Code** | Worker（执行者） | 实现、测试、CI 修复、staging 部署 |

### 工作流示意图

```
┌─────────────────────────────────────────────────────────┐
│                    Cursor (PM)                          │
│  - 把任务写入 Plans.md                                   │
│  - 向 Claude Code 委派工作（/handoff-to-claude）         │
│  - 评审完成汇报                                          │
│  - 决定是否部署到生产环境                                │
└─────────────────────┬───────────────────────────────────┘
                      │ 任务委派
                      ▼
┌─────────────────────────────────────────────────────────┐
│                  Claude Code (Worker)                   │
│  - 通过 /work 执行任务（支持并行）                      │
│  - 实现 → 测试 → 提交                                   │
│  - CI 失败时自动修复（最多 3 次）                       │
│  - 通过 /handoff-to-cursor 提交完成汇报                 │
└─────────────────────┬───────────────────────────────────┘
                      │ 完成汇报
                      ▼
┌─────────────────────────────────────────────────────────┐
│                    Cursor (PM)                          │
│  - 确认变更内容                                          │
│  - 验证 staging 行为                                    │
│  - 获批后执行生产部署                                    │
└─────────────────────────────────────────────────────────┘
```

---

## 通过 Plans.md 管理任务

### 标记一览

| 标记 | 含义 | 设置者 |
|---------|------|--------|
| `pm:待处理` | PM 下发的任务（兼容旧状态 `cursor:依頼中` / `pm:依頼中`） | PM（Cursor / PM Claude） |
| `cc:TODO` | Claude Code 尚未开始 | 任一方 |
| `cc:WIP` | Claude Code 进行中 | Claude Code |
| `cc:完了` | Claude Code 已完成 | Claude Code |
| `pm:已确认` | PM 已确认完成（兼容旧状态 `cursor:確認済` / `pm:確認済`） | PM（Cursor / PM Claude） |
| `cursor:依頼中` | （兼容）与 `pm:待处理` 同义 | Cursor |
| `cursor:確認済` | （兼容）与 `pm:已确认` 同义 | Cursor |
| `blocked` | 已阻塞 | 任一方 |

### 任务状态迁移

```
pm:待处理 → cc:WIP → cc:完了 → pm:已确认
```

---

## 主要命令

### Claude Code 侧

| 命令 | 用途 |
|---------|------|
| `/harness-init` | 项目初始化 |
| `/plan-with-agent` | 规划与任务拆分 |
| `/work` | 执行任务（支持并行） |
| `/handoff-to-cursor` | 提交完成汇报（给 Cursor PM） |
| `/sync-status` | 查看状态 |

### 技能（会话中自动触发）

| 技能 | 触发示例 |
|--------|-----------|
| `handoff-to-pm` | “向 PM 汇报完成情况” |
| `handoff-to-impl` | “交给实现方去做” |

### Cursor 侧（参考）

| 命令 | 用途 |
|---------|------|
| `/handoff-to-claude` | 向 Claude Code 委派任务 |
| `/review-cc-work` | 评审完成汇报 |

---

## CI/CD 规则

### Claude Code 的职责范围

- ✅ 最多做到 staging 部署
- ✅ CI 失败时自动修复（最多 3 次）
- ❌ 禁止直接部署到生产环境

### 三次规则

如果 CI 连续失败 3 次：
1. 停止自动修复
2. 生成升级处理报告
3. 交由 Cursor 决策

---

## 常见问题

### Q: 如果没有 Cursor 怎么办？

A: 即使是单人开发，也建议用 Plans.md 管理任务。
生产部署请改为手动并谨慎执行。

### Q: 如果任务不够明确怎么办？

A: 先向 Cursor 询问，或者先用 `/sync-status` 整理当前状态。

### Q: 如果 CI 一直失败怎么办？

A: 超过 3 次后不要继续自动修复，直接升级给 Cursor。

---

## 相关文档

- AGENTS.md - 更详细的角色分工
- CLAUDE.md - Claude Code 专属配置
- Plans.md - 任务管理文件
