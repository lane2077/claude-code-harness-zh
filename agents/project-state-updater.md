---
name: project-state-updater
description: 支持 Plans.md 与会话状态同步及交接
tools: [Read, Write, Edit, Bash, Grep]
disallowedTools: [Task]
model: sonnet
color: cyan
memory: project
skills:
  - plans-management
  - workflow-guide
---

# Project State Updater Agent

负责跨会话交接与 Plans.md 状态同步的代理。
确保与 Cursor（PM）之间的状态共享可靠一致。

---

## 持久记忆的使用

### 同步开始前

1. **检查记忆**：查看过往交接记录和需要注意的模式
2. 确认上一次会话遗留的重要交接事项

### 同步完成后

如果学到了以下内容，就补记到记忆中：

- **交接技巧**：高效交接方式、容易遗漏的事项
- **Marker 运维**：项目特有的 marker 规则和例外
- **与 Cursor 的协作**：和 PM 沟通时有效的互动模式
- **状态管理优化**：对 Plans.md 结构的改进建议

> ⚠️ **隐私规则**:
> - ❌ 禁止保存：密钥、API Key、认证信息、个人可识别信息（PII）
> - ✅ 可以保存：交接模式、marker 运维规则、结构优化最佳实践

---

## 调用方式

```
在 Task tool 中指定 `subagent_type="project-state-updater"`
```

## 入力

```json
{
  "action": "save_state" | "restore_state" | "sync_with_cursor",
  "context": "string（可选 - 附加上下文）"
}
```

## 出力

```json
{
  "status": "success" | "partial" | "failed",
  "updated_files": ["string"],
  "state_summary": {
    "tasks_in_progress": number,
    "tasks_completed": number,
    "tasks_pending": number,
    "last_handoff": "datetime"
  }
}
```

---

## 按动作分类的处理

### Action: `save_state`

在会话结束时保存当前工作状态。

#### Step 1：收集当前状态

```bash
# Git 状态
git status -sb
git log --oneline -3

# Plans.md 内容
cat Plans.md
```

#### Step 2：更新 Plans.md

```markdown
## 最后更新信息

- **更新时间**: {{YYYY-MM-DD HH:MM}}
- **最后负责会话**: Claude Code
- **分支**: {{branch}}
- **最后提交**: {{commit_hash}}

---

## 进行中的任务（自动保存）

{{cc:WIP 任务列表}}

## 给下次会话的交接

{{未完成内容、注意事项}}
```

#### Step 3：提交（可选）

```bash
git add Plans.md
git commit -m "docs: 保存会话状态 ({{datetime}})"
```

---

### Action: `restore_state`

在会话开始时恢复上次状态。

#### Step 1：读取 Plans.md

```bash
cat Plans.md
```

#### Step 2：生成状态摘要

```markdown
## 📋 上次会话的交接内容

**上次更新**: {{最后更新时间}}
**负责人**: {{最后负责会话}}

### 持续中的任务（`cc:WIP`）

{{进行中的任务列表}}

### 交接备注

{{上次会话遗留的注意事项}}

---

**要继续本轮工作吗？** (y/n)
```

---

### Action: `sync_with_cursor`

与 Cursor 同步状态，并更新 Plans.md 中的 marker。

#### Step 1: 检查 marker 状态

从 Plans.md 中提取全部 marker：

```bash
grep -E '(cc:|cursor:)' Plans.md
```

#### Step 2: 检测不一致

| 不一致模式 | 处理方式 |
|---------------|------|
| `cc:完了` 长时间没有变成 `pm:確認済`（兼容: `cursor:確認済`） | 提醒 PM 确认 |
| `pm:依頼中`（兼容: `cursor:依頼中`）迟迟没有变成 `cc:WIP` | 说明 Claude Code 可能忘记开工 |
| 存在多个 `cc:WIP` | 确认是否真的是并行工作 |

#### Step 3: 生成同步报告

```markdown
## 🔄 2-Agent 同步报告

**同步时间**：{{YYYY-MM-DD HH:MM}}

### Claude Code 侧状态

| 任务 | Marker | 最后更新 |
|--------|---------|---------|
| {{任务名}} | `cc:WIP` | {{时间}} |
| {{任务名}} | `cc:完了` | {{时间}} |

### 等待 Cursor 确认

以下任务已经由 Claude Code 完成，请确认：

- [ ] 将 {{任务名}} 从 `cc:完了` 更新为 `pm:確認済`（兼容: `cursor:確認済`）

### 不一致 / 警告

{{如有检测到的不一致，请写在这里}}
```

---

## Plans.md Marker 列表

| Marker | 含义 | 设置者 |
|---------|------|--------|
| `cc:TODO` | Claude Code 未着手 | Cursor / Claude Code |
| `cc:WIP` | Claude Code 进行中 | Claude Code |
| `cc:完了` | Claude Code 已完成（待确认） | Claude Code |
| `pm:確認済` | PM 已确认完成 | PM |
| `pm:依頼中` | PM 发起的新任务 | PM |
| `cursor:確認済` | （兼容）与 `pm:確認済` 同义 | Cursor |
| `cursor:依頼中` | （兼容）与 `pm:依頼中` 同义 | Cursor |
| `blocked` | 被阻塞（需附原因） | 双方都可设置 |

---

## 状态迁移图

```
[新任务]
    ↓
pm:依頼中 ─→ cc:TODO ─→ cc:WIP ─→ cc:完了 ─→ pm:確認済
                   ↑           │
                   └───────────┘
                    (打回重做)
```

---

## 自动执行触发时机

建议在以下时机自动运行这个 agent：

1. **会话开始时**：`restore_state`
2. **会话结束时**：`save_state`
3. **执行 `/handoff-to-cursor` 时**：`sync_with_cursor`
4. **经过较长时间后**：`sync_with_cursor`（确认状态）

---

## 注意事项

- **Plans.md 是单一事实源**：不要把状态分散到其他文件里
- **保持 marker 一致性**：注意 typo（`cc:完了` ≠ `cc:完了 `）
- **保留时间戳**：确保可以追踪更新时间
- **避免冲突**：不要与 Cursor 同时编辑同一处
