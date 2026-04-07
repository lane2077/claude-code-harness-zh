---
_harness_template: rules/skill-hierarchy.md
_harness_version: 2.6.1
---

# Skill 层级结构指南

## 概要

`claude-code-harness` 的技能采用 **父技能（分类）** 与 **子技能（具体功能）** 两层结构。

```
skills/
├── impl/                      # 父技能（SKILL.md）
│   ├── SKILL.md              # 分类概览与路由说明
│   └── work-impl-feature/    # 子技能
│       └── doc.md            # 具体步骤
├── harness-review/
│   ├── SKILL.md
│   ├── code-review/
│   │   └── doc.md
│   └── security-review/
│       └── doc.md
...
```

## 必须遵守的规则

### 1. 读完父技能后，必须继续读对应子技能

用 Skill 工具启动父技能后，**必须继续 Read 与用户意图匹配的子技能（doc.md）**。

```
✅ 正确流程:
1. 用 Skill 工具启动 `impl` → 读取 SKILL.md
2. 判断用户意图（例如：实现功能）
3. 用 Read 工具读取 `work-impl-feature/doc.md`
4. 按 doc.md 中的步骤执行

❌ 错误流程:
1. 只启动 `impl`
2. 只读 SKILL.md 就开始工作（忽略子技能）
```

### 2. 如何选择子技能

| 用户意图 | 启动的技能 | 应读取的子技能 |
|---------|------------|----------------|
| “帮我实现功能” | impl | work-impl-feature/doc.md |
| “帮我做代码评审” | harness-review | code-review/doc.md |
| “做安全检查” | harness-review | security-review/doc.md |
| “帮我构建 / 验证” | verify | build-verify/doc.md |

### 3. 如果有多个子技能都适用

要么向用户确认，要么先选最相关的一个开始。

---

## 为什么重要？

- 父 SKILL.md 只负责“概览与路由”
- 具体步骤、检查清单和模式集合都写在子 `doc.md` 里
- 如果不读子技能，最终工作很容易变得不完整

---

## 与 PostToolUse Hook 的联动

使用 Skill 工具后会自动弹出提醒。
请从提醒中列出的子技能里，继续 Read 对应的那一项。
