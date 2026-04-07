---
name: ui-skills-summary
description: "UI Skills 约束集摘要（优先保证实现质量）"
---

# UI Skills Summary

这是一组用于避免 UI 实现中常见失控问题的约束。

## Stack
- MUST: Tailwind CSS 优先使用默认值（只有已有自定义或用户明确要求时例外）
- MUST: 如需 JavaScript 动画，使用 `motion/react`
- SHOULD: Tailwind 的入场 / 轻量动画优先使用 `tw-animate-css`
- MUST: class 控制统一使用 `cn`（`clsx` + `tailwind-merge`）

## Components
- MUST: 键盘 / 焦点行为要基于可访问的 primitive
- MUST: 优先使用已有 primitive
- NEVER: 不要在同一个交互面中混用不同 primitive
- SHOULD: 如果兼容，优先 Base UI
- MUST: 只有图标的按钮必须加 `aria-label`
- NEVER: 除非用户明确要求，否则不要手写键盘 / 焦点行为

## Interaction
- MUST: 破坏性操作使用 AlertDialog
- SHOULD: 加载态优先使用结构化 skeleton
- NEVER: 不要用 `h-screen`，改用 `h-dvh`
- MUST: fixed 元素要考虑 `safe-area-inset`
- MUST: 错误提示要靠近操作位置
- NEVER: 不要阻止 input / textarea 的粘贴

## Animation
- NEVER: 除非有明确要求，否则不要额外加动画
- MUST: 动画只作用于 `transform` / `opacity`
- NEVER: 不要给 `width/height/top/left/margin/padding` 做动画
- SHOULD: `background/color` 动画仅用于小范围局部 UI
- SHOULD: 入场动画优先 `ease-out`
- NEVER: 反馈动画不要超过 200ms
- MUST: 循环动画在离屏时停止
- SHOULD: 尊重 `prefers-reduced-motion`
- NEVER: 除非有明确要求，否则禁止自定义 easing
- SHOULD: 大图或整屏区域尽量避免动画

## Typography
- MUST: 标题使用 `text-balance`
- MUST: 正文使用 `text-pretty`
- MUST: 数字使用 `tabular-nums`
- SHOULD: 紧凑型 UI 用 `truncate` 或 `line-clamp`
- NEVER: 不要擅自改动 `tracking-*`

## Layout
- MUST: 使用固定的 `z-index` 级别（避免任意 `z-*`）
- SHOULD: 正方形元素优先 `size-*`

## Performance
- NEVER: 不要给大面积 `blur()` / `backdrop-filter` 做动画
- NEVER: 不要长期挂 `will-change`
- NEVER: 能写在 render 里的逻辑就不要塞进 `useEffect`

## Design
- NEVER: 除非明确要求，否则禁用渐变
- NEVER: 禁用紫色 / 多色渐变
- NEVER: 不要把 glow 当成主要提示手段
- SHOULD: 阴影优先使用 Tailwind 默认级别
- MUST: 空状态里必须给出“下一步动作”
- SHOULD: 强调色尽量只保留 1 个
- SHOULD: 优先复用现有主题 / token，而不是新增颜色

## Sources
- https://www.ui-skills.com/
- https://agent-skills.xyz/skills/baptistearno-typebot-io-ui-skills
