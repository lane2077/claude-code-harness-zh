---
name: merge-plans
description: "用于合并更新 Plans.md 的技能，同时保留用户任务数据。适用于需要整合多个 Plans.md 的场景。"
allowed-tools: ["Read", "Write", "Edit"]
---

# Merge Plans Skill

在更新现有 Plans.md 时，保留用户任务数据，同时套用模板结构的技能。

---

## 目标

- 保留用户任务（🔴🟡🟢📦 四个区块）
- 更新模板结构和标记定义
- 更新最后修改信息

---

## Plans.md 的结构

```markdown
# Plans.md - 任务管理

> **项目**: {{PROJECT_NAME}}
> **最后更新**: {{DATE}}
> **更新者**: Claude Code

---

## 🔴 进行中的任务        ← 用户数据（保留）

## 🟡 未开始的任务        ← 用户数据（保留）

## 🟢 已完成任务          ← 用户数据（保留）

## 📦 归档                ← 用户数据（保留）

## 标记图例              ← 从模板更新

## 最后更新信息          ← 更新日期
```

---

## 合并算法

### Step 1: 拆分区块

```
把现有 Plans.md 拆成以下区块：

1. 头部（`# Plans.md ... ---`）
2. 🔴 进行中的任务（直到下一个区块）
3. 🟡 未开始的任务（直到下一个区块）
4. 🟢 已完成任务（直到下一个区块）
5. 📦 归档（直到下一个区块）
6. 标记图例（直到下一个区块）
7. 最后更新信息（直到文件末尾）
```

### Step 2: 提取任务区块

```bash
extract_section() {
  local file="$1"
  local start_marker="$2"
  local end_markers="$3"  # 以管道符分隔的结束标记

  awk -v start="$start_marker" -v ends="$end_markers" '
    BEGIN { in_section = 0; split(ends, end_arr, "|") }
    $0 ~ start { in_section = 1; next }
    in_section {
      for (i in end_arr) {
        if ($0 ~ end_arr[i]) { in_section = 0; exit }
      }
      if (in_section) print
    }
  ' "$file"
}

# 提取各个区块
TASKS_WIP=$(extract_section "$PLANS_FILE" "## 🔴" "## 🟡|## 🟢|## 📦|## 标记|---")
TASKS_TODO=$(extract_section "$PLANS_FILE" "## 🟡" "## 🔴|## 🟢|## 📦|## 标记|---")
TASKS_DONE=$(extract_section "$PLANS_FILE" "## 🟢" "## 🔴|## 🟡|## 📦|## 标记|---")
TASKS_ARCHIVE=$(extract_section "$PLANS_FILE" "## 📦" "## 🔴|## 🟡|## 🟢|## 标记|---")
```

### Step 3: 校验任务

```bash
# 确认不是空内容
count_tasks() {
  echo "$1" | grep -c "^\s*- \[" || echo "0"
}

WIP_COUNT=$(count_tasks "$TASKS_WIP")
TODO_COUNT=$(count_tasks "$TASKS_TODO")
DONE_COUNT=$(count_tasks "$TASKS_DONE")
ARCHIVE_COUNT=$(count_tasks "$TASKS_ARCHIVE")

echo "保留的任务："
echo "  进行中: $WIP_COUNT"
echo "  未开始: $TODO_COUNT"
echo "  已完成: $DONE_COUNT"
echo "  归档: $ARCHIVE_COUNT"
```

### Step 4: 生成新的 Plans.md

```markdown
# Plans.md - 任务管理

> **项目**: {{PROJECT_NAME}}
> **最后更新**: {{DATE}}
> **更新者**: Claude Code

---

## 🔴 进行中的任务

<!-- 在这里填写 `cc:WIP` 任务 -->

{{TASKS_WIP}}

---

## 🟡 未开始的任务

<!-- 在这里填写 `cc:TODO`、`pm:待处理`（兼容旧状态 `cursor:依頼中`）任务 -->

{{TASKS_TODO}}

---

## 🟢 已完成任务

<!-- 在这里填写 `cc:完了`、`pm:確認済`（兼容旧状态 `cursor:確認済`）任务 -->

{{TASKS_DONE}}

---

## 📦 归档

<!-- 较旧的已完成任务移到这里 -->

{{TASKS_ARCHIVE}}

---

## 标记图例

| 标记 | 含义 |
|---------|------|
| `pm:待处理` | PM 下发的任务（兼容旧状态 `cursor:依頼中`） |
| `cc:TODO` | Claude Code 尚未开始 |
| `cc:WIP` | Claude Code 进行中 |
| `cc:完了` | Claude Code 已完成（等待确认） |
| `pm:確認済` | PM 已确认完成（兼容旧状态 `cursor:確認済`） |
| `cursor:依頼中` | （兼容）与 `pm:待处理` 同义 |
| `cursor:確認済` | （兼容）与 `pm:確認済` 同义 |
| `blocked` | 被阻塞（需附带原因） |

---

## 最后更新信息

- **更新时间**: {{DATE}}
- **最后会话执行者**: Claude Code
- **分支**: main
- **更新类型**: 插件更新
```

---

## 空区块处理

如果任务区块为空，插入默认文本：

```markdown
## 🔴 进行中的任务

<!-- 在这里填写 `cc:WIP` 任务 -->

（当前无）
```

---

## 错误处理

### 无法解析 Plans.md 时

```bash
if ! validate_plans_structure "$PLANS_FILE"; then
  echo "⚠️ 无法解析 Plans.md 的结构"
  echo "会保留备份，并改用新模板"

  # 备份
  cp "$PLANS_FILE" "${PLANS_FILE}.bak.$(date +%Y%m%d%H%M%S)"

  # 改用模板
  use_template_instead=true
fi
```

### 缺少必需区块时

缺失的区块用模板默认内容补齐。

---

## 输出

| 项目 | 说明 |
|------|------|
| `merge_successful` | 合并是否成功 |
| `tasks_wip_count` | 进行中任务数 |
| `tasks_todo_count` | 未开始任务数 |
| `tasks_done_count` | 已完成任务数 |
| `tasks_archive_count` | 归档任务数 |
| `backup_created` | 是否创建了备份 |

---

## 使用示例

```bash
# 调用技能
merge_plans \
  --existing "./Plans.md" \
  --template "$PLUGIN_PATH/templates/Plans.md.template" \
  --output "./Plans.md" \
  --project-name "my-project" \
  --date "$(date +%Y-%m-%d)"
```

---

## 相关技能

- `update-2agent-files` - 完整更新流程
- `generate-workflow-files` - 新建生成流程
