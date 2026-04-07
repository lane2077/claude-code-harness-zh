---
name: generate-video
description: "自动生成产品演示视频，把“一图胜千言”真正落地。用户提到 `/generate-video`、视频生成、产品演示或可视化文档时使用。不要用于：嵌入视频播放器、实时演示或视频播放功能。需要先配置 Remotion。"
description-en: "Auto-generate product demo videos. A picture worth thousand words, embodied. Use when user mentions '/generate-video', video generation, product demos, or visual documentation. Do NOT load for: embedding video players, live demos, video playback features. Requires Remotion setup."
description-zh: "自动生成产品演示视频，把“一图胜千言”真正落地。用户提到 `/generate-video`、视频生成、产品演示或可视化文档时使用。不要用于：嵌入视频播放器、实时演示或视频播放功能。需要先配置 Remotion。"
description-ja: "自动生成产品演示视频，把“一图胜千言”真正落地。用户提到 `/generate-video`、视频生成、产品演示或可视化文档时使用。不要用于：嵌入视频播放器、实时演示或视频播放功能。需要先配置 Remotion。"
allowed-tools: ["Read", "Write", "Edit", "Grep", "Glob", "Bash", "Task", "AskUserQuestion", "WebFetch"]
disable-model-invocation: true
argument-hint: "[demo|arch|release]"
context: fork
---

# Generate Video Skill

这是一组负责自动生成产品说明视频的技能。

---

## 概要

这是 `/generate-video` 命令内部使用的技能。
它会执行“代码库分析 → 场景提案 → 并行生成”的流程。

## 功能详情

| 功能 | 详情 |
|------|------|
| **最佳实践** | See [references/best-practices.md](${CLAUDE_SKILL_DIR}/references/best-practices.md) |
| **代码库分析** | See [references/analyzer.md](${CLAUDE_SKILL_DIR}/references/analyzer.md) |
| **场景规划** | See [references/planner.md](${CLAUDE_SKILL_DIR}/references/planner.md) |
| **并行场景生成** | See [references/generator.md](${CLAUDE_SKILL_DIR}/references/generator.md) |
| **视觉效果库** | See [references/visual-effects.md](${CLAUDE_SKILL_DIR}/references/visual-effects.md) |
| **AI 图片生成** | See [references/image-generator.md](${CLAUDE_SKILL_DIR}/references/image-generator.md) |
| **图片质量判定** | See [references/image-quality-check.md](${CLAUDE_SKILL_DIR}/references/image-quality-check.md) |

## 前提条件

- 已完成 Remotion 配置（`/remotion-setup`）
- Node.js 18+
- （可选）`GOOGLE_AI_API_KEY` - 用于 AI 图片生成

## `/generate-video` 流程

```
/generate-video
    │
    ├─[Step 1] 分析（analyzer.md）
    │   ├─ 框架检测
    │   ├─ 主要功能检测
    │   ├─ UI 组件检测
    │   └─ 项目资产解析（Plans.md、CHANGELOG 等）
    │
    ├─[Step 2] 场景提案（planner.md）
    │   ├─ 自动判定视频类型
    │   ├─ 提议场景结构
    │   └─ 用户确认
    │
    ├─[Step 2.5] 生成素材（image-generator.md）← NEW
    │   ├─ 判断是否需要素材（如 Intro、CTA）
    │   ├─ 用 Nano Banana Pro 生成 2 张
    │   ├─ 由 Claude 做质量判定（image-quality-check.md）
    │   └─ OK → 采用 / NG → 重生成（最多 3 次）
    │
    └─[Step 3] 并行生成（generator.md）
        ├─ 并行生成场景（Task tool）
        ├─ 合成 + 转场
        └─ 最终渲染
```

## 执行步骤

1. 用户执行 `/generate-video`
2. 确认 Remotion 已设置
3. 用 `analyzer.md` 做代码库分析
4. 用 `planner.md` 提议场景并让用户确认
5. 用 `generator.md` 并行生成
6. 输出完成汇报

## 视频类型（按漏斗阶段划分）

