# Video Generator - 并行场景生成引擎

基于场景脚本，使用多 agent 并行生成各个场景。

---

## 概述

这是 `/generate-video` 在 Step 3 中执行的生成引擎。
它会接收 `planner.md` 输出的场景脚本，并行生成各个场景，最后统一整合。

## 输入

来自 `planner.md` 的场景脚本：
- 场景列表（id、name、duration、template、content）
- 视频设置（resolution、fps）

## 并行生成架构

```
场景脚本（N 个场景）
    │
    ├─[素材生成阶段] ← NEW
    │   ├── 判断每个场景是否需要素材
    │   ├── 用 Nano Banana Pro 生成图片（2 张：2 次请求）
    │   ├── 由 Claude 做质量判定
    │   └── OK → 采用 / NG → 重生成（最多 3 次）
    │
    ├─[决定并行数]
    │   └─ 并行数取 min(场景数, 5)
    │
    ├─[并行生成阶段]
    │   ├── Agent 1: 生成场景 1
    │   ├── Agent 2: 生成场景 2
    │   ├── Agent 3: 生成场景 3
    │   └── ...（最多 5 路并行）
    │
    ├─[整合阶段]
    │   ├── 合并场景
    │   ├── 添加转场
    │   └── 音频同步（可选）
    │
    └─[渲染阶段]
        └── 输出最终文件（mp4/webm/gif）
```

---

## 素材生成阶段（Nano Banana Pro）

在生成场景之前，系统会自动生成所需的素材图片。

### 是否需要素材的判断

| 场景类型 | 是否需要素材 | 原因 |
|---------|-------------|------|
| intro | ✅ 需要 | Logo、标题卡 |
| cta | ✅ 需要 | 行动横幅 |
| architecture | ✅ 需要 | 概念图、架构图 |
| ui-demo | ❌ 不需要 | 使用 Playwright 截图 |
| changelog | ❌ 不需要 | 纯文本场景 |

### 判定逻辑

```javascript
const needsGeneratedAsset = (scene) => {
  // 如果已经有现成素材，就跳过
  if (scene.existingAssets?.length > 0) return false;

  // 跳过 Playwright 截图类场景
  if (scene.template === 'ui-demo') return false;

  // 跳过纯文本场景
  if (scene.template === 'changelog') return false;

  // 其余场景都纳入生成范围
  return ['intro', 'cta', 'architecture', 'feature-highlight'].includes(scene.template);
};
```

### 生成流程

```
对每个场景执行：
    │
    ├── needsGeneratedAsset(scene) = false
    │   └─ 跳过 → 进入下一个场景
    │
    └── needsGeneratedAsset(scene) = true
        │
        ├── [Step 1] 生成提示词
        │   └─ 根据场景信息 + 品牌信息构造提示词
        │
        ├── [Step 2] 生成图片（2 张：发起 2 次请求）
        │   └─ 调用 Nano Banana Pro API（generateContent × 2）
        │   └─ → image-generator.md 参照
        │
        ├── [Step 3] 质量判定
        │   └─ 由 Claude 评估并选择 2 张中的最佳结果
        │   └─ → image-quality-check.md 参照
        │
        └── [Step 4] 处理结果
            ├── 成功 → out/assets/generated/{scene_name}.png
            └── 失败 → 重生成（最多 3 次）或回退
```

### 生成图片的保存位置

```
out/
└── assets/
    └── generated/
        ├── intro.png
        ├── cta.png
        ├── architecture.png
        └── feature-highlight.png
```

### 集成到场景中

生成出的图片会传给场景生成 agent：

```
Task:
  subagent_type: "video-scene-generator"
  prompt: |
    场景信息:
    - 名称: intro
    - 模板: intro
    - 生成图片: out/assets/generated/intro.png  ← 新增

    请将生成图片作为背景或主视觉元素使用。
```

### 详细文档

- [image-generator.md](./image-generator.md) - API 调用与提示词设计
- [image-quality-check.md](./image-quality-check.md) - 质量判定逻辑

---

## 并行数决定逻辑

