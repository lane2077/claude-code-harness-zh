# 演出指南 - Direction Guide

本文定义 `generate-video` 技能中视觉演出系统的使用方式与最佳实践。

---

## 概览

演出系统由以下 4 个要素组成：

| 要素 | 作用 | 控制内容 |
|------|------|---------|
| **transition** | 场景切换 | 淡入淡出、滑动、缩放、切镜 |
| **emphasis** | 元素强调 | 3 级强调 + 音效 |
| **background** | 背景设计 | 5 种背景风格 |
| **timing** | 时序调整 | 等待时间、音频偏移 |

---

## Transition（转场）

### 4 种转场类型

| Type | 用途 | 视觉效果 | 建议时长 |
|------|------|---------|--------------|
| **fade** | 通用切换 | 平滑淡入 / 淡出 | 500ms (15f) |
| **slideIn** | 转入下一个话题 | 指定方向滑入（left/right/top/bottom） | 400ms (12f) |
| **zoom** | 引导关注细节 | 放大 / 缩小 | 600ms (18f) |
| **cut** | 即时切换 | 直接切镜 | 0ms |

### 使用指引

#### fade（淡入淡出）
- **推荐场景**：通用切换、章节开头、需要平稳过渡时
- **效果**：视觉柔和，不会过度抢走注意力
- **示例**：
  - 开场 → 主体说明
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
- **推荐场景**：话题切换、对比展示、步骤推进
- **效果**：更动态，能强化对下一段内容的期待
- **direction**:
  - `right`: 向前推进感（下一个步骤）
  - `left`: 回看过去（Before/After 里的 Before）
  - `top`: 重要信息登场
  - `bottom`: 添加补充信息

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
- **推荐场景**：展示细节、强调重点、突出冲击性信息
- **效果**：引导注意力，增强冲击感
- **示例**：
  - 展示关键数字
  - 点出问题核心
  - 强调差异化卖点

```json
{
  "transition": {
    "type": "zoom",
    "duration_ms": 600,
    "easing": "easeInOut"
  }
}
```

#### cut（切镜）
- **推荐场景**：演示操作、高速推进、制造紧张感
- **效果**：瞬间切换，提升节奏
- **示例**：
  - UI 操作步骤之间
  - 高速演示
  - 节奏感强的功能介绍

```json
{
  "transition": {
    "type": "cut",
    "duration_ms": 0
  }
}
```

### 按漏斗阶段推荐的转场

| 漏斗阶段 | 推荐转场 | 理由 |
|-------------|-------------------|------|
| 认知（LP / 广告） | fade, zoom | 稳定感 + 冲击力 |
| 兴趣（Intro） | slideIn, fade | 动态感 + 期待感 |
| 评估（功能演示） | cut, slideIn | 节奏快、效率高 |
| 确信（架构解说） | fade, zoom | 适合细节与可信度 |
| 持续使用（上手引导） | slideIn, cut | 适合步骤推进 |

---

## Emphasis（强调）

### 3 级强调等级

| Level | 用途 | 视觉效果 | 推荐音效 |
|-------|------|---------|-----------|
| **high** | 最重要消息 | 大幅动画、明亮配色 | whoosh, chime |
| **medium** | 关键点 | 中等动画、强调色 | pop |
| **low** | 补充信息 | 克制强调、浅色系 | none, ding |

### 使用指引

#### high（高强调）
- **推荐场景**:
  - Hook（开头的第一下冲击）
  - CTA（行动号召）
  - 差异化卖点
  - 令人惊讶的结果或数字

- **视觉效果**:
  - 文本大小：特大
  - 颜色：鲜艳（默认 `#00F5FF` 青色）
  - 动画：scale 1.2, bounce
  - 音效：`whoosh` 或 `chime`

- **示例**:
  - “提速 3 倍” → high emphasis
  - “立即免费试用” → high emphasis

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
  - 功能说明重点
  - 工作流步骤
  - 问题提出（Problem）
  - 解决方案（Solution）

- **视觉效果**:
  - 文本大小：大
  - 颜色：强调色（默认 `#FFC700` 金色）
  - 动画：scale 1.1, fade-in
  - 音效：`pop`

- **示例**:
  - “步骤 1：配置” → medium emphasis
  - “你是否也遇到过这种问题？” → medium emphasis

