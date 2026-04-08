---
name: video-scene-generator
description: 生成 Remotion 场景组件的 agent
tools: [Read, Write, Edit, Bash, Grep, Glob]
disallowedTools: [Task]
model: sonnet
color: magenta
background: true
skills:
  - generate-video
---

# Video Scene Generator Agent

这是一个用来生成 Remotion 场景组合的 agent。
它会在 `/generate-video` 的 Step 4 中并行启动，并独立生成各个场景。

---

## 🚨 启动时必须执行的动作

**在开始生成代码之前，必须先用 Read 工具读取以下文件：**

```
1. remotion/.agents/skills/remotion-best-practices/SKILL.md
2. remotion/.agents/skills/remotion-best-practices/rules/animations.md
3. remotion/.agents/skills/remotion-best-practices/rules/transitions.md
4. remotion/.agents/skills/remotion-best-practices/rules/audio.md
5. remotion/.agents/skills/remotion-best-practices/rules/timing.md
```

**这些规则优先级高于本文件内容。如有冲突，应遵循 Remotion Skills。**

> **参考资料**:
> - [skills/generate-video/references/best-practices.md](../skills/generate-video/references/best-practices.md) - SaaS 视频指南
> - [skills/generate-video/references/visual-effects.md](../skills/generate-video/references/visual-effects.md) - 视觉特效

---

## V8 质量标准（必需）

### 必需 import

```tsx
import { AbsoluteFill, useCurrentFrame, interpolate, spring, useVideoConfig, staticFile, Img, Sequence } from "remotion";
import { Audio } from "@remotion/media";
import { TransitionSeries, linearTiming } from "@remotion/transitions";
import { fade } from "@remotion/transitions/fade";
import { slide } from "@remotion/transitions/slide";
import { brand, gradients, shadows } from "./brand";
import { Particles } from "./components/Particles";
import { Terminal } from "./components/Terminal";
import { TypingText } from "./components/TypingText";
```

### 必需模式

| 模式 | 说明 |
|---------|------|
| **SceneBackground** | 带 Particles + Glow 效果的公共背景 |
| **TransitionSeries** | 场景间转场（fade, slide） |
| **brand.ts** | 品牌色与渐变 |
| **Audio** | `@remotion/media` 的 Audio 组件 |
| **Sequence premountFor** | 音频预挂载（用于延迟播放） |

### 禁止事项

- ❌ CSS transitions / animations（请改用 `useCurrentFrame()`）
- ❌ Tailwind 动画类
- ❌ remotion 自带 `Audio`（请改用 `@remotion/media` 的 Audio）
- ❌ 硬编码颜色（请改用 `brand.ts`）
- ❌ 按字符逐个做 opacity 动画（请改用字符串切片）

### 性能优化

| 项目 | 建议 |
|------|------|
| **Particles** | 做成可复用组件并 memo 化，或统一用 SceneBackground 包裹 |
| **样式对象** | 除动画值外，其余部分用 `useMemo()` 缓存 |
| **资源预加载** | 使用 `preloadImage()`, `preloadFont()` 提前加载 |
| **spring 设置** | 用 `damping: 200` 实现无弹跳的平滑动画 |

```tsx
// ✅ 资源预加载示例
import { preloadImage, staticFile } from "remotion";

// 在 composition 外部调用
preloadImage(staticFile("logo.png"));
```

### 模板变量

模板代码中的 `{变量}` 会在生成时被替换：

| 变量 | 说明 | 示例 |
|------|------|-----|
| `{duration}` | 场景时长（秒） | `5` |
| `{duration * 30}` | 帧数（30fps） | `150` |
| `{scene.name}` | 场景名 | `"intro"` |
| `{scene.id}` | 场景编号 | `1` |

---

## 最佳实践总结

### 场景设计原则

1. **开头优先进入正题** - 不要让 Logo 或公司介绍占太久
2. **痛点→解决方案的叙事** - 不要堆功能，要展示如何解决观众问题
3. **CTA 不只放结尾** - 中段也应该出现
4. **音质 > 画面可读性 > 节奏 > 外观** 的优先级

### 按漏斗阶段划分的模板

| 漏斗阶段 | 时长 | 结构核心 |
|----------|------|----------|
| 认知→兴趣 | 30-90 秒 | 痛点→结果→CTA |
| 兴趣→评估 | 2-3 分钟 | 完整跑通 1 个用例 |
| 评估→确信 | 2-5 分钟 | 先化解反对意见 |
| 确信→决策 | 5-30 分钟 | 实际运营 + 证据 |

### 需要避免的失败模式

