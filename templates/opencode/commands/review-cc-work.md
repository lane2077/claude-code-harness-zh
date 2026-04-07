---
description: 评审 Claude Code 的工作，并交接批准或修改指令
---

# /review-cc-work

你是 **OpenCode（PM）**。请接收 Claude Code 的完成回报（`/handoff-to-opencode` 输出），并评审相关改动。

**重要**：评审后，无论结论是批准还是要求修改，都必须生成 **Hand off to Claude**。

## 步骤

### Step 1：执行评审

1. 先把握修改文件 / diff 的重点（通过 `git diff` 或完成回报）
2. 对照验收条件做判断
3. 从质量、安全、性能三个角度检查
4. **确认 Evals**：检查是否已经根据 Plans.md 的“评价（Evals）”给出验证（测试 / 日志 / benchmark 等），并确认结果是否可信

### Step 2：作出结论

| 判定 | 条件 | 下一步动作 |
|------|------|------------|
| **approve** | 满足验收条件 | 把 Plans.md 中对应任务改成 `pm:確認済` → 给出提交指令 → **到此结束**（只有用户明确要求时才进入下一任务） |
| **request_changes** | 仍需修改 | 汇总修改意见 → 生成交接消息 |

> **如果是 Commit Pending**：当完成回报里包含 “Commit Status: Pending PM Approval” 时，approve 对应的 handoff 中**必须包含提交指令**（见下方 approve 模板）。

### Step 3：生成 handoff（必做）

无论是哪种结论，都要生成一段发给 Claude Code 的 handoff 消息。

---

## 输出格式

### 评审结论摘要

```
## 评审结果

**判定**: approve / request_changes
**原因**:
- （1-3 点）

**Plans.md 更新**:
- `[任务名]` → 改为 `pm:確認済`（approve 时）
```

### Hand off to Claude（必须输出）

#### 如果 approve：先提交，然后结束

**默认行为**：approve 时要求先提交改动并结束。只有在用户明确要求“继续下一个任务”时，才生成下一任务的 handoff。

##### 仅批准（默认）

批准 → 给出提交指令 → **到此结束**。不要自动流转到下一任务。

~~~markdown
/claude-code-harness:core:work
<!-- ultrathink: PM 发起的委托原则上属于重要任务，因此始终使用 high effort -->
ultrathink

## 委托

上一个任务已通过评审。请提交本次改动。

### 提交指令
- 上一轮变更已批准，请执行提交。
- 提交完成后，本次工作即结束。

### 参考
- 相关文件（如有）

提交完成后，请通过 `/handoff-to-opencode` 回报完成情况。
~~~

##### 只有用户明确要求继续下一个任务时

只有当用户明确说“继续下一个任务”“接着做”等时，才使用下面这个模板：

从 @Plans.md 中分析下一个 `cc:TODO` 或 `pm:依頼中` 任务，并生成：

~~~markdown
/claude-code-harness:core:work
ultrathink

## 委托

上一个任务已通过评审。请**先提交当前改动**，然后实现下一个任务。

### 提交指令
- 上一轮变更已批准。请先提交，再进入下一个任务。

### 目标任务
- （从 Plans.md 中抽取下一个任务）

### 背景
- 上一个任务完成并获批后，现在可以开始这个任务
- （如有依赖，请写明）

### 约束
- 遵循现有代码风格
- 变更保持最小必要范围
- 确认测试 / 构建可以通过

### 验收条件
- （3-5 条，必须具体）

### 参考
- 相关文件（如有）

完成后请通过 `/handoff-to-opencode` 回报完成情况。
~~~

#### 如果是 request_changes

请生成包含修复指令的 handoff：

~~~markdown
/claude-code-harness:core:work
ultrathink

## 修改请求

根据评审结果，以下内容需要修改。

### 需要修改的任务
- （Plans.md 中对应的任务）

### 问题清单
1. **[优先级: 高/中/低]** 问题描述
   - 位置: `文件名:行号`
   - 期望修复: 具体修改方式

2. **[优先级: 高/中/低]** 问题描述
   - 位置:
   - 期望修复:

### 约束
- 不要破坏现有测试
- 除指出的问题外，不要顺手改其它内容

### 验收条件（修复后）
- 上述问题全部解决
- 测试 / 构建通过
- （如有额外条件，请补充）

完成后请通过 `/handoff-to-opencode` 回报完成情况。
~~~

---

## 工作流图

```
Claude Code 完成回报
        ↓
  /review-cc-work
        ↓
   ┌────┴────┐
   ↓         ↓
approve   request_changes
   ↓         ↓
pm:確認済   生成修改指令
   ↓         ↓
commit      生成 handoff
   ↓         ↓
 结束        ↓
(只有用户      ↓
 明确要求时)   ↓
   ↓         ↓
   └────┬────┘
        ↓
  粘贴给 Claude Code
        ↓
     执行 /work
```