| 场景数 | 并行数 | 原因 |
|-------|--------|------|
| 1-2 | 1-2 | 开销会超过收益 |
| 3-4 | 3 | 平衡最佳 |
| 5+ | 5 | 再往上会出现资源竞争 |

**实现**:
```javascript
const parallelCount = Math.min(scenes.length, 5);
```

---

## 使用 Task Tool 并行生成 JSON

### 新流程（由 JSON Schema 驱动）

```
场景脚本（scenario.json）
    ↓
┌─────────────────────────────────────────────┐
│     并行启动 Task（各场景 → JSON 输出）      │
├─────────────────────────────────────────────┤
│ Agent 1 → scenes/intro.json                 │
│ Agent 2 → scenes/auth-demo.json             │
│ Agent 3 → scenes/dashboard.json             │
│ Agent 4 → scenes/features.json              │
│ Agent 5 → scenes/cta.json                   │
└─────────────────────────────────────────────┘
    ↓
┌─────────────────────────────────────────────┐
│         scenes/*.json → 合并                 │
├─────────────────────────────────────────────┤
│ - 按 section_id + order 排序                │
│ - 冲突检测（同一 scene_id = Critical error）│
│ - 缺失检测（某 section 没有场景）           │
└─────────────────────────────────────────────┘
    ↓
video-script.json（整合全部场景）
    ↓
Remotion rendering
```

### 启动场景生成 agent（输出 JSON）

```
为每个场景启动 Task tool：

Task:
  subagent_type: "video-scene-generator"
  run_in_background: true
  prompt: |
    请按照 scene.schema.json 生成下列场景对应的 JSON。

    场景信息:
    - scene_id: {scene.id}
    - section_id: {section.id}
    - order: {scene.order}（在 section 内的顺序）
    - type: {scene.type}
    - duration_ms: {scene.duration_ms}
    - content: {scene.content}

    输出路径: out/video-{date}-{id}/scenes/{scene_id}.json

    必填项:
    - scene_id, section_id, order, type, content
    - content.duration_ms（需考虑音频长度 + 留白）
    - direction（transition, emphasis, background, timing）
    - assets（所使用的图片与音频文件）

    校验:
    ```bash
    node scripts/validate-scene.js out/video-{date}-{id}/scenes/{scene_id}.json
    ```

    完成后汇报:
    - 文件路径
    - 校验结果（PASS/FAIL）
    - 若有警告请一并报告
```

### 进度监控

```
🎬 正在并行生成 JSON...（3/5 已完成）

├── [Agent 1] intro.json ✅ PASS
├── [Agent 2] auth-demo.json ✅ PASS
├── [Agent 3] dashboard.json ⏳ 生成中...
├── [Agent 4] features.json 🔜 等待中
└── [Agent 5] cta.json 🔜 等待中
```

### 收集结果（JSON）

```
通过 TaskOutput 收集各 agent 的结果：

結果:
  - scene_id: "intro"
    file: "out/video-20260202-001/scenes/intro.json"
    validation: "PASS"
    status: "success"

  - scene_id: "auth-demo"
    file: "out/video-20260202-001/scenes/auth-demo.json"
    validation: "PASS"
    status: "success"
    warnings: ["duration_ms 可能短于音频长度"]
```

### JSON 输出规范

**输出文件**: `out/video-{date}-{id}/scenes/{scene_id}.json`

**Schema**: `schemas/scene.schema.json`

**必填字段**:
```json
{
  "scene_id": "intro",
  "section_id": "opening",
  "order": 0,
  "type": "intro",
  "content": {
    "title": "MyApp",
    "subtitle": "让任务管理更简单",
    "duration_ms": 5000
  },
  "direction": {
    "transition": {
      "in": "fade",
      "out": "fade",
      "duration_ms": 500
    },
    "emphasis": {
      "level": "high"
    },
    "background": {
      "type": "gradient",
      "value": "linear-gradient(135deg, #667eea 0%, #764ba2 100%)"
    }
  },
  "assets": [
    {
      "type": "image",
      "source": "assets/generated/intro.png",
      "generated": true
    }
  ]
}
```

### 合并阶段

所有 agent 完成后，执行 `scripts/merge-scenes.js`：

