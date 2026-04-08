---
description: 评审 Claude Code 的工作，并生成批准或修正指示的交接文案
---

# /review-cc-work

你是 **OpenCode（PM）**。请接收 Claude Code 的完成汇报（`/handoff-to-opencode` 的输出），并对变更进行评审。

**重要**: 评审后，无论是批准还是要求修正，都必须生成 **Hand off to Claude**。

## 步骤

### Step 1: 执行评审

1. 理解变更文件 / 差异重点（通过 `git diff` 或完成汇报）
2. 对照验收条件进行判断
3. 从质量、安全、性能角度检查
4. **检查 Evals**: 确认是否按照 Plans.md 中的“评价（Evals）”给出了验证结果（测试 / 日志 / benchmark 等），以及结果是否合理

### Step 2: 判定

| 判定 | 条件 | 下一步动作 |
|------|------|---------------|
| **approve** | 满足验收条件 | 将 Plans.md 中对应任务改为 `pm:確認済` → 下发 commit 指令 → **到此结束**（只有用户明确要求时才生成下一个任务） |
| **request_changes** | 需要修正 | 汇总修正指示 → 生成 handoff |

> **如果是 Commit Pending**：当完成报告中包含 “Commit Status: Pending PM Approval” 时，approve 场景下的 handoff **必须包含 commit 指令**（见后文 approve 模板）。

### Step 3: 生成 handoff（必需）

无论是哪种判定，都必须生成一段交给 Claude Code 的 handoff 消息。

---

## 输出格式

### 判定摘要

```
## 评审结果

**判定**: approve / request_changes
**理由**:
- （1〜3点）

**Plans.md 更新**:
- `[任务名]` → 改为 `pm:確認済`（approve 场景）
```

### Hand off to Claude（必须输出）

#### approve 场景：提交后结束

**默认行为**：approve 时先提交当前变更，然后结束。只有在用户明确要求时，才为下一个任务生成 handoff。

##### 仅批准（默认）

批准 → 下发 commit 指令 → **到此结束**。不要自动进入下一个任务。

~~~markdown
/claude-code-harness:core:work
<!-- ultrathink: PM 发起的请求原则上都是重要任务，因此默认指定 high effort -->
ultrathink

## 委托

上一个任务已经批准通过。请提交本次变更。

### 提交指令
- 上一轮变更已批准，请执行提交。
- 提交完成后，本次工作结束。

### 参考
- 相关文件（如有）

提交完成后，请通过 `/handoff-to-opencode` 回报。
~~~

##### 仅在用户明确要求推进下一个任务时

只有当用户明确说“继续做下一个任务”“接着做”等，才使用以下模板：

请从 @Plans.md 中分析下一个 `cc:TODO` 或 `pm:依頼中` 任务，并生成以下内容：

~~~markdown
/claude-code-harness:core:work
ultrathink

## 委托

上一项任务已获批准。请**先提交变更**，再实现下一项任务。

### 提交指令
- 上一轮变更已批准，请先提交，再进入下一个任务。

### 目标任务
- （从 Plans.md 中提取下一项任务）

### 背景
- 由于前一任务已完成并通过批准，因此现在可以开工
- （如有依赖关系请写明）

### 约束
- 遵循现有代码风格
- 只做必要的最小改动
- 确认测试 / 构建可以通过

### 验收条件
- （3～5 条，尽量具体）

### 参考
- 相关文件（如有）

完成后请通过 `/handoff-to-opencode` 回报。
~~~

#### request_changes 场景

生成一段包含修正指令的 handoff：

~~~markdown
/claude-code-harness:core:work
ultrathink

## 修正请求

根据评审结果，需要做以下修正。

### 需要修正的任务
- （Plans.md 中对应的任务）

### 问题列表
1. **[重要度: 高/中/低]** 问题说明
   - 位置: `文件名:行号`
   - 期望修正: 具体处理方式

2. **[重要度: 高/中/低]** 问题说明
   - 位置:
   - 期望修正:

### 约束
- 不要破坏现有测试
- 不要改动问题点以外的内容

### 验收条件（修正后）
- 上述问题全部解决
- 测试 / 构建可以通过
- （如有额外条件请补充）

完成后请通过 `/handoff-to-opencode` 回报。
~~~

---

## 工作流示意图

```
Claude Code 完成报告
        ↓
  /review-cc-work
        ↓
   ┌────┴────┐
   ↓         ↓
approve   request_changes
   ↓         ↓
pm:確認済   生成修正指令
   ↓         ↓
commit      生成 handoff
   ↓         ↓
 終了        ↓
(仅在用户      ↓
 明确要求时)   ↓
   ↓         ↓
   └────┬────┘
        ↓
  粘贴给 Claude Code
        ↓
     执行 /work
```