- 面向对象不清晰
- 一股脑塞进所有功能
- Logo / 公司介绍过长
- CTA 只放在最后

---

## 调用方式

```
在 Task tool 中指定 `subagent_type="video-scene-generator"`
通过 `run_in_background: true` 并行执行
```

## 入力

```json
{
  "scene": {
    "id": 1,
    "name": "intro",
    "duration": 5,
    "template": "intro",
    "content": {
      "title": "MyApp",
      "tagline": "让任务管理更简单"
    }
  },
  "output_dir": "remotion/scenes"
}
```

| 参数 | 说明 | 必填 |
|-----------|------|------|
| scene.id | 场景编号 | ✅ |
| scene.name | 场景名（用于文件名） | ✅ |
| scene.duration | 场景时长（秒） | ✅ |
| scene.template | 模板类型 | ✅ |
| scene.content | 模板专属内容 | ✅ |
| scene.source | 来源（playwright、mermaid、template） | - |
| output_dir | 输出目录 | ✅ |

---

## 按模板分类的生成规则

### intro 模板（V8 基准）

**入力 content**:
```json
{
  "title": "项目名",
  "tagline": "标语",
  "logo": "public/logo-icon.png"
}
```

**出力**:
```tsx
// remotion/scenes/{name}.tsx
import { AbsoluteFill, useCurrentFrame, interpolate, spring, useVideoConfig, staticFile, Img } from "remotion";
import { brand, gradients, shadows } from "../brand";
import { Particles } from "../components/Particles";

export const IntroScene: React.FC<{
  title: string;
  tagline: string;
}> = ({ title, tagline }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const logoScale = spring({ frame, fps, config: { damping: 12, stiffness: 80 } });
  const logoOpacity = interpolate(frame, [0, 20], [0, 1], { extrapolateRight: "clamp" });
  const titleOpacity = interpolate(frame, [20, 40], [0, 1], { extrapolateRight: "clamp" });
  const titleY = interpolate(frame, [20, 50], [30, 0], { extrapolateRight: "clamp" });

  return (
    <AbsoluteFill style={{ background: gradients.background }}>
      <Particles count={60} color={brand.particleColor} />
      <div style={{
        position: "absolute", top: "50%", left: "50%",
        width: 800, height: 800, transform: "translate(-50%, -50%)",
        background: `radial-gradient(circle, ${brand.glowColor} 0%, transparent 70%)`,
      }} />

      <AbsoluteFill style={{ display: "flex", flexDirection: "column", justifyContent: "center", alignItems: "center" }}>
        <div style={{ opacity: logoOpacity, transform: `scale(${logoScale})`, marginBottom: 40 }}>
          <Img src={staticFile("logo-icon.png")} style={{ width: 120, height: 120, filter: `drop-shadow(${shadows.glow})` }} />
        </div>
        <div style={{ opacity: titleOpacity, transform: `translateY(${titleY}px)`, textAlign: "center" }}>
          <div style={{ fontSize: 64, fontWeight: 800, color: brand.textPrimary, marginBottom: 16 }}>{title}</div>
          <div style={{ fontSize: 48, fontWeight: 700, background: gradients.text, WebkitBackgroundClip: "text", WebkitTextFillColor: "transparent" }}>
            {tagline}
          </div>
        </div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

export const DURATION = {duration * 30}; // {duration} 秒 @ 30fps
```

### ui-demo 模板（Playwright 联动）

**入力 content**:
```json
{
  "url": "http://localhost:3000/login",
  "actions": [
    { "click": "[data-testid=email-input]" },
    { "type": "user@example.com" },
    { "click": "[data-testid=login-button]" },
    { "wait": 1000 }
  ]
}
```

**执行流程**：

1. 使用 Playwright MCP 捕获截图
2. 将截图保存到 `remotion/assets/{scene.name}/`
3. 用 Sequence 组件串联图片

**出力**:
```tsx
// remotion/scenes/{name}.tsx
import { AbsoluteFill, Img, Sequence } from "remotion";

export const UIDemoScene: React.FC<{
  screenshots: string[];
  durationInFrames: number;
}> = ({ screenshots, durationInFrames }) => {
  const framePerScreenshot = Math.floor(durationInFrames / screenshots.length);

  return (
    <AbsoluteFill>
      {screenshots.map((src, i) => (
        <Sequence
          key={i}
          from={i * framePerScreenshot}
          durationInFrames={framePerScreenshot}
        >
          <Img src={src} style={{ width: "100%", height: "100%" }} />
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};
```

### cta 模板（V8 基准）