```json
{
  "emphasis": {
    "level": "medium",
    "text": ["步骤 1：配置"],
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
  - 指向详细资料的链接

- **视觉效果**:
  - 文本大小：常规
  - 颜色：较浅（默认 `#A8DADC` 浅蓝）
  - 动画：仅 fade-in
  - 音效：`none` 或 `ding`

- **示例**:
  - “详细内容请参阅文档” → low emphasis
  - “还有更多功能” → low emphasis

```json
{
  "emphasis": {
    "level": "low",
    "text": ["详细内容请参阅文档"],
    "sound": "none",
    "color": "#A8DADC",
    "position": "bottom"
  }
}
```

### 音效选择方法

| Sound | 声音特征 | 推荐用途 |
|-------|---------|---------|
| **whoosh** | 风切声、动态感强 | high emphasis、画面切换 |
| **chime** | 铃音、清亮 | CTA、成功提示 |
| **pop** | 轻快跳出感 | medium emphasis、按钮出现 |
| **ding** | 小铃声 | low emphasis、轻量提醒 |
| **none** | 静音 | 平静信息、连续展示 |

### 按漏斗阶段推荐的强调等级

| 漏斗阶段 | 主要强调 | 辅助强调 |
|-------------|---------|---------|
| 认知（LP / 广告） | high 较多 | medium 适量 |
| 兴趣（Intro） | high 1-2 次 | medium 较多 |
| 评估（功能演示） | medium 为主 | low 用于补充 |
| 确信（架构解说） | medium 适量 | low 较多 |
| 持续使用（上手引导） | high 用于目标提示 | medium 用于步骤提示 |

---

## Background（背景）

### 5 种背景风格

| Type | 视觉特征 | 用途 | 颜色示例 |
|------|---------|------|---------|
| **cyberpunk** | 霓虹、网格、未来感 | 科技类、突出先进感 | `#0a0e27` + `#00f5ff` |
| **corporate** | 精致、可信、专业 | B2B、企业级场景 | `#1a1a2e` + `#16213e` |
| **minimal** | 简洁、干净、聚焦 | 重说明、文档型内容 | `#ffffff` + `#f0f0f0` |
| **gradient** | 多彩、动态、亲和 | B2C、轻松场景 | `#667eea` → `#764ba2` |
| **particles** | 动态粒子、能量感 | Hook、CTA、冲击场面 | `#000000` + particles |

### 使用指引

#### cyberpunk（赛博朋克）
- **推荐场景**:
  - 突出技术先进性
  - 面向开发者的工具
  - 介绍 AI / ML 功能
  - 展示架构图

- **特征**:
  - 霓虹网格
  - 故障风格特效
  - 蓝 / 青色系配色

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
  - 展示成绩与案例

- **特征**:
  - 深蓝色系
  - 干净的渐变
  - 稳重氛围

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
  - 希望用户专注内容本身
  - 展示复杂图表或代码
  - 上手引导
  - 文档型说明

- **特征**:
  - 白 / 灰配色
  - 风格简洁
  - 强调可读性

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
  - 需要强调亲和感
  - 开场与 CTA
  - 轻松口吻的视频

- **特征**:
  - 色彩丰富的渐变
  - 柔和印象
  - 更有视觉趣味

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
  - Hook（开头的冲击）
  - CTA（行动号召）
  - 关键转折点
  - 需要更有能量感时

- **特征**:
  - 动态粒子
  - 能量感强
  - 适合引导注意力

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

| 漏斗阶段 | 推荐背景 | 理由 |
|-------------|---------|------|
| 认知（LP / 广告） | particles, gradient | 视觉冲击力强 |
| 兴趣（Intro） | gradient, cyberpunk | 兼顾亲和感与先进感 |
| 评估（功能演示） | minimal, corporate | 有助于聚焦和建立信任 |
| 确信（架构解说） | corporate, cyberpunk | 更显专业 |
| 持续使用（上手引导） | minimal, gradient | 简洁、友好 |

---

## Timing（时序）

### 时序参数

| Parameter | 用途 | 推荐值 |
|-----------|------|--------|
| **delay_before** | 场景开始前等待 | 0-15f（0-500ms） |
| **delay_after** | 场景结束后等待 | 0-30f（0-1000ms） |
| **audio_start_offset** | 音频开始偏移 | 30f（1000ms，标准） |

### 使用指引

#### delay_before（开始前等待）
- **用途**:
  - 转场后的视觉缓冲
  - 保留上一场景余韵
  - 留出吸引注意力的停顿

