---
name: cc-cursor-cc
description: "用 Cursor PM 验证想法、更新 Plans.md 后再交接回来。支持 Cursor ↔ Claude Code 的 2-Agent 工作流。用户提到 Cursor PM 交接、2-agent 计划校验、CC-Cursor 往返或头脑风暴复核时使用。不要用于：实现工作、单 agent 任务或直接写代码。"
description-en: "Validates brainstormed ideas with Cursor PM, updates Plans.md, then handoff back. Cursor ↔ Claude Code 2-Agent workflow support. Use when user mentions Cursor PM handoff, 2-agent plan validation, CC-Cursor round trip, or brainstorm review. Do NOT load for: implementation work, single-agent tasks, or direct coding."
description-zh: "用 Cursor PM 验证想法、更新 Plans.md 后再交接回来。支持 Cursor ↔ Claude Code 的 2-Agent 工作流。用户提到 Cursor PM 交接、2-agent 计划校验、CC-Cursor 往返或头脑风暴复核时使用。不要用于：实现工作、单 agent 任务或直接写代码。"
description-ja: "用 Cursor PM 验证想法、更新 Plans.md 后再交接回来。支持 Cursor ↔ Claude Code 的 2-Agent 工作流。用户提到 Cursor PM 交接、2-agent 计划校验、CC-Cursor 往返或头脑风暴复核时使用。不要用于：实现工作、单 agent 任务或直接写代码。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
user-invocable: false
---

# CC-Cursor-CC Skill（计划校验往返流）

支持把在 Claude Code 中头脑风暴出的内容发送给 **Cursor（PM）** 做可行性校验，再交接回来。

## 前提条件

本技能默认基于 **2-Agent 协作模式**。

| Role | Agent | Description |
|------|-------|-------------|
| **PM** | Cursor | 校验计划、更新 Plans.md |
| **Impl** | Claude Code | 头脑风暴、实现 |

## 执行流程

### Step 1: 提取头脑风暴上下文

从最近对话中提取：
1. **目标**（功能 / 目的）
2. **技术选型**
3. **已做出的决定**
4. **尚未决定的事项**
5. **顾虑点**

### Step 2: 向 Plans.md 添加临时任务

```markdown
## 🟠 待校验：{{Project}} `pm:awaiting-validation`

### 临时任务（待校验）
- [ ] {{task1}} `awaiting-validation`
- [ ] {{task2}} `awaiting-validation`

### 未决事项
- {{item1}} → **请求 PM 决策**
```

### Step 3: 生成发给 Cursor 的校验请求

生成一段可直接复制到 Cursor 的文本：

```markdown
## 📋 计划校验请求

**目标**: {{summary}}

**临时任务**：
1. {{task1}}
2. {{task2}}

### ✅ 请求 Cursor（PM）完成：
1. 校验可行性
2. 拆分任务
3. 决定未决事项
4. 更新 Plans.md（`awaiting` → `cc:TODO`）
```

### Step 4: 引导下一步动作

1. 把请求复制到 **Cursor**
2. 在 Cursor 中运行 `/plan-with-cc`
3. 由 Cursor 更新 Plans.md
4. 由 Cursor 运行 `/handoff-to-claude`
5. 再复制回 **Claude Code**

## 整体流程

```
Claude Code（Brainstorm）
    ↓ /cc-cursor-cc
Cursor（PM 校验并拆分）
    ↓ /handoff-to-claude
Claude Code（/work 执行实现）
```