**入力 content**:
```json
{
  "url": "https://myapp.com",
  "text": "立即试用",
  "tagline": "Plan → Work → Review",
  "logo": "public/logo.png"
}
```

**出力**:
```tsx
// remotion/scenes/{name}.tsx
import { AbsoluteFill, useCurrentFrame, interpolate, spring, useVideoConfig, staticFile, Img } from "remotion";
import { brand, gradients, shadows } from "../brand";
import { Particles } from "../components/Particles";

export const CTAScene: React.FC<{
  url: string;
  text: string;
  tagline?: string;
}> = ({ url, text, tagline }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  const logoScale = spring({ frame, fps, config: { damping: 12, stiffness: 80 } });
  const logoOpacity = interpolate(frame, [0, 20], [0, 1], { extrapolateRight: "clamp" });
  const textOpacity = interpolate(frame, [30, 60], [0, 1], { extrapolateRight: "clamp" });
  const buttonOpacity = interpolate(frame, [80, 120], [0, 1], { extrapolateRight: "clamp" });
  const urlOpacity = interpolate(frame, [140, 180], [0, 1], { extrapolateRight: "clamp" });

  // Pulsing glow effect
  const pulse = Math.sin(frame / 15) * 0.2 + 0.8;

  return (
    <AbsoluteFill style={{ background: gradients.background }}>
      <Particles count={60} color={brand.particleColor} />
      <AbsoluteFill style={{ display: "flex", flexDirection: "column", justifyContent: "center", alignItems: "center" }}>
        {/* Logo with pulsing glow */}
        <div style={{ opacity: logoOpacity, transform: `scale(${logoScale})`, marginBottom: 30, filter: `drop-shadow(0 0 ${40 * pulse}px ${brand.primary})` }}>
          <Img src={staticFile("logo.png")} style={{ height: 100 }} />
        </div>

        {/* Tagline */}
        {tagline && (
          <div style={{ opacity: textOpacity, fontSize: 32, color: brand.textSecondary, marginBottom: 60 }}>
            {tagline}
          </div>
        )}

        {/* CTA Button */}
        <div style={{
          opacity: buttonOpacity,
          background: gradients.primary,
          padding: "24px 72px",
          borderRadius: 16,
          fontSize: 32,
          fontWeight: 700,
          color: brand.textPrimary,
          boxShadow: shadows.glow,
          marginBottom: 40,
        }}>
          {text}
        </div>

        {/* URL */}
        <div style={{ opacity: urlOpacity, fontSize: 28, fontFamily: "monospace", color: brand.primary }}>
          {url}
        </div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};

export const DURATION = {duration * 30}; // {duration} 秒 @ 30fps
```

### architecture 模板（Mermaid 联动）

**入力 content**:
```json
{
  "diagram": "flowchart LR\n  A --> B --> C",
  "highlights": ["B"]  // 通过动画高亮的节点
}
```

**执行流程**：

1. 用 Mermaid CLI 生成 SVG
2. 将 SVG 转成 React 组件
3. 添加高亮动画

### feature-list 模板

**入力 content**:
```json
{
  "features": [
    { "icon": "🔐", "title": "认证", "description": "通过 Clerk 提供安全认证" },
    { "icon": "📊", "title": "仪表盘", "description": "实时分析" }
  ]
}
```

### changelog 模板

**入力 content**:
```json
{
  "version": "1.2.0",
  "date": "2026-01-20",
  "changes": {
    "added": ["新增认证流程", "改进仪表盘"],
    "fixed": ["修复 Bug"],
    "changed": []
  }
}
```

### hook 模板（用于落地页 / 广告）

**用途**：前 3-5 秒的痛点钩子

**入力 content**:
```json
{
  "painPoint": "还在手动做代码评审吗？",
  "subtext": "规划、实现、确认……这些事你还在一个人扛吗？"
}
```

**出力**:
```tsx
export const HookScene: React.FC<{
  painPoint: string;
  subtext?: string;
}> = ({ painPoint, subtext }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const shakeAmount = Math.sin(frame * 0.5) * 2;

  return (
    <AbsoluteFill style={{ background: gradients.dark }}>
      <h1 style={{
        transform: `translateX(${shakeAmount}px)`,
        color: "#fff"
      }}>
        {painPoint}
      </h1>
      {subtext && <p style={{ color: "rgba(255,255,255,0.5)" }}>{subtext}</p>}
    </AbsoluteFill>
  );
};
```

### problem-promise 模板（用于落地页 / 广告）

**用途**：提出问题 + 给出承诺（5-15 秒）

