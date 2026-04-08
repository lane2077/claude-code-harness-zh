---
name: merge-plans
description: "用于合并更新 Plans.md 的技能（保留用户任务）。当需要整合多个 Plans.md 时使用。"
allowed-tools: ["Read", "Write", "Edit"]
---

# Merge Plans Skill

更新现有 `Plans.md` 时，在保留用户任务数据的前提下
应用模板结构的技能。

---

## 目标

- 保留用户任务（🔴🟡🟢📦 各区块）
- 更新模板结构与标记定义
- 更新最后更新时间信息

---

## Plans.md 结构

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

### Step 1: 分段

```
将现有 `Plans.md` 拆分为以下区块：

1. 头部区域（`# Plans.md ... ---`）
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
  local end_markers="$3"  # 用竖线分隔的结束标记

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

# 提取各区块
TASKS_WIP=$(extract_section "$PLANS_FILE" "## 🔴" "## 🟡|## 🟢|## 📦|## 标记|---")
TASKS_TODO=$(extract_section "$PLANS_FILE" "## 🟡" "## 🔴|## 🟢|## 📦|## 标记|---")
TASKS_DONE=$(extract_section "$PLANS_FILE" "## 🟢" "## 🔴|## 🟡|## 📦|## 标记|---")
TASKS_ARCHIVE=$(extract_section "$PLANS_FILE" "## 📦" "## 🔴|## 🟡|## 🟢|## 标记|---")
```

### Step 3: 校验任务

```bash
# 确认不为空
count_tasks() {
  echo "$1" | grep -c "^\s*- \[" || echo "0"
}

WIP_COUNT=$(count_tasks "$TASKS_WIP")
TODO_COUNT=$(count_tasks "$TASKS_TODO")
DONE_COUNT=$(count_tasks "$TASKS_DONE")
ARCHIVE_COUNT=$(count_tasks "$TASKS_ARCHIVE")

echo "将保留的任务："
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

<!-- 在这里记录 cc:WIP 的任务 -->

{{TASKS_WIP}}

---

## 🟡 未开始的任务

<!-- 在这里记录 cc:TODO、pm:依赖中（兼容: cursor:依赖中）的任务 -->

{{TASKS_TODO}}

---

## 🟢 已完成任务

<!-- 在这里记录 cc:完成、pm:已确认（兼容: cursor:已确认）的任务 -->

{{TASKS_DONE}}

---

## 📦 归档

<!-- 旧的已完成任务移动到这里 -->

{{TASKS_ARCHIVE}}

---

## 标记图例

| 标记 | 含义 |
|---------|------|
| `pm:依赖中` | PM 发起的任务（兼容: cursor:依赖中） |
| `cc:TODO` | Claude Code 未开始 |
| `cc:WIP` | Claude Code 处理中 |
| `cc:完成` | Claude Code 已完成（待确认） |
| `pm:已确认` | PM 已确认完成（兼容: cursor:已确认） |
| `cursor:依赖中` | （兼容）与 pm:依赖中 同义 |
| `cursor:已确认` | （兼容）与 pm:已确认 同义 |
| `blocked` | 被阻塞（需附带原因） |

---

## 最后更新信息

- **更新时间**: {{DATE}}
- **最后负责会话**: Claude Code
- **分支**: main
- **更新类型**: 插件更新
```

---

## 空区块处理

如果任务为空，则插入默认文本：

```markdown
## 🔴 进行中的任务

<!-- 在这里记录 cc:WIP 的任务 -->

（当前无）
```

---

## 错误处理

### 无法解析 Plans.md 时

```bash
if ! validate_plans_structure "$PLANS_FILE"; then
  echo "⚠️ 无法解析 Plans.md 的结构"
  echo "将保留备份，并改用新模板"

  # 备份
  cp "$PLANS_FILE" "${PLANS_FILE}.bak.$(date +%Y%m%d%H%M%S)"

  # 使用模板
  use_template_instead=true
fi
```

### 缺少必需区块时

用模板默认内容补足缺失的区块。

---

## 输出

| 项目 | 说明 |
|------|------|
| `merge_successful` | 合并成功标记 |
| `tasks_wip_count` | 进行中任务数 |
| `tasks_todo_count` | 未开始任务数 |
| `tasks_done_count` | 已完成任务数 |
| `tasks_archive_count` | 归档任务数 |
| `backup_created` | 是否创建备份 |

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

- `update-2agent-files` - 整体更新流程
- `generate-workflow-files` - 新建生成
