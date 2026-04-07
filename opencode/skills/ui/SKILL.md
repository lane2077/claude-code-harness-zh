---
name: ui
description: "生成 UI 组件和反馈表单。用户提到组件、UI、Hero 区块、表单、反馈或联系请求时使用。不要用于：认证功能、后端实现、数据库操作或业务逻辑。"
description-en: "Generates UI components and feedback forms. Use when user mentions components, UI, hero sections, forms, feedback, or contact requests. Do NOT load for: authentication features, backend implementation, database operations, or business logic."
description-zh: "生成 UI 组件和反馈表单。用户提到组件、UI、Hero 区块、表单、反馈或联系请求时使用。不要用于：认证功能、后端实现、数据库操作或业务逻辑。"
description-ja: "生成 UI 组件和反馈表单。用户提到组件、UI、Hero 区块、表单、反馈或联系请求时使用。不要用于：认证功能、后端实现、数据库操作或业务逻辑。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
user-invocable: false
---

# UI Skills

这是一组负责生成 UI 组件和表单的技能。

## 约束优先级与应用条件

1. 默认优先应用 `${CLAUDE_SKILL_DIR}/references/ui-skills.md` 中的约束。
2. 只有在用户**明确**提出“更尖锐 / 更独特 / 更强表达 / 更强化品牌感”等要求时，才应用 `${CLAUDE_SKILL_DIR}/references/frontend-design.md`。
3. UI Skills 的 MUST/NEVER 原则上保持不变。但**只有用户明确要求时**，才允许以下例外：
   - 渐变、发光、强装饰
   - 动画（新增或强化）
   - 自定义 easing

## 功能详情

| 功能 | 详情 |
|------|------|
| **约束集** | See [references/ui-skills.md](${CLAUDE_SKILL_DIR}/references/ui-skills.md) / [references/frontend-design.md](${CLAUDE_SKILL_DIR}/references/frontend-design.md) |
| **组件生成** | See [references/component-generation.md](${CLAUDE_SKILL_DIR}/references/component-generation.md) |
| **反馈表单** | See [references/feedback-forms.md](${CLAUDE_SKILL_DIR}/references/feedback-forms.md) |

## 执行步骤

1. **应用约束集**（按优先级执行）
2. **质量判定门**（Step 0）
3. 对用户请求进行分类
4. 从上面的“功能详情”读取合适的参考文件
5. 按参考内容生成

### Step 0: 质量判定门（a11y 清单）

在生成 UI 组件时，要保证可访问性：

```markdown
♿ 可访问性检查清单

建议生成的 UI 满足以下要求：

### 必须项
- [ ] 图片要设置 alt 属性
- [ ] 表单元素要关联 label
- [ ] 支持键盘操作（Tab 可切换焦点）
- [ ] 焦点状态要有明确视觉反馈

### 推荐项
- [ ] 信息传达不能只靠颜色
- [ ] 文本对比度至少 4.5:1
- [ ] 正确使用 `aria-label` / `aria-describedby`
- [ ] 标题结构（h1 → h2 → h3）要逻辑清晰

### 交互元素
- [ ] 按钮标签要具体（不要只写“详情”，而要写“查看产品详情”）
- [ ] Modal / Dialog 要有焦点陷阱
- [ ] 错误消息要能被屏幕阅读器读出
```

### 面向 VibeCoder

```markdown
♿ 为了让任何人都能使用

1. **给图片加说明**
   - 不要只写“商品图片”，而要写“红色运动鞋，正面视角”

2. **可点击区域也要支持键盘操作**
   - 用 Tab 移动，用 Enter 触发

3. **不要只靠颜色传达信息**
   - 不能只有“红色=错误”，还要加图标和文本
```