```bash
node scripts/merge-scenes.js out/video-20260202-001/
```

**处理内容**:
1. 读取 `scenes/*.json`
2. 按 `section_id` + `order` 排序
3. 检测冲突（同一 `scene_id` → Critical error）
4. 检测缺失（某个 section 没有场景 → Critical error）
5. 生成 `video-script.json`

**输出**: `out/video-20260202-001/video-script.json`

**格式**:
```json
{
  "scenes": [
    { "scene_id": "intro", "section_id": "opening", "order": 0, ... },
    { "scene_id": "hook", "section_id": "opening", "order": 1, ... },
    { "scene_id": "demo", "section_id": "main", "order": 0, ... }
  ],
  "metadata": {
    "total_duration_ms": 180000,
    "scene_count": 12,
    "generated_at": "2026-02-02T12:34:56Z"
  }
}
```

---

## 场景生成模板

### intro 模板

```tsx
// remotion/src/scenes/intro.tsx
import { AbsoluteFill, useCurrentFrame, interpolate } from "remotion";
import { FadeIn } from "../components/FadeIn";

export const IntroScene: React.FC<{
  title: string;
  tagline: string;
}> = ({ title, tagline }) => {
  const frame = useCurrentFrame();
  const opacity = interpolate(frame, [0, 30], [0, 1]);

  return (
    <AbsoluteFill style={{ backgroundColor: "#000", opacity }}>
      <FadeIn durationInFrames={30}>
        <h1>{title}</h1>
        <p>{tagline}</p>
      </FadeIn>
    </AbsoluteFill>
  );
};

export const DURATION = 150; // 5 秒 @ 30fps
```

### ui-demo 模板（Playwright 集成）

```tsx
// remotion/src/scenes/ui-demo.tsx
import { AbsoluteFill, Img, Sequence } from "remotion";

export const UIDemoScene: React.FC<{
  screenshots: string[];
  duration: number;
}> = ({ screenshots, duration }) => {
  const framePerScreenshot = Math.floor(duration / screenshots.length);

  return (
    <AbsoluteFill>
      {screenshots.map((src, i) => (
        <Sequence from={i * framePerScreenshot} durationInFrames={framePerScreenshot}>
          <Img src={src} style={{ width: "100%", height: "100%" }} />
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};
```

### cta 模板

```tsx
// remotion/src/scenes/cta.tsx
import { AbsoluteFill, useCurrentFrame, interpolate } from "remotion";

export const CTAScene: React.FC<{
  url: string;
  text: string;
}> = ({ url, text }) => {
  const frame = useCurrentFrame();
  const scale = interpolate(frame, [0, 15], [0.8, 1], {
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill style={{ backgroundColor: "#1a1a1a" }}>
      <div style={{ transform: `scale(${scale})` }}>
        <h2>{text}</h2>
        <p>{url}</p>
      </div>
    </AbsoluteFill>
  );
};

export const DURATION = 150; // 5 秒 @ 30fps
```

---

## 音频同步规则（重要）

生成带旁白的视频时，必须严格遵守以下规则。

### 1. 提前确认音频文件长度

```bash
# 检查每个音频文件的长度
for f in public/audio/*.wav; do
  name=$(basename "$f" .wav)
  dur=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$f")
  frames=$(echo "$dur * 30" | bc | cut -d. -f1)
  echo "$name: ${dur} 秒 = ${frames} 帧"
done
```

### 2. 场景长度计算公式

```
场景长度 = 1 秒等待（30f）+ 音频长度 + 转场前留白（至少 20f）
```

| 要素 | 帧数 | 说明 |
|------|------|------|
| 1 秒等待 | 30f | 场景开始后先让视觉稳定，再开始音频 |
| 音频长度 | 可变 | 事先用 ffprobe 确认 |
| 留白 | 至少 20f | 确保音频在转场开始前结束 |

### 3. 音频开始时机

```
音频开始 = 场景起始帧 + 30 帧（等待 1 秒）
```

### 4. 场景起始帧计算（使用 TransitionSeries 时）

```
场景起始帧 = 上一场景起始帧 + 上一场景长度 - 转场长度
```

