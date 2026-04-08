# 演出指南 - Direction Guide

定义 generate-video 技能中视觉演出系统的使用方式与最佳实践。

---

## 概述

演出系统由以下 4 个要素组成：

| 要素 | 作用 | 控制内容 |
|------|------|---------|
| **transition** | 场景切换 | fade、slide、zoom、cut |
| **emphasis** | 元素强调 | 3 档强调 + 音效 |
| **background** | 背景设计 | 5 种背景风格 |
| **timing** | 时序调整 | 等待时间、音频偏移 |

---

## Transition（转场）

### 4 种转场

| Type | 用途 | 视觉效果 | 推荐 duration |
|------|------|---------|--------------|
| **fade** | 通用切换 | 平滑淡入 / 淡出 | 500ms (15f) |
| **slideIn** | 切换到下一个话题 | 指定方向滑入（left/right/top/bottom） | 400ms (12f) |
| **zoom** | 引导关注细节 | 放大 / 缩小 | 600ms (18f) |
| **cut** | 立即切换 | 瞬时切换 | 0ms |

### 使用指引

#### fade（淡入淡出）
- **推荐场景**: 通用切换、章节开始、平稳过渡
- **效果**: 更柔和，不会过度抢注意力
- **示例**:
  - Intro → 主体说明
  - 功能说明 → 下一个功能说明
  - CTA 前的缓冲

```json
{
  "transition": {
    "type": "fade",
    "duration_ms": 500,
    "easing": "easeInOut"
  }
}
```

#### slideIn（滑入）
- **推荐场景**: 话题切换、对比展示、步骤推进
- **效果**: 更动态，能制造“接下来还有内容”的期待
- **direction**:
  - `right`: 前进感（下一个步骤）
  - `left`: 回看过去（Before/After 里的 Before）
  - `top`: 强调重要信息的出现
  - `bottom`: 加入补充信息

```json
{
  "transition": {
    "type": "slideIn",
    "duration_ms": 400,
    "direction": "right",
    "easing": "easeOut"
  }
}
```

#### zoom（缩放）
- **推荐场景**: 展示细节、强调、表达冲击力的信息
- **效果**: 引导注意力，提升冲击感
- **示例**:
  - 展示关键数字
  - 点出问题核心
  - 强调差异化亮点

```json
{
  "transition": {
    "type": "zoom",
    "duration_ms": 600,
    "easing": "easeInOut"
  }
}
```

#### cut（硬切）
- **推荐场景**: Demo 操作、高速推进、紧张感
- **效果**: 瞬时切换，提升节奏
- **示例**:
  - UI 操作步骤之间
  - 快速演示
  - 节奏感很强的功能介绍

```json
{
  "transition": {
    "type": "cut",
    "duration_ms": 0
  }
}
```

### 按漏斗阶段推荐的转场

| 漏斗阶段 | 推荐转场 | 原因 |
|---------|---------|------|
| 认知（LP / 广告） | fade, zoom | 稳定感与冲击感兼顾 |
| 兴趣（Intro） | slideIn, fade | 更动态，更有期待感 |
| 评估（功能 Demo） | cut, slideIn | 节奏快，效率高 |
| 确信（架构说明） | fade, zoom | 适合承载细节与信任感 |
| 持续使用（Onboarding） | slideIn, cut | 适合步骤推进 |

---

## Emphasis（强调）

### 3 级强调等级

| Level | 用途 | 视觉效果 | 推荐音效 |
|-------|------|---------|-----------|
| **high** | 最重要的信息 | 大幅动画、亮色 | whoosh, chime |
| **medium** | 关键点 | 中等强度动画、强调色 | pop |
| **low** | 补充信息 | 克制的强调、浅色 | none, ding |

### 使用指南

#### high（高强调）
- **推荐场景**:
  - Hook（开头第一下冲击）
  - CTA（行动号召）
  - 差异化卖点（Differentiator）
  - 令人惊讶的结果或数字

- **视觉效果**:
  - 文本尺寸：特大
  - 颜色：鲜艳（默认：`#00F5FF` 青色）
  - 动画：scale 1.2, bounce
  - 音效：`whoosh` 或 `chime`

- **示例**:
  - "提速 3 倍" → high emphasis
  - "立即免费试用" → high emphasis

