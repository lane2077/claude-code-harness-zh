# Image Generator - Nano Banana Pro 自动生成图片

使用 Nano Banana Pro（Google DeepMind）为视频场景自动生成高质量图片。

---

## 概述

在 `/generate-video` 的场景生成阶段中，如果判定需要素材图片，就会自动执行本流程。
流程实现了一个质量保证循环：先生成 2 张 → 由 Claude 做质量判断 → 如果不合格则重新生成。

## 前提条件

- 已设置环境变量 `GOOGLE_AI_API_KEY`
- 已在 Google AI Studio 中启用 Nano Banana Pro（Gemini 3 Pro Image Preview）

---

## API 规格

> **官方文档**: [Nano Banana image generation | Gemini API](https://ai.google.dev/gemini-api/docs/image-generation)

### Endpoint

```
POST https://generativelanguage.googleapis.com/v1beta/models/gemini-3-pro-image-preview:generateContent
```

### 模型选择

| 模型 | 用途 | 最大分辨率 |
|--------|------|-----------|
| `gemini-3-pro-image-preview` | 专业质量（推荐） | 4K |
| `gemini-2.5-flash-image` | 更快、更低成本 | 1024px |

### 认证

```bash
# x-goog-api-key header（Gemini API 标准方式）
x-goog-api-key: ${GOOGLE_AI_API_KEY}
```

> **注意**: Gemini API 使用 `x-goog-api-key` header。虽然 query parameter 方式（`?key=...`）也可用，但更推荐 header 方式。

### 请求格式

```json
{
  "contents": [{
    "parts": [
      {"text": "A modern SaaS dashboard interface with clean design, showing analytics charts and user metrics, professional UI mockup, light theme"}
    ]
  }],
  "generationConfig": {
    "responseModalities": ["TEXT", "IMAGE"],
    "imageConfig": {
      "aspectRatio": "16:9",
      "imageSize": "2K"
    }
  }
}
```

> **注**: `responseModalities` 可以指定为 `["TEXT", "IMAGE"]` 或 `["IMAGE"]`。本流程为了做质量判断，还需要获取文字说明，所以会同时请求两者。

### 响应格式

```json
{
  "candidates": [{
    "content": {
      "parts": [
        {"text": "Here is the generated image of a modern SaaS dashboard..."},
        {
          "inline_data": {
            "mime_type": "image/png",
            "data": "iVBORw0KGgoAAAANS..."
          }
        }
      ]
    }
  }]
}
```

> **注**: REST API 使用 snake_case（`inline_data`, `mime_type`），而 SDK 使用 camelCase（`inlineData`, `mimeType`）。

---

## 分辨率选项

| 设置 | 分辨率 | 用途 | 预计成本 |
|------|--------|------|-----------|
| `1K` | 1024×1024 | 预览、测试 | ~$0.02/张 |
| `2K` | 2048×2048 | 标准质量 | ~$0.06/张 |
| `4K` | 4096×4096 | 高质量、专业用途 | ~$0.12/张 |

### 长宽比

| 比例 | 用途 |
|------|------|
| `16:9` | 视频场景（推荐） |
| `1:1` | 图标、Logo |
| `9:16` | 竖屏视频 |
| `4:3` | 演示文稿 |

---

## 提示词设计指南

### 基本结构

```
[主题] + [风格] + [质量要求] + [约束]
```

### 按场景类型划分的提示词模板

#### Intro / 标题场景

```
Professional product logo and title card for "{product_name}",
modern minimalist design, clean typography,
{brand_color} accent color, dark background,
cinematic quality, 4K render
```

#### UI Demo 场景（辅助图片）

```
Modern web application interface showing {feature_description},
clean UI design, light theme, subtle shadows,
professional SaaS aesthetic, mockup style,
no text labels, focus on visual hierarchy
```

#### CTA 场景

```
Call-to-action banner for {product_name},
action-oriented design, prominent button,
{brand_color} gradient, professional marketing style,
clear visual hierarchy, engaging composition
```

#### 架构 / 概念图

```
Technical architecture diagram showing {concept},
isometric illustration style, modern tech aesthetic,
clear visual flow, connected components,
professional documentation quality, clean lines
```

### 提升提示词质量的技巧

| 额外元素 | 效果 |
|---------|------|
| `professional quality` | 提升整体质量 |
| `clean design` | 减少多余元素 |
| `modern aesthetic` | 更现代的设计风格 |
| `cinematic lighting` | 更有戏剧性的光影 |
| `4K render` | 高分辨率 |
| `no text` | 不生成文字（适合后期再加字） |

### 应避免的提示词

| 不推荐写法 | 原因 |
|------------|------|
| 模糊指令 | 例如“来一张感觉不错的图”，结果会不稳定 |
| 过于复杂 | 元素过多会拉低质量 |
| 指定文字内容 | AI 生成文字质量不稳定 |
| 版权内容 | 品牌 Logo 等内容通常不能直接生成 |

---

## 执行流程

```
场景生成阶段
    │
    ├── [Step 1] 判断是否需要素材
    │   └─ 检查场景类型和是否已有素材
    │       ├── 有素材 → 跳过
    │       └── 无素材 → 进入 Step 2
    │
    ├── [Step 2] 生成提示词
    │   ├─ 根据场景信息构建提示词
    │   ├─ 反映品牌信息（颜色、风格）
    │   └─ 套用模板
    │
    ├── [Step 3] 生成图片（并行 2 张）
    │   └─ 调用 Nano Banana Pro API（并行执行 2 次）
    │       generateContent × 2（并发请求以降低延迟）
    │
    ├── [Step 4] 质量判定
    │   └─ → 参考 image-quality-check.md
    │
    ├── [Step 5] 结果处理
    │   ├── 成功 → 保存图片并接入场景
    │   └── 失败 → 进入 Step 6
    │
    └── [Step 6] 重生成循环（最多 3 次）
        ├─ 改进提示词（由 Claude 提议）
        └─ 回到 Step 3
```

---

## Bash 执行示例

### 使用 curl 调用 API

```bash
# 检查环境变量（确认是否已设置 key）
test -n "$GOOGLE_AI_API_KEY" && echo "GOOGLE_AI_API_KEY is set" || echo "GOOGLE_AI_API_KEY is not set"

# 发起图片生成请求
curl -X POST \
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-3-pro-image-preview:generateContent" \
  -H "x-goog-api-key: ${GOOGLE_AI_API_KEY}" \
  -H "Content-Type: application/json" \
  -d '{
    "contents": [{
      "parts": [
        {"text": "Modern SaaS dashboard interface, clean design, light theme, professional UI"}
      ]
    }],
    "generationConfig": {
      "responseModalities": ["TEXT", "IMAGE"],
      "imageConfig": {
        "aspectRatio": "16:9",
        "imageSize": "2K"
      }
    }
  }' \
  -o response.json

# 解码 Base64 并保存（从 parts 数组中提取图片数据）
cat response.json | jq -r '.candidates[0].content.parts[] | select(.inline_data) | .inline_data.data' | head -1 | base64 -d > out/assets/generated/image_1.png
```

> **注意**: 一次请求只会生成 1 张图片。如果需要 2 张，请执行 2 次请求。

### 图片保存位置

```
out/
└── assets/
    └── generated/
        ├── intro_1.png
        ├── intro_2.png
        ├── cta_1.png
        └── cta_2.png
```

---

## 重生成循环控制

### 最大尝试次数

```
max_attempts = 3
```

### 重生成时的提示词优化

每次尝试时，Claude 都会改进提示词：

| 尝试次数 | 优化策略 |
|------|---------|
| 第 1 次 | 使用初始提示词生成 |
| 第 2 次 | 根据质量问题调整提示词 |
| 第 3 次 | 增加更具体的指示，调整风格 |

### 生成改进后的提示词

```
上一次生成的图片因以下原因未被采用：
- {rejection_reason}

改进方案：
1. {improvement_1}
2. {improvement_2}

新的提示词：
{improved_prompt}
```

### 连续 3 次失败时的回退方案

```
⚠️ 图片生成已连续失败 3 次

场景: {scene_name}
最后的错误: {last_error}

选项：
1. “继续” → 使用占位图继续
2. “跳过” → 本场景不生成图片
3. “手动” → 由用户提供图片
```

---

## 错误处理

### API 错误

| 错误码 | 原因 | 处理方式 |
|-------------|------|------|
| `400` | 提示词不合法 | 检查提示词内容 |
| `401` | 认证失败 | 检查 API key |
| `429` | 触发限流 | 等待 60 秒后重试 |
| `500` | 服务端错误 | 等待 30 秒后重试 |

### 内容策略违规

```
⚠️ 内容策略违规

提示词违反了 Google 的策略。
请删除或修改以下内容：
- {violation_reason}

是否尝试自动修复？ (y/n)
```

### 未设置环境变量

```
⚠️ 尚未设置 GOOGLE_AI_API_KEY

设置方法：
1. 在 Google AI Studio 获取 API key
   https://ai.google.dev/aistudio

2. 设置到环境变量
   export GOOGLE_AI_API_KEY="your-api-key"

3. 或者写入 `.env.local`
   GOOGLE_AI_API_KEY=your-api-key
```

---

## 成本估算

### 每个场景的成本

```
基础成本: 2 张 × $0.12 = $0.24
最大成本（重生成 3 轮）: 6 张 × $0.12 = $0.72
```

### 每支视频的大致成本

| 视频类型 | 场景数 | 需要生成图片的场景 | 成本估算 |
|-----------|---------|---------------|-----------|
| 90 秒 teaser | 5 | 2-3 | $0.48-$0.72 |
| 3 分钟 demo | 8 | 3-4 | $0.72-$0.96 |
| 5 分钟架构讲解 | 12 | 4-6 | $0.96-$1.44 |

---

## 相关文档

- [image-quality-check.md](./image-quality-check.md) - 质量判定逻辑
- [generator.md](./generator.md) - 并行场景生成引擎
- [planner.md](./planner.md) - 场景规划器