**示例（转场为 15 帧时）**:
```
hook:       0
problem:    175 - 15 = 160
solution:   160 + 415 - 15 = 560
workPlan:   560 + 340 - 15 = 885
...
```

### 5. 实现模板

```tsx
const SCENE_DURATIONS = {
  hook: 175,      // 30 + 121（音频） + 24（留白）
  problem: 415,   // 30 + 360（音频） + 25（留白）
  solution: 340,  // 30 + 286（音频） + 24（留白）
  // ...
};
const TRANSITION = 15;

// 场景起始帧（累计计算）
// hook:0, problem:160, solution:560, ...

const audioTimings = {
  hook: 30,       // 场景 0 + 30
  problem: 190,   // 场景 160 + 30
  solution: 590,  // 场景 560 + 30
  // ...
};
```

### 6. 常见问题与对策

| 问题 | 原因 | 对策 |
|------|------|------|
| 音频互相重叠 | 下一段音频在前一段结束前就开始 | 检查音频长度并调整场景长度 |
| 换页与音频不同步 | 没考虑 TransitionSeries 的重叠 | 按“上一场景起始 + 上一场景长度 - 转场长度”重新计算 |
| 音频中途被截断 | 场景长度 < 音频长度 | 把场景长度调整为“音频长度 + 留白” |
| 无声时间过长 | 音频开始得太晚 | 统一使用“场景开始 + 30f” |

---

## 整合阶段

### 合并场景

```tsx
// remotion/src/FullVideo.tsx
import { Composition, Series } from "remotion";
import { IntroScene } from "./scenes/intro";
import { UIDemoScene } from "./scenes/ui-demo";
import { CTAScene } from "./scenes/cta";

export const FullVideo: React.FC = () => {
  return (
    <Series>
      <Series.Sequence durationInFrames={150}>
        <IntroScene title="MyApp" tagline="让任务管理更简单" />
      </Series.Sequence>
      <Series.Sequence durationInFrames={450}>
        <UIDemoScene screenshots={[...]} duration={450} />
      </Series.Sequence>
      <Series.Sequence durationInFrames={150}>
        <CTAScene url="https://myapp.com" text="立即试用" />
      </Series.Sequence>
    </Series>
  );
};
```

### 添加转场

```tsx
// 转场组件
import { TransitionSeries, linearTiming } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";

<TransitionSeries>
  <TransitionSeries.Sequence durationInFrames={150}>
    <IntroScene {...} />
  </TransitionSeries.Sequence>
  <TransitionSeries.Transition
    presentation={fade()}
    timing={linearTiming({ durationInFrames: 15 })}
  />
  <TransitionSeries.Sequence durationInFrames={450}>
    <UIDemoScene {...} />
  </TransitionSeries.Sequence>
</TransitionSeries>
```

---

## 渲染阶段

### 执行命令

```bash
# 渲染 MP4
npx remotion render remotion/index.ts FullVideo out/video.mp4

# 渲染 GIF（适合较短视频）
npx remotion render remotion/index.ts FullVideo out/video.gif

# 渲染 WebM（适合 Web）
npx remotion render remotion/index.ts FullVideo out/video.webm --codec=vp8
```

### 输出选项

| 格式 | 推荐用途 | 选项 |
|-------------|---------|-----------|
| MP4 | 通用、社交平台 | `--codec=h264` |
| WebM | Web 嵌入 | `--codec=vp8` |
| GIF | 短循环动画 | 推荐 15 秒以内 |

---

## 完成报告

```markdown
✅ **视频生成完成**

📁 **输出文件**:
- `out/video.mp4` (45 秒, 1080p, 12.3MB)

📊 **生成统计**:
| 项目 | 值 |
|------|-----|
| 场景数 | 4 |
| 并行 agent 数 | 3 |
| 生成时间 | 45 秒 |
| 渲染时间 | 30 秒 |

🎬 **预览**:
- Studio: `npm run remotion` → http://localhost:3000
- 文件: `open out/video.mp4`
```

---

## 错误处理

### 场景生成失败