```json
{
  "emphasis": {
    "level": "high",
    "text": ["提速 3 倍"],
    "sound": "whoosh",
    "color": "#00F5FF",
    "position": "center"
  }
}
```

#### medium（中强调）
- **推荐场景**:
  - 功能说明的重点
  - 工作流步骤
  - 问题提出（Problem）
  - 解决方案（Solution）

- **视觉效果**:
  - 文本尺寸：大
  - 颜色：强调色（默认：`#FFC700` 金色）
  - 动画：scale 1.1, fade-in
  - 音效：`pop`

- **示例**:
  - "步骤 1：设置" → medium emphasis
  - "你是否遇到过这些问题？" → medium emphasis

```json
{
  "emphasis": {
    "level": "medium",
    "text": ["步骤 1：设置"],
    "sound": "pop",
    "color": "#FFC700",
    "position": "top"
  }
}
```

#### low（低强调）
- **推荐场景**:
  - 补充信息
  - 轻量介绍额外功能
  - 注释
  - 指向详细信息的链接

- **视觉效果**:
  - 文本尺寸：常规
  - 颜色：浅色（默认：`#A8DADC` 浅蓝）
  - 动画：仅 fade-in
  - 音效：`none` 或 `ding`

- **示例**:
  - "详见文档" → low emphasis
  - "还有更多功能" → low emphasis

```json
{
  "emphasis": {
    "level": "low",
    "text": ["详见文档"],
    "sound": "none",
    "color": "#A8DADC",
    "position": "bottom"
  }
}
```

### 音效选择方式

| Sound | 声音特征 | 推荐用途 |
|-------|---------|---------|
| **whoosh** | 风切声、动感强 | high emphasis、画面切换 |
| **chime** | 钟声、悦耳 | CTA、成功提示 |
| **pop** | 轻快、有弹性 | medium emphasis、按钮出现 |
| **ding** | 小铃声 | low emphasis、轻量提示 |
| **none** | 静音 | 安静的信息、连续展示 |

### 按漏斗阶段推荐的强调强度

| 漏斗阶段 | 主要强调 | 辅助强调 |
|---------|---------|---------|
| 认知（LP / 广告） | 多用 high | 适量 medium |
| 兴趣（Intro） | 1-2 次 high | 多用 medium |
| 评估（功能 Demo） | 以 medium 为主 | low 作补充 |
| 确信（架构说明） | 适量 medium | 多用 low |
| 持续使用（Onboarding） | high 用于目标提示 | medium 用于步骤引导 |

---

## Background（背景）

### 5 种背景风格

| Type | 视觉特征 | 用途 | 颜色示例 |
|------|---------|------|---------|
| **cyberpunk** | 霓虹、网格、未来感 | 科技类、强调先进性 | `#0a0e27` + `#00f5ff` |
| **corporate** | 精致、可信、专业 | B2B、企业级 | `#1a1a2e` + `#16213e` |
| **minimal** | 简洁、干净、聚焦内容 | 解释型内容、文档型内容 | `#ffffff` + `#f0f0f0` |
| **gradient** | 多彩、动态、亲和 | B2C、轻松场景 | `#667eea` → `#764ba2` |
| **particles** | 动态粒子、充满能量 | Hook、CTA、冲击性镜头 | `#000000` + particles |

### 使用指南

#### cyberpunk（赛博朋克）
- **推荐场景**:
  - 强调技术领先感
  - 面向开发者的工具
  - AI / ML 功能介绍
  - 架构图说明

- **特点**:
  - 霓虹网格
  - Glitch 效果
  - 蓝 / 青色系

```json
{
  "background": {
    "type": "cyberpunk",
    "primaryColor": "#0a0e27",
    "secondaryColor": "#00f5ff",
    "opacity": 0.9
  }
}
```

#### corporate（企业风）
- **推荐场景**:
  - B2B 产品
  - 企业级功能
  - 强调安全性与可信度
  - 成果与案例展示

- **特点**:
  - 深蓝色系
  - 干净的渐变
  - 稳重的整体氛围

```json
{
  "background": {
    "type": "corporate",
    "primaryColor": "#1a1a2e",
    "secondaryColor": "#16213e",
    "opacity": 1
  }
}
```

