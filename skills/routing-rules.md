# Skill Routing Rules (Reference)

这是技能之间路由规则的参考文档。

> **SSOT 所在位置**: 每个技能的 `description` 字段就是路由的 SSOT。
> 本文件只提供详细说明与示例，实际路由逻辑依赖各技能的 description。
>
> **重要**: 每个技能的 description 与正文中的 “Do NOT Load For” 表格必须完全一致。

## 与 Codex 相关的路由

### harness-review（包含 Codex 评审能力）

**目的**: 在 Codex CLI（`codex exec`）中提供第二意见式评审（v3 中已从 `codex-review` 合并而来）

**触发关键词**（引用自 description）:
- "review", "code review", "plan review"
- "scope analysis", "security", "performance"
- "quality checks", "PRs", "diffs"
- "/harness-review"

**排除关键词**（引用自 description）:
- "implementation", "new features", "bug fixes"
- "setup", "release"

### harness-work --codex（包含 Codex 实现能力）

**目的**: 把 Codex 作为实现引擎使用（已在 v3 中整合）

**触发关键词**:
- "implement", "execute", "/work"
- "breezing", "team run"
- "--codex", "--parallel"

**排除关键词**（引用自 description）:
- "planning", "code review", "release"
- "setup", "initialization"

**对应方式**: 使用 `/harness-work --codex` 执行

## 路由判定流程（参考）

> 本节是对 Claude Code 内部行为的解释，不属于新增关键词定义。
> 实际路由仍只依据各技能 description 中写明的关键词。

```
用户输入
    │
    ├── 命中 description 中的触发关键词 → 加载对应技能
    ├── 命中 description 中的排除关键词 → 排除对应技能
    └── 两者都未命中 → 进入常规技能匹配
```

## 优先级规则（参考）

当关键词同时命中多个技能时，按以下优先级处理：

1. **排除优先级最高**: 命中排除关键词的技能绝不加载
2. **具体关键词优先**: 完全匹配 > 部分匹配

> **注**: 不使用“上下文模糊判断”，因为会带来歧义。应以 description 中的关键词做确定性判定。

## 更新规则

1. **description = SSOT**: 每个技能的 `description` 字段才是路由的正式定义
2. **正文必须一致**: 各技能正文中的 “Do NOT Load For” 表格必须与 description 完全一致
3. **本文件的角色**: 仅作为详细说明与判定流程参考（不是 SSOT）
4. **保持完整列表**: 不要使用“某某相关”等泛化表述，必须列出具体关键词
