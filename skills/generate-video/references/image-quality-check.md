# Image Quality Check - 由 Claude 进行图片质量判定

由 Claude 对 Nano Banana Pro 生成的图片进行目视判断，以保证质量。

---

## 概述

这是 `image-generator.md` 第 4 步中使用的质量判定逻辑。
Claude 会分析 2 张生成图片，并判断采用或不采用。

## 判定流程

```
接收 2 张图片
    │
    ├── [Step 1] 分别评估每张图片
    │   ├─ 基础质量检查
    │   ├─ 场景适配度检查
    │   └─ 品牌一致性检查
    │
    ├── [Step 2] 汇总判定结果
    │   ├── 两张都 OK → 进入 Step 3
    │   ├── 仅 1 张 OK → 采用该图
    │   └── 两张都 NG → 重新生成
    │
    └── [Step 3] 从 2 张图中选出最优者
        ├─ 对比评估
        └─ 决定采用图片
```

---

## 判定标准

### 1. 基础质量检查

| 检查项 | 合格标准 | NG 示例 |
|-------------|---------|------|
| **清晰度** | 无模糊、无明显噪点 | 失焦、噪点过重 |
| **构图** | 画面平衡 | 偏斜、裁切、不自然布局 |
| **色调** | 自然且一致 | 色块不均、饱和度异常 |
| **伪影** | 无明显生成噪声 | 扭曲、重复纹理 |
| **分辨率** | 达到指定分辨率 | 分辨率不足、放大失真 |

### 2. 场景适配度检查

| 检查项 | 合格标准 | NG 示例 |
|-------------|---------|------|
| **主题一致** | 正确表达提示词主题 | 出现无关内容 |
| **风格一致** | 符合指定风格 | 风格不匹配 |
| **用途适配** | 适合该场景用途 | 不适合视频的构图 |
| **文本质量** | 若包含文字，应可读 | 乱码、不自然文字 |

### 3. 品牌一致性检查

| 检查项 | 合格标准 | NG 示例 |
|-------------|---------|------|
| **配色方案** | 与品牌颜色协调 | 色彩不一致 |
| **语气** | 看起来专业 | 过于随意、廉价感重 |
| **一致性** | 与其他场景保持统一 | 风格显得突兀 |

---

## 评分规则

### 分数定义

| 分数 | 判定 | 说明 |
|--------|------|------|
| 5 | Excellent | 完美，可直接采用 |
| 4 | Good | 良好，可以采用 |
| 3 | Acceptable | 可接受，没有更好选择时可采用 |
| 2 | Poor | 存在问题，建议重生成 |
| 1 | Unacceptable | 不可使用，必须重生成 |

### 採用閾値

```
採用閾値 = 3（Acceptable以上）
```

### 2 张图比较时的选择逻辑

```
如果两张图都高于阈值：
  → 采用分数更高的那张
  → 如果同分，则按以下顺序判断：
     1. 场景适配度更高者
     2. 品牌一致性更高者
     3. 默认采用第 1 张
```

---

## Claude 的判定提示词

### 图片评估提示词

````text
请评估以下图片。

## 评估对象
- 场景: {scene_name}
- 用途: {scene_purpose}
- 期望风格: {expected_style}
- 品牌颜色: {brand_colors}

## 评估标准
1. 基础质量（清晰度、构图、色调、伪影）
2. 场景适配度（主题、风格、用途）
3. 品牌一致性（颜色、语气、一致性）

## 出力形式
```json
{
  "score": 1-5,
  "verdict": "OK" | "NG",
  "strengths": ["优点1", "优点2"],
  "issues": ["问题1", "问题2"],
  "improvement_suggestions": ["改进建议1", "改进建议2"]
}
```
````

### 两图比较提示词

````text
请比较以下两张图片，并选择更合适的一张。

## 评估对象
- 场景: {scene_name}
- 用途: {scene_purpose}

## 图片 A 的评估
{image_a_evaluation}

## 图片 B 的评估
{image_b_evaluation}

## 出力形式
```json
{
  "selected": "A" | "B",
  "reason": "选择理由",
  "comparison_notes": "对比细节"
}
```
````

---

## 判定结果结构

### 单张评估结果

```json
{
  "image_id": "intro_1",
  "score": 4,
  "verdict": "OK",
  "evaluation": {
    "basic_quality": {
      "sharpness": 5,
      "composition": 4,
      "color": 4,
      "artifacts": 5
    },
    "scene_fit": {
      "subject_match": 4,
      "style_match": 4,
      "purpose_fit": 4
    },
    "brand_consistency": {
      "color_scheme": 4,
      "tone": 4,
      "coherence": 4
    }
  },
  "strengths": [
    "设计干净",
    "配色合适"
  ],
  "issues": [
    "右侧留白略多"
  ],
  "improvement_suggestions": [
    "把构图稍微向中间收拢"
  ]
}
```

### 对比选择结果

```json
{
  "scene": "intro",
  "candidates": [
    {"id": "intro_1", "score": 4, "verdict": "OK"},
    {"id": "intro_2", "score": 3, "verdict": "OK"}
  ],
  "selected": "intro_1",
  "reason": "构图与色彩平衡更好",
  "output_path": "out/assets/generated/intro_selected.png"
}
```

---

## NG 时的重生成指示

### 生成改进提示词

```
上一轮生成的图片未被采用。

## 问题点
{issues}

## 改进建议
{improvement_suggestions}

## 修正提示词
请生成一版已经改进以下问题的提示词：
1. {improvement_1}
2. {improvement_2}
```

### 重生成时的调整策略

| 问题类别 | 调整策略 |
|-------------|---------|
| 构图问题 | 增加 `centered composition`, `balanced layout` |
| 色彩问题 | 增加更具体的颜色指定（HEX） |
| 风格不一致 | 把风格要求写得更具体 |
| 文本质量差 | 增加 `no text`，文字后期再叠加 |
| 整体质量低 | 增加 `high quality`, `4K`, `detailed` |

---

## 执行示例

### 用 Read 工具读取图片

```
Claude 通过 Read 工具读取图片：

Read:
  file_path: "out/assets/generated/intro_1.png"

Read:
  file_path: "out/assets/generated/intro_2.png"
```

### 执行评估

```
正在评估图片...

📊 评估结果:

| 图片 | 分数 | 判定 | 主要评价 |
|------|--------|------|---------|
| intro_1 | 4/5 | ✅ OK | 构图良好，色调统一 |
| intro_2 | 3/5 | ✅ OK | 略暗，构图有些偏 |

🎯 选择: intro_1
理由: 整体平衡性和亮度更好
```

### NG 时的输出示例

```
📊 评估结果:

| 图片 | 分数 | 判定 | 主要问题 |
|------|--------|------|---------|
| cta_1 | 2/5 | ❌ NG | 文字崩坏 |
| cta_2 | 2/5 | ❌ NG | 颜色过暗 |

⚠️ 两张图片都没有达到标准

改进建议:
1. 在提示词中加入 `no text`（文字后期再叠加）
2. 加入 `bright colors`, `light background`

正在执行重生成...（第 2/3 次）
```

---

## 跳过判定

### 强制采用

```
如果用户说“这张图就可以”：
→ 直接跳过质量判定并采用
```

### 阈值调整

```
如果用户说“更严格一点”：
→ 将采用阈值提高到 4

如果用户说“先凑合用”：
→ 将采用阈值降到 2
```

---

## 相关文档

- [image-generator.md](./image-generator.md) - Nano Banana Pro API 客户端
- [generator.md](./generator.md) - 并行场景生成引擎
