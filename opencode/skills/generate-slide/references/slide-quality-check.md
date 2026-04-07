# Slide Quality Check - 幻灯片图片质量判定

由 Claude 对 Nano Banana Pro 生成的幻灯片图片进行人工视觉判断，以保证质量。

---

## 概要

这是 `/generate-slide` 在 Step 4 中使用的质量判定逻辑。
会对每个模式（Minimalist、Infographic、Hero Visual）的 2 张图片进行评估，并选出最佳 1 张。

---

## 判定流程

```
按模式接收 2 张图片
    |
    +--[Step 1] 分别评估每张图片
    |   +-- 按幻灯片专属 5 项标准打分
    |   +-- 每项按 1-5 分评分
    |   +-- 计算总分（加权平均）
    |
    +--[Step 2] 模式内比较
    |   +-- 两张都 ≥3 分 → 采用分数更高的一张
    |   +-- 只有一张 ≥3 分 → 采用那一张
    |   +-- 两张都 ≤2 分 → 进入再生成
    |
    +--[Step 3] 判断是否再生成
        +-- 两张都不合格 → 优化 Prompt 后再生成（最多 3 次）
        +-- 达到重试上限 → 向用户汇报
```

---

## 幻灯片专属判定标准

### 五项标准与权重

| 标准 | 权重 | 说明 | 评价点 |
|------|------|------|-------------|
| **信息传达力** | 高（x3） | 是否一张图就能说明项目特点 | 能否一眼看出项目是什么、价值主张是否清晰 |
| **布局平衡** | 高（x3） | 视觉完成度、留白运用是否合理 | 元素排列是否清晰，视线引导是否自然 |
| **文字可读性** | 中（x2） | AI 生成文字是否能读 | 无乱码、字号合适、对比度足够 |
| **专业感** | 中（x2） | 是否足够支撑商务用途 | 不廉价、配色精致、整体统一 |
| **品牌一致性** | 低（x1） | 是否符合指定颜色与语气 | 是否符合指定 tone，颜色是否没有明显跑偏 |

### 总分计算

```
总分 = (信息传达力 x 3 + 布局平衡 x 3 + 文字可读性 x 2 + 专业感 x 2 + 品牌一致性 x 1) / 11
```

### 分数定义

| 分数 | 判定 | 说明 |
|--------|------|------|
| 5 | Excellent | 几乎完美，可直接采用 |
| 4 | Good | 质量良好，可以采用 |
| 3 | Acceptable | 可接受，没有更好选择时可采用 |
| 2 | Poor | 存在明显问题，建议重生成 |
| 1 | Unacceptable | 不可使用，必须重生成 |

### 采用阈值

```
采用阈值 = 3（Acceptable 及以上）
```

---

## 按模式补充检查

### Minimalist

| 检查项 | 合格标准 |
|-------------|---------|
| 留白运用 | 留白充足，不显拥挤 |
| 排版 | 字体易读，层级清晰 |
| 简洁度 | 元素被控制在必要最小范围 |

### Infographic

| 检查项 | 合格标准 |
|-------------|---------|
| 信息结构化 | 是否有清晰的视觉分区 |
| 图标 / 图示使用 | 不只靠文字，包含视觉元素 |
| 数据可视化 | 数值和特点是否有图示表达 |

### Hero Visual

| 检查项 | 合格标准 |
|-------------|---------|
| 视觉冲击力 | 是否有抓眼的大胆视觉 |
| 标语 | 信息是否明确且易读 |
| 情绪感染力 | 是否能感性地传达项目价值 |

---

## 给 Claude 的评估 Prompt

### 单张图片评估 Prompt

````text
请评估以下幻灯片图片。

## 评估对象
- 模式: {pattern_name}（Minimalist / Infographic / Hero Visual）
- 项目: {project_name}
- 概要: {project_description}
- 期望语气: {tone}

## 评估标准（每项 1-5 分）
1. 信息传达力（高权重）— 是否一张图就能说明项目特点
2. 布局平衡（高权重）— 视觉完成度与留白运用是否合理
3. 文字可读性（中权重）— 文字是否清晰、无乱码
4. 专业感（中权重）— 是否达到商务可用水平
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