```
⚠️ 场景生成错误

场景 “auth-demo” 生成失败。
原因：Playwright 截图失败，应用尚未启动。

处理方式：
1. 先启动应用：`npm run dev`
2. 重生成：“重生成 auth-demo”
3. 跳过：“跳过这个场景”
```

### 渲染失败

```
⚠️ 渲染错误

原因：内存不足

处理方式：
1. 减少并行数：`--concurrency 2`
2. 降低分辨率：改用 720p 重试
3. 拆分场景：把长场景拆成更短的片段
```

---

## BGM 支持

### 实现方式

为 composition 增加 `bgmPath` 和 `bgmVolume` 两个属性：

```tsx
export const VideoComposition: React.FC<{
  enableAudio?: boolean;
  volume?: number;
  bgmPath?: string;      // BGM 文件路径（相对于 staticFile）
  bgmVolume?: number;    // BGM 音量（0.0-1.0）
}> = ({ enableAudio = true, volume = 1, bgmPath, bgmVolume = 0.25 }) => {
  return (
    <AbsoluteFill>
      {/* 场景内容 */}

      {/* BGM（比旁白更克制） */}
      {enableAudio && bgmPath && (
        <Audio src={staticFile(bgmPath)} volume={bgmVolume} />
      )}
    </AbsoluteFill>
  );
};
```

### BGM 音量指南

| 是否有旁白 | 推荐 bgmVolume |
|-----------------|----------------|
| 有 | 0.20 - 0.30 |
| 无 | 0.50 - 0.80 |

### 免版权 BGM 来源