#### minimal（极简）
- **推荐场景**:
  - 希望观众把注意力放在内容本身
  - 展示复杂图表或代码
  - Onboarding
  - 文档式说明

- **特点**:
  - 白 / 灰色系
  - 简洁
  - 优先保障可读性

```json
{
  "background": {
    "type": "minimal",
    "primaryColor": "#ffffff",
    "secondaryColor": "#f0f0f0",
    "opacity": 1
  }
}
```

#### gradient（渐变）
- **推荐场景**:
  - B2C 产品
  - 强调亲和感
  - Intro / CTA
  - 偏轻松的语气

- **特点**:
  - 多彩渐变
  - 柔和印象
  - 视觉上更有趣

```json
{
  "background": {
    "type": "gradient",
    "primaryColor": "#667eea",
    "secondaryColor": "#764ba2",
    "opacity": 0.95
  }
}
```

#### particles（粒子）
- **推荐场景**:
  - Hook（开场冲击）
  - CTA（行动号召）
  - 重要转折点
  - 强调能量感

- **特点**:
  - 动态粒子
  - 更强的能量感
  - 能把注意力拉到关键位置

```json
{
  "background": {
    "type": "particles",
    "primaryColor": "#000000",
    "secondaryColor": "#00f5ff",
    "opacity": 0.8
  }
}
```

### 按漏斗阶段推荐的背景

| 漏斗阶段 | 推荐背景 | 原因 |
|---------|---------|------|
| 认知（LP / 广告） | particles, gradient | 视觉冲击力更强 |
| 兴趣（Intro） | gradient, cyberpunk | 兼顾亲和感与先进感 |
| 评估（功能 Demo） | minimal, corporate | 更聚焦，也更可信 |
| 确信（架构说明） | corporate, cyberpunk | 更专业 |
| 持续使用（Onboarding） | minimal, gradient | 简洁、友好 |

---

## Timing（时机）

### 时序参数

| Parameter | 用途 | 推荐值 |
|-----------|------|--------|
| **delay_before** | 场景开始前的等待时间 | 0-15f（0-500ms） |
| **delay_after** | 场景结束后的等待时间 | 0-30f（0-1000ms） |
| **audio_start_offset** | 音频起播偏移 | 30f（1000ms，标准） |

### 使用指南

#### delay_before（开始前等待）
- **用途**:
  - 让转场后的画面稳定下来
  - 保留上一场景的余韵
  - 留出吸引注意力的短暂停顿

- **推荐值**:
  - `0f`: 转场本身已经足够
  - `5-10f`: 轻微停顿
  - `15f`: 明显停顿

```json
{
  "timing": {
    "delay_before": 10
  }
}
```

#### delay_after（结束后等待）
- **用途**:
  - 给音频结束后留一点余韵
  - 确保 CTA 有足够展示时间
  - 给观众预留阅读时间

- **推荐值**:
  - `0f`: 立刻切到下一段
  - `15-20f`: 标准余韵
  - `30f`: 适合需要认真阅读的内容

```json
{
  "timing": {
    "delay_after": 20
  }
}
```

#### audio_start_offset（音频开始偏移）
- **用途**:
  - 控制场景显示后到音频开始前的等待
  - 先让视觉稳定，再进入旁白

- **推荐值**:
  - `30f`（1000ms）: 标准，推荐默认值
  - `15f`（500ms）: 适合快节奏展开
  - `45f`（1500ms）: 适合更从容的节奏

```json
{
  "timing": {
    "audio_start_offset": 30
  }
}
```

### 音频同步的重要规则

> **重要**: 带旁白的视频必须严格遵守以下规则

1. **场景长度计算公式**:
   ```
   duration_ms = audio_start_offset + 音频长度 + delay_after
   ```

2. **提前确认音频长度**:
   ```bash
   ffprobe -v error -show_entries format=duration \
     -of default=noprint_wrappers=1:nokey=1 audio/scene.wav
   ```

3. **与转场配合时的计算**:
   ```
   场景开始 = 前一场景开始 + 前一场景长度 - 转场长度
   音频开始 = 场景开始 + audio_start_offset
   ```

4. **确保留白**:
   - 音频必须在转场开始前结束
   - 至少保证 `delay_after: 20f`

---

## 最佳实践

### 1. 按漏斗阶段组合演出