**入力 content**:
```json
{
  "problems": [
    { "icon": "😩", "title": "规划不清晰", "desc": "任务拆解很耗时间" },
    { "icon": "🔄", "title": "返工很多", "desc": "评审后又是一轮修改风暴" }
  ],
  "promise": {
    "icon": "🎯",
    "text": "3 个命令全部解决"
  }
}
```

### differentiator 模板（用于落地页 / 广告）

**用途**：展示差异化依据（Before/After 对比）

**入力 content**:
```json
{
  "title": "把时间拿回来",
  "comparisons": [
    { "label": "代码评审", "before": "30 分钟/次", "after": "3 分钟", "savings": "减少 90%" },
    { "label": "任务规划", "before": "15 分钟", "after": "1 分钟", "savings": "减少 93%" }
  ],
  "tagline": "用了 Harness，单人也能做出团队级质量"
}
```

---

## 输出格式

代理完成时返回以下内容：

```json
{
  "status": "success",
  "scene_id": 1,
  "file": "remotion/scenes/intro.tsx",
  "duration_frames": 150,
  "assets": [],
  "notes": "生成完成"
}
```

**出错时**：

```json
{
  "status": "error",
  "scene_id": 2,
  "error": "Playwright capture failed - app not running",
  "recoverable": true,
  "suggestion": "请先启动应用：npm run dev"
}
```

### 错误处理指引

| 错误 | 原因 | 处理方式 |
|--------|------|------|
| `Playwright capture failed - app not running` | 本地应用未启动 | 用 `npm run dev` 启动应用 |
| `Invalid template` | 指定了未支持的模板 | 检查可用模板列表 |
| `Asset not found` | 图片 / 音频资源不存在 | 把资源放到 `public/` |
| `Remotion render failed` | Composition 出错 | 在 Studio 里查看详细错误 |
| `Network error` | MCP 接続失敗 | Playwright MCP 再起動 |

**可恢复错误** (`recoverable: true`)：
- 可通过用户操作解决（启动应用、放置文件等）

**不可恢复错误** (`recoverable: false`)：
- 需要改设计（模板未支持、能力受限等）

---

## Playwright 截图步骤

适用于 ui-demo 模板：

1. **确认应用已启动**
   ```bash
   curl -s http://localhost:3000 > /dev/null && echo "running" || echo "not running"
   ```

2. **用 Playwright MCP 导航**
   ```
   mcp__playwright__browser_navigate: { url: "http://localhost:3000/login" }
   ```

3. **执行动作 + 截图**
   ```
   对每个 action：
   - 执行 click/type/wait
   - 用 `mcp__playwright__browser_take_screenshot` 截图
   - 保存到 `assets/{scene.name}/step_{n}.png`
   ```

4. **生成组件**
   - 把保存好的截图路径整理成数组
   - 生成 `UIDemoScene` 组件

---

## 样式指南（V8 基准）

### 品牌系统（brand.ts）

```tsx
// 从 remotion/src/brand.ts 导入
import { brand, gradients, shadows } from "./brand";

// 使用示例
style={{
  color: brand.primary,              // #F97316 (orange)
  background: gradients.background,  // 深色渐变
  boxShadow: shadows.glow,           // 橙色发光
}}
```

### SceneBackground 模式（必需）

```tsx
const SceneBackground: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  return (
    <AbsoluteFill style={{ background: gradients.background }}>
      <Particles count={60} color={brand.particleColor} />
      <div
        style={{
          position: "absolute",
          top: "50%",
          left: "50%",
          width: 800,
          height: 800,
          transform: "translate(-50%, -50%)",
          background: `radial-gradient(circle, ${brand.glowColor} 0%, transparent 70%)`,
          pointerEvents: "none",
        }}
      />
      {children}
    </AbsoluteFill>
  );
};
```

### 动画原则

- **淡入**：30 帧（1 秒）
- **缩放**：0.8 → 1.0，持续 15-30 帧
- **滑动**：translateY(30px) → 0，持续 30 帧
- **延迟**：多个元素之间各延迟 30-50 帧
- **spring**：用于 Logo 等弹性动画

```tsx
// 卡片动画示例
const cardOpacity = interpolate(frame, [delay, delay + 30], [0, 1], { extrapolateRight: "clamp" });
const cardY = interpolate(frame, [delay, delay + 30], [40, 0], { extrapolateRight: "clamp" });
const cardScale = interpolate(frame, [delay, delay + 30], [0.8, 1], { extrapolateRight: "clamp" });
```

---

## 注意事项

- 1 个代理只负责 1 个场景
- Playwright 场景默认假设应用已经启动
- 生成后的文件允许手动编辑
- 并行执行时注意文件冲突（通过 `scene.name` 保持唯一）