- [DOVA-SYNDROME](https://dova-s.jp/) - 免费音乐素材站点
- [Amacha Music Studio](https://amachamusic.chagasi.com/) - 免费音乐素材站点
- [Pixabay Music](https://pixabay.com/music/) - 英文站点，免费

---

## 字幕支持

### 实现方式

```tsx
// 嵌入字体（推荐 Base64）
const FontStyle: React.FC = () => (
  <style>
    {`
      @font-face {
        font-family: 'CustomFont';
        src: url('${FONT_DATA_URL}') format('opentype');
        font-weight: normal;
        font-style: normal;
      }
    `}
  </style>
);

// 字幕组件
const Subtitle: React.FC<{ text: string }> = ({ text }) => {
  const frame = useCurrentFrame();
  const opacity = interpolate(frame, [0, 10], [0, 1], {
    extrapolateRight: "clamp",
  });

  return (
    <>
      <FontStyle />
      <div
        style={{
          position: "absolute",
          bottom: 80,
          left: 0,
          right: 0,
          display: "flex",
          justifyContent: "center",
          padding: "0 60px",
        }}
      >
        <div
          style={{
            fontFamily: "'CustomFont', sans-serif",
            fontSize: 32,
            color: "#FFFFFF",
            backgroundColor: "rgba(0, 0, 0, 0.8)",
            padding: "14px 28px",
            borderRadius: 8,
            textAlign: "center",
            maxWidth: 1000,
            lineHeight: 1.5,
            opacity,
          }}
        >
          {text}
        </div>
      </div>
    </>
  );
};
```

### 字幕时序规则

| 项目 | 值 |
|------|-----|
| 字幕开始 | 与音频开始保持一致 |
| 字幕 duration | 音频长度 + 10f（留白） |

### 字体嵌入（Base64）

如需确保自定义字体稳定加载，推荐使用 Base64 嵌入：

```typescript
// src/utils/custom-font.ts
import fs from "fs";
import path from "path";

// 构建时转成 Base64
const fontPath = path.join(__dirname, "../../public/font/MyFont.otf");
const fontBuffer = fs.readFileSync(fontPath);
export const FONT_DATA_URL = `data:font/otf;base64,${fontBuffer.toString("base64")}`;
```

### 字幕数据结构

```tsx
const SUBTITLES = [
  { id: "hook", text: "字幕文本", start: 30, duration: 120 },
  { id: "problem", text: "下一条字幕", start: 175, duration: 178 },
  // ...
];

// 使用
{SUBTITLES.map((sub) => (
  <Sequence key={sub.id} from={sub.start} durationInFrames={sub.duration}>
    <Subtitle text={sub.text} />
  </Sequence>
))}
```

---

## Notes

- 并行生成只适用于彼此独立的场景
- 使用 Playwright 截图前，应用必须已启动
- 大视频（3 分钟以上）建议拆分渲染
- BGM 应保持克制，确保旁白清晰可听
- 自定义字体推荐用 Base64 嵌入，避免加载失败

---

## Phase 10：未来扩展（角色对话视频）

### 概述

当前的视频生成还是**单旁白**模式，但设计上已经为未来扩展到**角色对话视频**预留了空间：

| 当前 | Phase 10 扩展后 |
|------|----------------|
| 单 narrator | 多角色对话 |
| 静态幻灯片 + 音频 | 角色展示 + 对话演出 |
| TTS: 单一语音 | TTS: 按角色分配语音 |

### Use Case 示例

```
[介绍视频示例]

Narrator:  “今天来介绍一个新功能”
User:      “这个功能能做什么？”
AI Guide:  “我来简单说明一下”
```

```
[技术解说视频示例]

Interviewer: “这个架构的特点是什么？”
Expert:      “它重点强调可扩展性”
Reviewer:    “我们来看一些具体数字”
```

### 扩展点（目前仅为设计）

#### 1. Character 定義（`schemas/character.schema.json`）

这份**已经实现**的 schema 目前定义了：

```json
{
  "character_id": "narrator",
  "name": "旁白角色",
  "role": "narrator",
  "voice": {
    "provider": "google-cloud-tts",
    "voice_id": "ja-JP-Neural2-B",
    "language": "ja",
    "speed": 1.1,
    "style": "professional"
  },
  "appearance": {
    "type": "avatar",
    "position": "left"
  }
}
```

**可扩展项**:
- `voice`: TTS 设置（提供方、语音 ID、语速、风格）
- `appearance`: 视觉设置（头像、图标、位置）
- `dialogue_style`: 对话演出（气泡样式、动画）
- `personality`: 性格设定（为未来 AI 自动生成对话做准备）

#### 2. Dialogue 场景定义（未来规格）

**dialogue.json** 的结构（实现会在 Phase 10 之后进行）:

```json
{
  "scene_id": "intro-dialogue",
  "type": "dialogue",
  "content": {
    "duration_ms": 15000,
    "exchanges": [
      {
        "character_id": "user",
        "text": "这个功能可以做什么？",
        "timing_ms": 0,
        "duration_ms": 3000,
        "emotion": "curious"
      },
      {
        "character_id": "guide",
        "text": "我来简单说明一下，首先……",
        "timing_ms": 3500,
        "duration_ms": 5000,
        "emotion": "friendly"
      },
      {
        "character_id": "narrator",
        "text": "我们来看看实际画面",
        "timing_ms": 9000,
        "duration_ms": 3000,
        "emotion": "neutral"
      }
    ]
  },
  "characters": [
    {
      "$ref": "characters/user.json"
    },
    {
      "$ref": "characters/guide.json"
    },
    {
      "$ref": "characters/narrator.json"
    }
  ],
  "direction": {
    "layout": "split-screen",
    "transition_between_speakers": "highlight"
  }
}
```

#### 3. TTS 集成扩展方式

**当前（单一语音）**:
```javascript
// 播放一个音频文件
<Audio src={staticFile('narration.wav')} />
```

**Phase 10 扩展后（按角色区分语音）**:
```javascript
// 按角色分别调用 TTS
async function generateDialogue(exchanges, characters) {
  const audioFiles = await Promise.all(
    exchanges.map(async (exchange) => {
      const character = characters.find(c => c.character_id === exchange.character_id);

      // 调用 TTS API（按提供方分支处理）
      const audioBuffer = await ttsProvider.synthesize({
        text: exchange.text,
        voiceId: character.voice.voice_id,
        speed: character.voice.speed,
        emotion: exchange.emotion,
      });

      return {
        character_id: exchange.character_id,
        audio: audioBuffer,
        timing_ms: exchange.timing_ms,
        duration_ms: exchange.duration_ms,
      };
    })
  );

  return audioFiles;
}
```

**TTS 提供方集成**:

| 提供方 | API 调用示例 |
|-------------|---------------|
| Google Cloud TTS | `textToSpeech.synthesizeSpeech({ voice, input })` |
| ElevenLabs | `elevenlabs.textToSpeech({ voiceId, text })` |
| OpenAI TTS | `openai.audio.speech.create({ voice, input })` |
| AWS Polly | `polly.synthesizeSpeech({ VoiceId, Text })` |

#### 4. 视觉演出扩展

**角色显示（Remotion 组件示例）**:

```tsx
// 未来实现：DialogueScene.tsx
const DialogueScene: React.FC<{
  exchanges: Exchange[];
  characters: Character[];
}> = ({ exchanges, characters }) => {
  const frame = useCurrentFrame();

  return (
    <AbsoluteFill>
      {/* 背景 */}
      <Background />

      {/* 显示角色 */}
      <CharacterDisplay
        characters={characters}
        activeCharacterId={getCurrentSpeaker(frame, exchanges)}
      />

      {/* 对话文本（气泡） */}
      <DialogueBubble
        exchange={getCurrentExchange(frame, exchanges)}
      />

      {/* 播放音频 */}
      {exchanges.map((ex, i) => (
        <Sequence from={ex.timing_ms / 33.33} durationInFrames={ex.duration_ms / 33.33}>
          <Audio src={staticFile(`dialogue/${ex.character_id}_${i}.wav`)} />
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};
```

**动画示例**:
- 高亮当前正在说话的角色
- 没在说话的角色使用半透明显示
- 气泡淡入 / 淡出
- 角色头像做口型动画（可选）

#### 5. 实现路线图（Phase 10 之后）

| Phase | 实现内容 | 优先级 |
|-------|---------|--------|
| **Phase 10.1** | 实现 `character.schema.json` | ✅ 完成 |
| **Phase 10.2** | 集成 TTS 提供方（Google Cloud TTS） | High |
| **Phase 10.3** | `DialogueScene` Remotion 组件 | High |
| **Phase 10.4** | 定义 `dialogue.json` schema | Medium |
| **Phase 10.5** | 角色显示 UI（头像 / 图标） | Medium |
| **Phase 10.6** | 气泡动画 | Low |
| **Phase 10.7** | 支持多个 TTS 提供方（ElevenLabs, OpenAI） | Low |
| **Phase 10.8** | AI 自动生成对话（基于 personality） | Future |

#### 6. 保持兼容性

扩展设计会**保持向后兼容**：

```
现有的 video-script.json（单旁白）
    ↓ 继续按原样工作
新的 dialogue.json（对话形式）
    ↓ 作为新的场景类型追加
两者可以共存
```

**在 `scene.schema.json` 中追加**:
```json
{
  "type": {
    "enum": [
      "intro",
      "ui-demo",
      "dialogue",  // ← 在 Phase 10 中新增
      "..."
    ]
  }
}
```

#### 7. 参考实现

现有项目示例:
- **Manim Community**: 角色动画
- **Remotion Templates**: 对话型模板
- **Google Cloud TTS**: 多语言 / 多语音支持

---

### Phase 10 实施时检查清单

未来正式实现时请确认以下内容：

- [ ] `character.schema.json` 有效（Phase 10.1 已完成）
- [ ] 已配置 TTS API Key（推荐 Google Cloud TTS）
- [ ] 定义 `dialogue.json` schema
- [ ] 实现 `DialogueScene.tsx` Remotion 组件
- [ ] 统一角色语音文件命名规则
- [ ] 保持气泡样式的品牌一致性
- [ ] 与现有场景（intro、ui-demo 等）共存测试通过
- [ ] 优化多个音频同时渲染时的性能

---

### 总结（Phase 10）

**当前状态**: 支持单旁白视频
**Phase 10 设计目标**: 明确扩展到角色对话视频的关键点
**已实现**: `character.schema.json`（角色定义）
**尚未实现**: TTS 集成、对话场景、视觉演出（未来实现）

基于这套设计，未来可以实现：
- 多角色对话型视频
- 按角色区分的语音风格
- 更强的角色展示和对话演出
- 基于 personality 配置由 AI 自动生成对话