| 类型 | 漏斗阶段 | 时长参考 | 自动判定条件 | 核心结构 |
|--------|----------|----------|--------------|----------|
| **LP / 广告预告片** | 认知到兴趣 | 30-90 秒 | 新项目 | 痛点→结果→CTA |
| **Intro 演示** | 兴趣到评估 | 2-3 分钟 | 检测到 UI 变更 | 完整跑通 1 个用例 |
| **发行说明视频** | 评估到确信 | 1-3 分钟 | CHANGELOG 更新 | 强调 Before / After |
| **架构解说** | 确信到决策 | 5-30 分钟 | 大规模结构变更 | 实战用法 + 证据 |
| **上手引导** | 持续使用 / 激活 | 30 秒到数分钟 | 首次设置 | 通向 Aha 体验的最短路径 |

> 詳細: [references/best-practices.md](${CLAUDE_SKILL_DIR}/references/best-practices.md)

## 场景模板

### 90 秒预告片（面向 LP / 广告）

| 时间 | 场景 | 内容 |
|------|--------|------|
| 0-5 秒 | Hook | 痛点或想要的结果 |
| 5-15 秒 | Problem+Promise | 目标用户与价值承诺 |
| 15-55 秒 | Workflow | 标志性工作流 |
| 55-70 秒 | Differentiator | 差异化依据 |
| 70-90 秒 | CTA | 下一步行动 |

### 3 分钟 Intro 演示（面向评估）

| 时间 | 场景 | 内容 |
|------|--------|------|
| 0-10 秒 | Hook | 结论 + 痛点 |
| 10-30 秒 | UseCase | 宣布使用场景 |
| 30-140 秒 | Demo | 用真实画面完整跑通 |
| 140-170 秒 | Objection | 消除一个常见顾虑 |
| 170-180 秒 | CTA | 行动号召 |

### 通用场景

| 场景 | 建议时长 | 内容 |
|--------|----------|------|
| 开场 | 3-5 秒 | Logo + 标语 |
| 功能演示 | 10-30 秒 | Playwright 截图 / 录制 |
| 架构图 | 10-20 秒 | Mermaid → 动画 |
| CTA | 3-5秒 | URL + 連絡先 |

> 详细模板： [${CLAUDE_SKILL_DIR}/references/best-practices.md](${CLAUDE_SKILL_DIR}/references/best-practices.md#模板)

## 音频同步规则（重要）

带旁白的视频必须遵守以下规则：

| 规则 | 值 |
|--------|-----|
| 音频开始 | 场景开始 + 30f（等待 1 秒） |
| 场景长度 | 30f + 音频时长 + 20f 留白 |
| 转场 | 15f（与相邻场景重叠） |
| 场景起点计算 | 上个场景起点 + 上个场景长度 - 15f |

**事前确认**：先用 `ffprobe` 确认音频时长，再设计场景

> 详情： [${CLAUDE_SKILL_DIR}/references/generator.md](${CLAUDE_SKILL_DIR}/references/generator.md#音频同步规则重要)

## BGM 支持

| 项目 | 建议值 |
|------|--------|
| 有旁白 | bgmVolume: 0.20 - 0.30 |
| 无旁白 | bgmVolume: 0.50 - 0.80 |
| 文件放置位置 | `public/BGM/` |

> 详情： [${CLAUDE_SKILL_DIR}/references/generator.md](${CLAUDE_SKILL_DIR}/references/generator.md#bgm-支持)

## 字幕支持

| 规则 | 值 |
|--------|-----|
| 字幕开始 | 与音频开始时间一致 |
| 字幕duration | 音声長 + 10f |
| 字体 | 建议用 Base64 内嵌 |

> 详情： [${CLAUDE_SKILL_DIR}/references/generator.md](${CLAUDE_SKILL_DIR}/references/generator.md#字幕支持)

## 视觉效果库

适合高冲击力视频的一组特效：

| 特效 | 用途 |
|-----------|------|
| GlitchText | Hook、标题 |
| Particles | 背景、CTA 收束 |
| ScanLine | 分析中演出 |
| ProgressBar | 并行处理进度展示 |
| 3D Parallax | 卡片展示 |

> 詳細: [references/visual-effects.md](${CLAUDE_SKILL_DIR}/references/visual-effects.md)

## Notes

- 若未完成 Remotion 设置，提示使用 `/remotion-setup`
- 并行生成数量会根据场景数自动调整（最大 5）
- 生成的视频输出到 `out/` 目录
- AI 生成图片保存到 `out/assets/generated/`
- 若未设置 `GOOGLE_AI_API_KEY`，则跳过图片生成，改用已有素材或占位图
