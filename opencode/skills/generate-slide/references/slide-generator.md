# Slide Generator - Nano Banana Pro 幻灯片图片生成

使用 Nano Banana Pro（Google DeepMind）自动生成项目介绍用幻灯片图片。

---

## 概要

这是 `/generate-slide` 在 Step 3 中使用的图片生成逻辑。
会分别为 3 种设计模式各生成 2 张图片，再通过质量检查选出每种模式的最佳 1 张。

## 前提条件

- 已设置 `GOOGLE_AI_API_KEY` 环境变量
- 已在 Google AI Studio 中启用 Nano Banana Pro（Gemini 3 Pro Image Preview）

---

## API 规格

> **通用规格**: 使用与 `generate-video/references/image-generator.md` 相同的 Nano Banana Pro API。

### Endpoint

```
POST https://generativelanguage.googleapis.com/v1beta/models/gemini-3-pro-image-preview:generateContent
```

### 认证

```bash
x-goog-api-key: ${GOOGLE_AI_API_KEY}
```

### 请求格式

```json
{
  "contents": [{
    "parts": [
      {"text": "<slide prompt here>"}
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

### 响应格式

```json
{
  "candidates": [{
    "content": {
      "parts": [
        {"text": "Description of the generated slide..."},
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

---

## 默认设置

| 设置 | 值 | 说明 |
|------|-----|------|
| 模型 | `gemini-3-pro-image-preview` | 专业质量（推荐） |
| 宽高比 | `16:9` | 演示文稿标准比例 |
| 分辨率 | `2K` | 2048px，标准质量 |
| responseModalities | `["TEXT", "IMAGE"]` | 文字说明 + 图片 |

### 宽高比选项

| 比例 | 用途 |
|------|------|
| `16:9` | 幻灯片 / 屏幕展示（推荐） |
| `4:3` | 传统演示比例 |
| `1:1` | 社媒发布、图标用 |

---

## 三种设计模式

### Pattern A: Minimalist

**概念**: 以留白和排版为主，呈现精致感。

**提示词模板**:

```
Create a minimalist project introduction slide for "{project_name}".

Project description: {project_description}
Key features: {features}

Design style:
- Clean whitespace-dominant layout
- Typography-driven hierarchy with bold project name
- Subtle accent color: {accent_color}
- {tone} aesthetic
- No cluttered elements, elegant simplicity
- Professional presentation quality, 2K resolution

Important: This is a single slide image, not a deck. Focus on clear visual hierarchy with the project name prominent and key value proposition visible.
```

**视觉示意**:
```
+------------------------------------------+
|                                          |
|                                          |
|        PROJECT NAME                      |
|        _______________                   |
|                                          |
|        One-line description              |
|                                          |
|        * Feature 1                       |
|        * Feature 2                       |
|        * Feature 3                       |
|                                          |
+------------------------------------------+
```

### Pattern B: Infographic

**概念**: 强调数据与流程可视化，信息量更大但结构清晰。

**提示词模板**:

```
Create an infographic-style project introduction slide for "{project_name}".

Project description: {project_description}
Key features: {features}
Tech stack: {tech_stack}

Design style:
- Data visualization and structured layout
- Icons and visual elements for each feature
- Flow or architecture diagram elements
- Metrics and key numbers highlighted
- {tone} color palette with {accent_color} accents
- Professional infographic quality, 2K resolution

Important: This is a single slide image. Organize information visually with icons, sections, and clear data hierarchy. Make the project's value immediately understandable through visual structure.
```

**视觉示意**:
```
+------------------------------------------+
|  PROJECT NAME          [icon] [icon]     |
|  ================                        |
|                                          |
|  [Feature 1]    [Feature 2]    [Feat 3]  |
|  +----------+   +----------+   +------+  |
|  | icon     |   | icon     |   | icon |  |
|  | detail   |   | detail   |   | det  |  |
|  +----------+   +----------+   +------+  |
|                                          |
|  Tech: [TS] [Node] [React]    v1.0      |
+------------------------------------------+
```

### Pattern C: Hero Visual

**概念**: 用大视觉和抓人标语来突出冲击力。

**提示词模板**:

```
Create a hero-style project introduction slide for "{project_name}".

Project description: {project_description}
Key value: {key_value_proposition}

Design style:
- Bold, impactful hero image as background
- Large catchy headline text
- Dramatic visual composition
- {tone} mood with cinematic lighting
- Strong visual metaphor representing the project's purpose
- Professional marketing quality, 2K resolution

Important: This is a single slide image. Prioritize visual impact and emotional resonance. The project name and core value should be immediately visible with a compelling visual backdrop.
```

**视觉示意**:
```
+------------------------------------------+
|                                          |
|    ==============================        |
|    ||  PROJECT NAME            ||        |
|    ||                          ||        |
|    ||  "Catchy tagline here"   ||        |
|    ||                          ||        |
|    ==============================        |
|                                          |
|         [ Bold Visual BG ]               |
|                                          |
+------------------------------------------+
```

---

## Prompt 结构

### 基本構造

```
[项目概述] + [设计风格] + [质量要求] + [约束]
```

### 按语气分类的修饰词

| 语气 | 修饰词 |
|--------|--------|
| 技术感 | `dark theme, code-inspired, terminal aesthetic, neon accents` |
| 轻松感 | `bright colors, friendly, playful, approachable` |
| 企业风 | `formal, trustworthy, blue tones, clean lines, business` |
| 创意风 | `bold, artistic, gradient, unconventional layout` |

### 提升质量的关键词

| 关键词 | 作用 |
|-----------|------|
| `professional presentation quality` | 提升演示品质 |
| `clean design` | 减少无关元素 |
| `2K resolution` | 提高分辨率 |
| `clear visual hierarchy` | 强化视觉层级 |
| `modern aesthetic` | 更现代的设计感 |

### 需要避免的 Prompt

| 不推荐模式 | 原因 |
|------------|------|
| 模糊指令 | 比如“做个好看的幻灯片”→ 结果会不稳定 |
| 过度复杂 | 元素过多会降低质量 |
| 指定长篇文本 | AI 生成长文本质量不稳定，建议只保留关键词 |
| 版权内容 | 品牌 Logo 等通常不适合直接生成 |

---

## Bash 执行示例

### 检查环境变量

```bash
test -n "$GOOGLE_AI_API_KEY" && echo "GOOGLE_AI_API_KEY is set" || { echo "GOOGLE_AI_API_KEY is not set"; exit 1; }
```

### 创建输出目录

```bash
mkdir -p out/slides/selected
```

### 用 curl 生成图片

```bash
PROMPT='Create a minimalist project introduction slide for "My Project". Clean whitespace-dominant layout, typography-driven, professional presentation quality, 2K resolution.'

curl -s -X POST \
  "https://generativelanguage.googleapis.com/v1beta/models/gemini-3-pro-image-preview:generateContent" \
  -H "x-goog-api-key: ${GOOGLE_AI_API_KEY}" \
  -H "Content-Type: application/json" \
  -d "{
    \"contents\": [{
      \"parts\": [
        {\"text\": \"${PROMPT}\"}
      ]
    }],
    \"generationConfig\": {
      \"responseModalities\": [\"TEXT\", \"IMAGE\"],
      \"imageConfig\": {
        \"aspectRatio\": \"16:9\",
        \"imageSize\": \"2K\"
      }
    }
  }" \
  -o /tmp/slide_response.json

# 将 Base64 解码并保存为 PNG
cat /tmp/slide_response.json | jq -r '.candidates[0].content.parts[] | select(.inline_data) | .inline_data.data' | head -1 | base64 -d > out/slides/minimalist_1.png
```

> **注意**: 一次请求只会生成 1 张图片。如果需要 2 张，就要执行 2 次请求。

### 並列生成（6枚一括）

```bash
mkdir -p out/slides/selected

generate_slide() {
  local pattern=$1
  local index=$2
  local prompt=$3
  local aspect_ratio=${4:-"16:9"}
  local image_size=${5:-"2K"}

  curl -s -X POST \
    "https://generativelanguage.googleapis.com/v1beta/models/gemini-3-pro-image-preview:generateContent" \
    -H "x-goog-api-key: ${GOOGLE_AI_API_KEY}" \
    -H "Content-Type: application/json" \
    -d "{
      \"contents\": [{
        \"parts\": [
          {\"text\": \"${prompt}\"}
        ]
      }],
      \"generationConfig\": {
        \"responseModalities\": [\"TEXT\", \"IMAGE\"],
        \"imageConfig\": {
          \"aspectRatio\": \"${aspect_ratio}\",
          \"imageSize\": \"${image_size}\"
        }
      }
    }" \
    -o "/tmp/slide_${pattern}_${index}.json"

  # Base64 解码
  cat "/tmp/slide_${pattern}_${index}.json" \
    | jq -r '.candidates[0].content.parts[] | select(.inline_data) | .inline_data.data' \
    | head -1 \
    | base64 -d > "out/slides/${pattern}_${index}.png"
}

# 并行执行（后台任务）
generate_slide "minimalist" "1" "$MINIMALIST_PROMPT" &
generate_slide "minimalist" "2" "$MINIMALIST_PROMPT" &
generate_slide "infographic" "1" "$INFOGRAPHIC_PROMPT" &
generate_slide "infographic" "2" "$INFOGRAPHIC_PROMPT" &
generate_slide "hero" "1" "$HERO_PROMPT" &
generate_slide "hero" "2" "$HERO_PROMPT" &
wait

echo "6 张图片已生成完成"
```

---

## 重生成时的 Prompt 优化策略

### 按轮次的改进策略

| 轮次 | 改进策略 |
|------|---------|
| 第 1 次 | 先用初始 Prompt 生成 |
| 第 2 次 | 根据质量问题调整 Prompt（增加更具体的修饰语） |
| 第 3 次 | 大幅调整风格，并加入更明确的构图指示 |

### 按问题类型的优化方式

| 问题 | Prompt 优化方向 |
|------|-------------------|
| 文字不可读 | 增加 `no text elements, text-free design` |
| 布局失衡 | 增加 `balanced composition, grid-based layout` |
| 信息量不足 | 在 Prompt 中明确写入具体功能名和数值 |
| 专业感不足 | 增加 `corporate quality, polished, refined` |
| 配色不合适 | 指定更明确的 HEX 颜色代码 |

---

## 错误处理

### API 错误

| 错误代码 | 原因 | 处理方式 |
|-------------|------|------|
| `400` | Prompt 非法 | 检查并修正 Prompt 内容 |
| `401` | 认证失败 | 检查 API Key |
| `429` | 触发速率限制 | 等待 60 秒后重试 |
| `500` | 服务器错误 | 等待 30 秒后重试 |

### jq 解析错误

如果响应中不包含图片数据：

```bash
# 检查响应内容
cat /tmp/slide_response.json | jq '.candidates[0].content.parts | length'

# 检查错误消息
cat /tmp/slide_response.json | jq '.error'
```

---

## 成本估算

### 单次执行成本

```
基础：6 张 x ~$0.06 = ~$0.36（2K 分辨率）
最大（所有模式都重试 3 次）：18 张 x ~$0.06 = ~$1.08
```

### 按分辨率区分的成本

| 分辨率 | 单张成本 | 6 张（基础） | 18 张（最大） |
|--------|----------|-------------|-------------|
| `1K` | ~$0.02 | ~$0.12 | ~$0.36 |
| `2K` | ~$0.06 | ~$0.36 | ~$1.08 |
| `4K` | ~$0.12 | ~$0.72 | ~$2.16 |

---

## 相关文档

- [slide-quality-check.md](./slide-quality-check.md) — 质量判定逻辑
- [generate-video/references/image-generator.md](../../generate-video/references/image-generator.md) — API 通用规格（详见）
- [generate-video/references/image-quality-check.md](../../generate-video/references/image-quality-check.md) — 面向视频的质量判定参考
