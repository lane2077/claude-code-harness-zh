# Slide Quality Check - 幻灯片图片质量判定

Claude 会人工目视评估 Nano Banana Pro 生成的幻灯片图片，以保证质量。

---

## 概述

这是 `/generate-slide` 在 Step 4 中执行的质量判定逻辑。
系统会评估每种模式（Minimalist、Infographic、Hero Visual）的 2 张图片，并选出最佳 1 张。

---

## 判定流程

```
每种模式接收 2 张图片
    |
    +--[Step 1] 分别评估每张图片
    |   +-- 按幻灯片专用的 5 项标准评分
    |   +-- 每项标准按 1-5 分打分
    |   +-- 计算综合得分（加权平均）
    |
    +--[Step 2] 在同一模式内比较
    |   +-- 两张都 >= 3 分 → 选分数更高的
    |   +-- 仅 1 张 >= 3 分 → 选那 1 张
    |   +-- 两张都 <= 2 分 → 进入重生成
    |
    +--[Step 3] 判断是否重生成
        +-- 两张都 NG → 改进提示词后重生成（最多 3 次）
        +-- 达到重试上限 → 向用户报告
```

---

## 幻灯片专用判定标准

### 5 项标准与权重

| 标准 | 权重 | 说明 | 评估点 |
|------|------|------|--------|
| **信息传达力** | 高（x3） | 是否能一张图讲清项目特征 | 能否一眼看懂项目类型、价值主张是否清晰 |
| **布局平衡** | 高（x3） | 视觉完成度与留白使用是否合理 | 元素摆放是否整齐、视线引导是否自然 |
| **文本可读性** | 中（x2） | AI 生成文本是否可读 | 没有乱码、字号合适、对比度足够 |
| **专业感** | 中（x2） | 是否达到商务用途可接受质量 | 不廉价、配色成熟、整体统一 |
| **品牌一致性** | 低（x1） | 是否符合指定颜色与整体语气 | 是否沿着指定风格，没有明显跑偏 |

### 综合分计算方式

```
综合分 = (信息传达力 x 3 + 布局平衡 x 3 + 文本可读性 x 2 + 专业感 x 2 + 品牌一致性 x 1) / 11
```

### 分数定义

| 分数 | 判定 | 说明 |
|------|------|------|
| 5 | Excellent | 非常好，可直接采用 |
| 4 | Good | 良好，可采用 |
| 3 | Acceptable | 可接受，没有更好选项时可用 |
| 2 | Poor | 有明显问题，建议重生成 |
| 1 | Unacceptable | 不可用，必须重生成 |

### 采用阈值

```
采用阈值 = 3（即 Acceptable 及以上）
```

---

## 各模式的附加检查

### Minimalist

| 检查项 | 合格标准 |
|-------------|---------|
| 留白使用 | 留白足够，不显拥挤 |
| Typography | 字体易读，层级清晰 |
| 简洁性 | 元素控制在最小必要范围内 |

### Infographic

| 检查项 | 合格标准 |
|-------------|---------|
| 信息结构化 | 视觉上有明确分区 |
| 图标 / 图形使用 | 不只是文字，也包含视觉元素 |
| 数据可视化 | 数值或特征有图示表达 |

### Hero Visual

| 检查项 | 合格标准 |
|-------------|---------|
| 视觉冲击力 | 有足够抓眼的大胆画面 |
| 标语文案 | 信息清晰，易于阅读 |
| 情感传达 | 能感性地传达项目价值 |

---

## Claude 使用的判定提示词

### 图片评估提示词

````text
请评估下面这张幻灯片图片。

## 评估对象
- 模式: {pattern_name}（Minimalist / Infographic / Hero Visual）
- 项目: {project_name}
- 概要: {project_description}
- 期待语气: {tone}

## 评估标准（每项 1-5 分）
1. 信息传达力（高权重）— 是否能一张图讲清项目特征
2. 布局平衡（高权重）— 视觉完成度和留白是否合理
3. 文本可读性（中权重）— 文字是否可读，是否有乱码
4. 专业感（中权重）— 是否达到商务用途可接受质量
5. 品牌一致性（低权重）— 是否符合指定颜色与语气

## 输出格式
```json
{
  "scores": {
    "information_delivery": 1-5,
    "layout_balance": 1-5,
    "text_readability": 1-5,
    "professionalism": 1-5,
    "brand_consistency": 1-5
  },
  "total_score": 1-5,
  "verdict": "OK" | "NG",
  "strengths": ["优点1", "优点2"],
  "issues": ["问题1", "问题2"],
  "improvement_suggestions": ["改进建议1", "改进建议2"]
}
```
````