- **推荐值**:
  - `0f`: 转场本身已经足够
  - `5-10f`: 轻微停顿
  - `15f`: 更明显的停顿

```json
{
  "timing": {
    "delay_before": 10
  }
}
```

#### delay_after（结束后等待）
- **用途**:
  - 保留音频结束后的余韵
  - 给 CTA 留出展示时间
  - 给观众留出阅读时间

- **推荐值**:
  - `0f`: 立即进入下一段
  - `15-20f`: 标准留白
  - `30f`: 更充分的阅读时间

```json
{
  "timing": {
    "delay_after": 20
  }
}
```

#### audio_start_offset（音频开始偏移）
- **用途**:
  - 场景出现后，留出音频开始前的等待
  - 让视觉先稳定下来，再进入旁白

- **推荐值**:
  - `30f`（1000ms）：标准值（推荐）
  - `15f`（500ms）：适合快节奏展开
  - `45f`（1500ms）：更从容的节奏

```json
{
  "timing": {
    "audio_start_offset": 30
  }
}
```

### 音频同步的重要规则

> **重要**：带旁白的视频必须严格遵守以下规则

1. **场景长度计算公式**：
   ```
   duration_ms = audio_start_offset + 音频时长 + delay_after
   ```

2. **提前确认音频时长**：
   ```bash
   ffprobe -v error -show_entries format=duration \
     -of default=noprint_wrappers=1:nokey=1 audio/scene.wav
   ```

3. **与转场的配合**：
   ```
   场景开始 = 上一场景开始 + 上一场景长度 - 转场长度
   音频开始 = 场景开始 + audio_start_offset
   ```

4. **确保留白**：
   - 音频必须在转场开始前结束
   - 至少预留 `delay_after: 20f`

---

## 最佳实践

### 1. 按漏斗阶段组合演出

#### 90 秒 LP / 广告预告片（认知→兴趣）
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

#### 3 分钟 Intro 演示（兴趣→评估）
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

### 2. 正确使用音效

**规则**:
- 单个视频中音效最多使用 **5-7 次**
- 连续场景里要克制使用音效，避免观众疲劳
- high emphasis 必须带音效
- medium emphasis 选择性使用音效
- low emphasis 原则上保持静音

### 3. 保持背景统一性

**规则**:
- 单个视频内背景类型控制在 **2-3 种**
- 按章节统一背景（同一 section 内使用同一种背景）
- 只有 Hook / CTA 允许使用特殊背景（如 particles）

### 4. 转场节奏

**规则**:
- 同一种转场不要连续使用超过 3 次
- 将快节奏转场（cut）与缓和转场（fade/zoom）搭配使用
- 章节开头优先使用 fade 或 zoom

### 5. 强调等级分配

**规则（以 90 秒视频为例）**:
- high: 2-3 次（Hook、Differentiator、CTA）
- medium: 5-8 次（主要信息）
- low: 按需使用（补充信息）

---

## 设计检查清单

设计场景演出时请确认以下内容：

### 转场
- [ ] 是否选择了符合场景目的的转场
- [ ] 是否避免连续重复使用同一转场
- [ ] `duration_ms` 是否合理（fade: 500ms, slideIn: 400ms, zoom: 600ms）

### 强调
- [ ] 强调等级是否合理（high 只用于最重要内容）
- [ ] 音效使用次数是否合理（全片控制在 5-7 次以内）
- [ ] 是否在 `text` 数组中指定了要强调的关键词

### 背景
- [ ] 是否选择了符合漏斗阶段的背景类型
- [ ] 是否在同一 section 内统一背景
- [ ] 是否指定了 `primaryColor` 和 `secondaryColor`

### 时序
- [ ] `audio_start_offset` 是否为 30f（标准值）
- [ ] 场景长度是否满足 `audio_start + 音频时长 + delay_after`
- [ ] 音频是否在转场开始前结束

### 整体平衡
- [ ] 音效使用是否控制在 5-7 次以内
- [ ] 背景类型是否控制在 2-3 种以内
- [ ] high emphasis 是否控制在 2-3 次以内

---

## 相关文档

- [generator.md](./generator.md) - 并行生成流程
- [visual-effects.md](./visual-effects.md) - 视觉特效库
- [schemas/direction.schema.json](../schemas/direction.schema.json) - 演出 schema 定义
- [schemas/emphasis.schema.json](../schemas/emphasis.schema.json) - 强调 schema 定义
- [schemas/animation.schema.json](../schemas/animation.schema.json) - 动画 schema 定义
