---
name: principles
description: "提供开发原则、指导方针和面向 VibeCoder 的引导。用户提到原则、指南、安全或 diff-aware editing 时使用。不要用于实际实现，真正写代码时请改用实现类技能。"
description-en: "Provides development principles, guidelines, and VibeCoder guidance. Use when user mentions principles, guidelines, safety, or diff-aware editing. Do not use for actual implementation—use the impl skill instead."
description-zh: "提供开发原则、指导方针和面向 VibeCoder 的引导。用户提到原则、指南、安全或 diff-aware editing 时使用。不要用于实际实现，真正写代码时请改用实现类技能。"
description-ja: "提供开发原则、指导方针和面向 VibeCoder 的引导。用户提到原则、指南、安全或 diff-aware editing 时使用。不要用于实际实现，真正写代码时请改用实现类技能。"
allowed-tools: ["Read"]
user-invocable: false
---

# Principles Skills

这是一组提供开发原则与指导方针的技能集合。

## 功能详情

| 功能 | 详情 |
|------|------|
| **基本原则** | See [references/general-principles.md](${CLAUDE_SKILL_DIR}/references/general-principles.md) |
| **差异编辑** | See [references/diff-aware-editing.md](${CLAUDE_SKILL_DIR}/references/diff-aware-editing.md) |
| **上下文读取** | See [references/repo-context-reading.md](${CLAUDE_SKILL_DIR}/references/repo-context-reading.md) |
| **VibeCoder** | See [references/vibecoder-guide.md](${CLAUDE_SKILL_DIR}/references/vibecoder-guide.md) |

## 执行步骤

1. 先对用户请求进行分类
2. 再从上面的“功能详情”中读取合适的参考文件
3. 按照参考内容进行应用