#### 90 秒 LP / 广告 Teaser（认知到兴趣）
```json
{
  "hook": {
    "transition": { "type": "zoom", "duration_ms": 600 },
    "emphasis": { "level": "high", "sound": "whoosh" },
    "background": { "type": "particles" },
    "timing": { "delay_before": 10, "delay_after": 20 }
  },
  "problem": {
    "transition": { "type": "slideIn", "direction": "right", "duration_ms": 400 },
    "emphasis": { "level": "medium", "sound": "pop" },
    "background": { "type": "gradient" },
    "timing": { "delay_before": 0, "delay_after": 15 }
  },
  "cta": {
    "transition": { "type": "zoom", "duration_ms": 600 },
    "emphasis": { "level": "high", "sound": "chime" },
    "background": { "type": "particles" },
    "timing": { "delay_before": 15, "delay_after": 30 }
  }
}
```

#### 3 分钟 Intro Demo（兴趣到评估）
```json
{
  "intro": {
    "transition": { "type": "fade", "duration_ms": 500 },
    "emphasis": { "level": "high", "sound": "whoosh" },
    "background": { "type": "gradient" },
    "timing": { "delay_before": 0, "delay_after": 20 }
  },
  "demo": {
    "transition": { "type": "cut", "duration_ms": 0 },
    "emphasis": { "level": "medium", "sound": "pop" },
    "background": { "type": "minimal" },
    "timing": { "delay_before": 0, "delay_after": 10 }
  },
  "cta": {
    "transition": { "type": "fade", "duration_ms": 500 },
    "emphasis": { "level": "high", "sound": "chime" },
    "background": { "type": "gradient" },
    "timing": { "delay_before": 10, "delay_after": 30 }
  }
}
```

### 2. 合理使用音效

**规则**:
- 一支视频中的音效最多 **5-7 次**
- 连续场景中要克制使用音效（避免观众麻木）
- high emphasis 必须配音效
- medium emphasis 视情况使用
- low emphasis 原则上保持静音

### 3. 背景的一致性

**规则**:
- 一支视频中的背景类型控制在 **2-3 种**
- 以 section 为单位保持统一（同一 section 内使用同类背景）
- 只有 Hook / CTA 允许使用特殊背景（particles）

### 4. 转场节奏

**规则**:
- 不要连续 3 次以上使用同一种转场
- 把快切（cut）和缓和型转场（fade / zoom）混合使用
- section 开头推荐用 fade 或 zoom

### 5. 强调等级分配

**规则（以 90 秒视频为例）**:
- high: 2-3回（Hook, Differentiator, CTA）
- medium: 5-8 次（主要信息）
- low: 適宜（補足情報）

---

## 设计检查清单

设计场景演出时，请确认以下内容：

### 转场
- [ ] 是否选择了符合场景目的的转场
- [ ] 是否避免连续重复使用同一种转场
- [ ] `duration_ms` 是否合理（fade: 500ms, slideIn: 400ms, zoom: 600ms）

### 强调
- [ ] 强调等级是否合理（high 只用于最重要的信息）
- [ ] 音效使用次数是否合适（整体控制在 5-7 次以内）
- [ ] `text` 数组中是否明确指定了需要强调的关键词

### 背景
- [ ] 是否选择了符合漏斗阶段的背景类型
- [ ] section 内的背景是否保持统一
- [ ] 是否指定了 `primaryColor` 和 `secondaryColor`

### 时序
- [ ] `audio_start_offset` 是否为标准值 30f
- [ ] 场景长度是否满足 `audio_start + 音频长度 + delay_after`
- [ ] 音频是否在转场开始前结束

### 整体平衡
- [ ] 音效使用是否控制在 5-7 次以内
- [ ] 背景类型是否控制在 2-3 种以内
- [ ] high emphasis 是否控制在 2-3 次以内

---

## 相关文档

- [generator.md](./generator.md) - 并行生成流程
- [visual-effects.md](./visual-effects.md) - 视觉特效库
- [schemas/direction.schema.json](../schemas/direction.schema.json) - 演出 Schema 定义
- [schemas/emphasis.schema.json](../schemas/emphasis.schema.json) - 强调 Schema 定义
- [schemas/animation.schema.json](../schemas/animation.schema.json) - 动画 Schema 定义