### 两张图片对比提示词

````text
请比较下面两张幻灯片图片，并选出更合适的一张。

## 评估对象
- 模式: {pattern_name}
- 项目: {project_name}

## 图片 1 的评估
{image_1_evaluation}

## 图片 2 的评估
{image_2_evaluation}

## 选择优先级
1. 信息传达力（最高优先级）
2. 专业感
3. 布局平衡

## 输出格式
```json
{
  "selected": "1" | "2",
  "reason": "选择理由",
  "comparison_notes": "对比细节"
}
```
````

---

## 模式内选出逻辑

### 基本规则

```
1. 两张都 >= 3 分:
   → 采用分数更高的一张
   → 如果同分，则按以下优先级判断:
      1. 信息传达力更高
      2. 专业感更高
      3. 默认采用候选 1

2. 只有 1 张 >= 3 分:
   → 采用达到 3 分以上的那一张

3. 两张都 <= 2 分:
   → 重生成（改进提示词）
   → 如果达到重试上限（3 次）:
      → 将分数更高的一张作为“暂定采用”结果汇报给用户
      → 由用户选择继续或跳过
```

### 重试控制

```
max_retries = 3（按模式分别计算）
```

| 重试次数 | 改进策略 |
|---------|---------|
| 第 1 次 | 用初始提示词生成 |
| 第 2 次 | 反映质量问题，增加更具体的修饰语 |
| 第 3 次 | 大幅调整风格，给出更具体的构图指示 |

---

## 判定结果结构

### 单张评估结果

```json
{
  "image_id": "minimalist_1",
  "pattern": "minimalist",
  "scores": {
    "information_delivery": 4,
    "layout_balance": 5,
    "text_readability": 3,
    "professionalism": 4,
    "brand_consistency": 4
  },
  "total_score": 4.1,
  "verdict": "OK",
  "strengths": [
    "留白处理得很好",
    "项目名一眼就能读懂"
  ],
  "issues": [
    "功能列表文字略小"
  ],
  "improvement_suggestions": [
    "增大文字尺寸，或减少功能点数量"
  ]
}
```

### 模式选出结果

```json
{
  "pattern": "minimalist",
  "candidates": [
    {"id": "minimalist_1", "total_score": 4.1, "verdict": "OK"},
    {"id": "minimalist_2", "total_score": 3.5, "verdict": "OK"}
  ],
  "selected": "minimalist_1",
  "reason": "布局平衡和信息传达力更优秀",
  "output_path": "out/slides/selected/minimalist.png"
}
```

---

## 生成质量报告

在 Step 5 中生成 `out/slides/quality-report.md`：

```markdown
# Slide Quality Report

## 生成信息
- 项目: {project_name}
- 生成日時: {datetime}
- 宽高比: {aspect_ratio}
- 风格语气: {tone}

## 结果摘要

| 模式 | 候选 1 | 候选 2 | 采用结果 | 分数 | 重试 |
|---------|-------|-------|------|--------|---------|
| Minimalist | {score}/5 | {score}/5 | 候选 {n} | {score}/5 | 0 次 |
| Infographic | {score}/5 | {score}/5 | 候选 {n} | {score}/5 | 0 次 |
| Hero Visual | {score}/5 | {score}/5 | 候选 {n} | {score}/5 | 0 次 |

## 详细评估

### Minimalist

#### 候选 1 (minimalist_1.png)
- 信息传达力: {score}/5
- 布局平衡: {score}/5
- 文本可读性: {score}/5
- 专业感: {score}/5
- 品牌一致性: {score}/5
- **综合: {score}/5 — {verdict}**
- 优点: {strengths}
- 问题: {issues}

#### 候选 2 (minimalist_2.png)
...

### Infographic
...

### Hero Visual
...

## 输出文件

| 文件 | 说明 |
|---------|------|
| `out/slides/selected/minimalist.png` | Minimalist 模式最佳结果 |
| `out/slides/selected/infographic.png` | Infographic 模式最佳结果 |
| `out/slides/selected/hero.png` | Hero Visual 模式最佳结果 |
```

---

## 阈值调整

### 响应用户请求

```
“更严格一点” → 将采用阈值提高到 4
“先凑合用吧” → 将采用阈值降低到 2
“这张就可以” → 跳过质量判定并直接采用
```

---

## 相关文档

- [slide-generator.md](./slide-generator.md) — 图片生成逻辑
- [generate-video/references/image-quality-check.md](../../generate-video/references/image-quality-check.md) — 视频质量判定（作为结构参考）
