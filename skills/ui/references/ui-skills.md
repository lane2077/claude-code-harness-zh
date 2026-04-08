---
name: ui-skills-summary
description: "UI Skills 约束集摘要（优先保障实现质量）"
---

# UI Skills Summary

这是一组用于避免 UI 实现中常见失误的约束。

## Stack
- MUST: Tailwind CSS 默认使用原生值（只有已存在自定义或用户明确要求时才例外）
- MUST: 如果需要 JavaScript 动画，就使用 `motion/react`
- SHOULD: Tailwind 的入场 / 轻量动画优先考虑 `tw-animate-css`
- MUST: class 控制统一使用 `cn`（`clsx` + `tailwind-merge`）

## Components
- MUST: 键盘 / 焦点行为必须依赖可访问的基础组件
- MUST: 优先使用现有基础组件
- NEVER: 不要在同一个交互面里混用不同 primitive
- SHOULD: 如果兼容，优先使用 Base UI
- MUST: 纯图标按钮必须带 `aria-label`
- NEVER: 不要手写键盘 / 焦点行为（除非用户明确要求）

## Interaction
- MUST: 破坏性操作使用 AlertDialog
- SHOULD: Loading 优先使用结构化 skeleton
- NEVER: 不用 `h-screen`，改用 `h-dvh`
- MUST: fixed 元素必须考虑 `safe-area-inset`
- MUST: 错误提示要出现在操作点附近
- NEVER: 不要阻止 input/textarea 的粘贴

## Animation
- NEVER: 除非用户明确要求，否则不要额外添加动画
- MUST: 只动画化 `transform` / `opacity`
- NEVER: 不要动画化 `width/height/top/left/margin/padding`
- SHOULD: `background/color` 动画只用于局部、小型 UI
- SHOULD: 入场动画优先使用 `ease-out`
- NEVER: 反馈动画不要超过 200ms
- MUST: 循环动画在离屏时必须停止
- SHOULD: 尊重 `prefers-reduced-motion`
- NEVER: 除非明确要求，否则不要使用自定义 easing
- SHOULD: 大图或整屏区域尽量避免动画

## Typography
- MUST: 标题使用 `text-balance`
- MUST: 正文使用 `text-pretty`
- MUST: 数字使用 `tabular-nums`
- SHOULD: 信息密集的 UI 使用 `truncate` 或 `line-clamp`
- NEVER: 不要擅自修改 `tracking-*`

## Layout
- MUST: 使用固定的 `z-index` 层级，不要随意写 `z-*`
- SHOULD: 正方形尺寸优先使用 `size-*`

## Performance
- NEVER: 不要动画化大面积 `blur()` / `backdrop-filter`
- NEVER: 不要长期挂着 `will-change`
- NEVER: 不必写在 `useEffect` 里的逻辑，就直接写在 render 中

## Design
- NEVER: 除非明确要求，否则不要使用渐变
- NEVER: 禁止紫色 / 多色渐变
- NEVER: 不要把 glow 用作主要视觉线索
- SHOULD: 阴影优先使用 Tailwind 默认层级
- MUST: 空状态必须给出一个“下一步动作”
- SHOULD: 强调色控制为 1 个
- SHOULD: 优先沿用现有主题 / token，而不是新增颜色

## Sources
- https://www.ui-skills.com/
- https://agent-skills.xyz/skills/baptistearno-typebot-io-ui-skills