### 两张图片对比 Prompt

````text
请比较以下两张幻灯片图片，并选出更合适的一张。

## 评估对象
- 模式: {pattern_name}
- 项目: {project_name}

## 图片 1 的评估
{image_1_evaluation}

## 图片 2 的评估
{image_2_evaluation}

## 选择优先级
1. 信息传达力（最优先）
2. 专业感
3. 布局平衡

## 输出格式
```json
{
  "selected": "1" | "2",
  "reason": "选择理由",
  "comparison_notes": "对比说明"
}
```
````

---

## 模式内选图逻辑

### 基本规则

```
1. 两张都 ≥3 分:
   → 采用分数更高的一张
   → 如果同分，则按优先标准判断:
      1. 信息传达力更高的一张
      2. 专业感更强的一张
      3. 默认采用候选 1

2. 只有一张 ≥3 分:
   → 采用那一张

3. 两张都 ≤2 分:
   → 重新生成（优化 Prompt）
   → 如果达到重试上限（3 次）:
      → 先把分数较高的一张标记为“暂定采用”并报告给用户
      → 由用户选择继续还是跳过
```

### 重试控制

```
max_retries = 3（按模式分别计算）
```

| 重试轮次 | 改进策略 |
|---------|---------|
| 第 1 次 | 使用初始 Prompt 生成 |
| 第 2 次 | 根据质量问题调整，增加更具体的修饰语 |
| 第 3 次 | 大幅调整风格，并加入更明确的构图指示 |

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
    "留白运用得当",
    "项目名一眼就能读出来"
  ],
  "issues": [
    "功能列表的文字稍微偏小"
  ],
  "improvement_suggestions": [
    "增大文字尺寸，或减少功能数量"
  ]
}
```

### 模式选图结果

```json
{
  "pattern": "minimalist",
  "candidates": [
    {"id": "minimalist_1", "total_score": 4.1, "verdict": "OK"},
    {"id": "minimalist_2", "total_score": 3.5, "verdict": "OK"}
  ],
  "selected": "minimalist_1",
  "reason": "布局平衡和信息传达力更优",
  "output_path": "out/slides/selected/minimalist.png"
}
```

---

## 质量报告生成

在 Step 5 中生成 `out/slides/quality-report.md`：

```markdown
# Slide Quality Report

## 生成信息
- 项目: {project_name}
- 生成时间: {datetime}
- 宽高比: {aspect_ratio}
- 语气: {tone}

## 结果摘要

| 模式 | 候选 1 | 候选 2 | 采用结果 | 分数 | 重试 |
|---------|-------|-------|------|--------|---------|
| Minimalist | {score}/5 | {score}/5 | 候选{n} | {score}/5 | 0 次 |
| Infographic | {score}/5 | {score}/5 | 候选{n} | {score}/5 | 0 次 |
| Hero Visual | {score}/5 | {score}/5 | 候选{n} | {score}/5 | 0 次 |

## 详细评价

### Minimalist

#### 候補1 (minimalist_1.png)
- 信息传达力: {score}/5
- 布局平衡: {score}/5
- 文字可读性: {score}/5
- 专业感: {score}/5
- 品牌一致性: {score}/5
- **総合: {score}/5 — {verdict}**
- 优点: {strengths}
- 问题: {issues}

#### 候補2 (minimalist_2.png)
...

### Infographic
...

### Hero Visual
...

## 输出文件

| 文件 | 说明 |
|---------|------|
| `out/slides/selected/minimalist.png` | Minimalist 模式最佳图 |
| `out/slides/selected/infographic.png` | Infographic 模式最佳图 |
| `out/slides/selected/hero.png` | Hero Visual 模式最佳图 |
```

---

## 阈值调整

### 面向用户请求的调整

```
“更严格一点” → 把采用阈值提高到 4
“先凑合用” → 把采用阈值降到 2
“这张就行” → 跳过质量判定直接采用
```

---

## 相关文档

- [slide-generator.md](./slide-generator.md) — 图片生成逻辑
- [generate-video/references/image-quality-check.md](../../generate-video/references/image-quality-check.md) — 视频用质量判定（结构参考来源）
