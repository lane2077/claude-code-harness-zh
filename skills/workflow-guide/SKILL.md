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

这是一个提供 Cursor ↔ Claude Code 2-Agent 工作流指导的技能。

---

## 触发短语

这个技能会在以下短语出现时触发：

- 「介绍一下工作流」
- 「怎么和 Cursor 配合？」
- 「告诉我整个工作流程」
- 「应该怎么推进？」
- "how does the workflow work?"
- "explain 2-agent workflow"

---

## 概要

这个技能会说明 Cursor（PM）与 Claude Code（Worker）的角色分工和协作方式。

---

## 2-Agent 工作流

### 角色分工

| Agent | 角色 | 职责 |
|-------------|------|------|
| **Cursor** | PM（项目经理） | 分配任务、评审、决定是否生产部署 |
| **Claude Code** | Worker（执行者） | 实现、测试、修复 CI、staging 部署 |

### 工作流示意图

```
┌─────────────────────────────────────────────────────────┐
│                    Cursor (PM)                          │
│  - 把任务加入 Plans.md                                 │
│  - 向 Claude Code 发起工作请求（/handoff-to-claude）   │
│  - 评审完成报告                                        │
│  - 决定是否进行生产部署                                │
└─────────────────────┬───────────────────────────────────┘
                      │ 任务委派
                      ▼
┌─────────────────────────────────────────────────────────┐
│                  Claude Code (Worker)                   │
│  - 通过 /work 执行任务（支持并行执行）                 │
│  - 实现 → 测试 → 提交                                  │
│  - CI 失败时自动修复（最多 3 次）                      │
│  - 通过 /handoff-to-cursor 提交完成报告                │
└─────────────────────┬───────────────────────────────────┘
                      │ 完成报告
                      ▼
┌─────────────────────────────────────────────────────────┐
│                    Cursor (PM)                          │
│  - 确认变更内容                                        │
│  - 验证 staging 行为                                   │
│  - 在批准后执行生产部署                                │
└─────────────────────────────────────────────────────────┘
```

---

## 通过 Plans.md 管理任务

### Marker 一览

| Marker | 含义 | 设置者 |
|---------|------|--------|
| `pm:依赖中` | PM 发起委托（兼容: cursor:依赖中） | PM（Cursor / PM Claude） |
| `cc:TODO` | Claude Code 尚未开始 | 双方都可 |
| `cc:WIP` | Claude Code 进行中 | Claude Code |
| `cc:完成` | Claude Code 已完成 | Claude Code |
| `pm:已确认` | PM 已确认完成（兼容: cursor:已确认） | PM（Cursor / PM Claude） |
| `cursor:依赖中` | （兼容）与 pm:依赖中 同义 | Cursor |
| `cursor:已确认` | （兼容）与 pm:已确认 同义 | Cursor |
| `blocked` | 阻塞中 | 双方都可 |

### 任务状态流转

```
pm:依赖中 → cc:WIP → cc:完成 → pm:已确认
```

---

## 主要命令

### Claude Code 侧

| 命令 | 用途 |
|---------|------|
| `/harness-init` | 项目初始化 |
| `/plan-with-agent` | 规划与任务拆解 |
| `/work` | 执行任务（支持并行） |
| `/handoff-to-cursor` | 提交完成报告（发给 Cursor PM） |
| `/sync-status` | 查看状态 |

### 技能（在对话中自动触发）

| 技能 | 触发示例 |
|--------|-----------|
| `handoff-to-pm` | “向 PM 汇报完成情况” |
| `handoff-to-impl` | “交给实现方处理” |

### Cursor 侧（参考）

| 命令 | 用途 |
|---------|------|
| `/handoff-to-claude` | 向 Claude Code 发起任务委派 |
| `/review-cc-work` | 评审完成报告 |

---

## CI/CD 规则

### Claude Code 的职责范围

- ✅ 负责到 staging 部署为止
- ✅ CI 失败时自动修复（最多 3 次）
- ❌ 禁止直接做生产部署

### 3 次规则

如果 CI 连续失败 3 次：
1. 停止自动修复
2. 生成升级报告
3. 交由 Cursor 判断下一步

---

## 常见问题

### Q: 如果没有 Cursor 怎么办？

A: 即使是单人工作，也建议用 Plans.md 管理任务。
生产部署请手动、谨慎地进行。

### Q: 如果任务不够明确怎么办？

A: 可以请 Cursor 进一步澄清，或用 `/sync-status` 整理当前状态。

### Q: 如果 CI 一直失败怎么办？

A: 超过 3 次后不要继续自动修复，请升级给 Cursor。

---

## 相关文档

- AGENTS.md - 详细角色分工
- CLAUDE.md - Claude Code 专属设置
- Plans.md - 任务管理文件
