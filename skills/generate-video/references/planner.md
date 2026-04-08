# Video Planner - 场景规划器

根据分析结果自动提出场景构成方案，并与用户确认和调整。

---

## 概述

这是在 `/generate-video` 的 Step 2 中执行的场景规划器。
它会读取 `analyzer.md` 的输出，并提出最合适的场景结构。

> **重要**: 场景结构必须遵循 [best-practices.md](best-practices.md) 中按 funnel 划分的设计指引

## 输入

来自 `analyzer.md` 的分析结果：
- 项目信息（名称、description）
- 检测到的功能列表
- 推荐视频类型
- 最近的变更点

---

## 按 funnel 选择模板

### Step 0：确认目标（必做）

先确认视频目标，再选择合适的模板。

| 目标（funnel） | 视频类型 | 建议时长 | 结构核心 |
|------------------|------------|----------|----------|
| 认知→兴趣 | LP / 广告 teaser | 30-90 秒 | 痛点→结果→CTA |
| 兴趣→评估 | Intro demo | 2-3 分钟 | 跑完 1 个 use case |
| 评估→确信 | Demo / Release Notes | 2-5 分钟 | 先消除典型疑虑 |
| 确信→决策 | Walkthrough | 5-30 分钟 | 实际使用 + 证据 |
| 持续使用 | Onboarding | 30 秒到数分钟 | 通往 Aha 体验的最短路径 |

### 90 秒 Teaser 模板

**用途**: LP / 广告，认知→兴趣阶段

```
0:00-0:05 (150f)  → HookScene: 痛点或理想结果
0:05-0:15 (300f)  → ProblemPromise: 目标用户与价值承诺
0:15-0:55 (1200f) → WorkflowDemo: 代表性工作流
0:55-1:10 (450f)  → Differentiator: 差异化依据
1:10-1:30 (600f)  → CTA: 下一步行动
```

### 3 分钟 Intro Demo 模板

**用途**: 用于评估阶段，兴趣→评估 funnel

```
0:00-0:10 (300f)  → Hook: 结论 + 痛点
0:10-0:30 (600f)  → UseCase: 明确 use case
0:30-2:20 (3300f) → Demo: 用真实界面完整演示
2:20-2:50 (900f)  → Objection: 先化解 1 个常见顾虑
2:50-3:00 (300f)  → CTA: 行动引导
```

### 20 分钟 Walkthrough 模板

**用途**: 面向决策环节，确信→决策 funnel

```
0:00-1:00   → Intro: 目标对象与核心问题
1:00-8:00   → BasicFlow: 基础流程
8:00-12:00  → Objections: 前 2 个反对点
12:00-15:00 → Security: 管理 / 安全
15:00-20:00 → CaseStudy+CTA: 成功案例 + CTA
```

## 场景模板

### 通用场景

| 场景 | 建议时长 | 内容 | 必需 |
|--------|----------|------|------|
| **Intro** | 3-5 秒 | Logo + 标语 + Fade in | ✅ |
| **CTA** | 3-5 秒 | URL + 联系方式 + Fade out | ✅ |

### 产品 Demo 场景

| 场景 | 建议时长 | 内容 |
|--------|----------|------|
| **功能介绍** | 5-10 秒 | 功能名 + 1 行说明 |
| **UI Demo** | 10-30 秒 | Playwright 捕获 |
| **Highlight** | 5-10 秒 | 强调主要特征 |

### 架构讲解场景

| 场景 | 建议时长 | 内容 |
|--------|----------|------|
| **概览图** | 5-10 秒 | 总体结构 Mermaid 图 |
| **详细讲解** | 10-20 秒 | 放大讲解各组件 |
| **数据流** | 10-15 秒 | Sequence 图动画 |

### Release Notes 场景

| 场景 | 建议时长 | 内容 |
|--------|----------|------|
| **版本展示** | 3-5 秒 | vX.Y.Z + 发布日期 |
| **变更列表** | 5-15 秒 | Added / Changed / Fixed 动画 |
| **Before/After** | 10-20 秒 | UI 变化的左右对比 |
| **新功能 Demo** | 10-30 秒 | 新增功能的 UI 演示 |

---

## 场景生成逻辑

### Step 1：按视频类型选择模板

```
根据推荐的视频类型选择基础模板：
    │
    ├─ LP / 广告 teaser（30-90 秒）
    │   └─ Hook → ProblemPromise → WorkflowDemo → Differentiator → CTA
    │
    ├─ Intro Demo（2-3 分钟）
    │   └─ Hook → UseCase 宣言 → 真机画面 Demo → Objection → CTA
    │
    ├─ Release Notes（1-3 分钟）
    │   └─ Hook → 版本 → Before/After → 新功能 Demo → CTA
    │
    ├─ 架构讲解（5-30 分钟）
    │   └─ Intro → 概览图 → 详细讲解 ×N → 数据流 → 管理 / 安全 → CTA
    │
    └─ Onboarding（30 秒到数分钟）
        └─ Welcome → Quick Win → 下一步
```

**重要原则**：
- 开头不要长时间展示 Logo 或公司介绍（防止流失）
- CTA 不只放最后，中途也可以插入
- 不要平铺罗列功能，而是讲“痛点→解决方案”的故事

### Step 2：根据检测到的功能生成场景

```python
# 伪代码
for feature in detected_features:
    if feature.type == "auth":
        add_scene("认证流程演示", duration=15, source="playwright")
    elif feature.type == "dashboard":
        add_scene("仪表盘介绍", duration=20, source="playwright")
    elif feature.type == "api":
        add_scene("API 概览", duration=10, source="mermaid")
```

### Step 3：优化时长分配

| 视频时长 | 推荐用途 | 场景数参考 |
|--------|----------|-------------|
| 15 秒 | SNS 广告 | 3-4 |
| 30 秒 | 短视频 | 5-6 |
| 60 秒 | 标准 Demo | 8-10 |
| 2-3 分钟 | 详细讲解 | 15-20 |

---

## 用户确认流程

### 展示提案

```markdown
🎬 场景规划

**视频类型**: 产品 Demo
**总时长**: 45 秒

| # | 场景 | 时长 | 内容 | 来源 |
|---|--------|------|------|--------|
| 1 | Intro | 5 秒 | MyApp - 让任务管理更简单 | 模板 |
| 2 | 认证流程 | 15 秒 | 登录页面演示 | Playwright |
| 3 | 仪表盘 | 20 秒 | 介绍核心功能 | Playwright |
| 4 | CTA | 5 秒 | myapp.com | 模板 |

这个结构可以吗？
1. OK，开始生成
2. 我想编辑
3. 取消
```

### AskUserQuestion 实现

```
AskUserQuestion:
  question: "是否按这个场景方案生成视频？"
  header: "场景确认"
  options:
    - label: "OK，开始生成"
      description: "按这个场景结构生成视频"
    - label: "我想编辑"
      description: "对场景进行新增 / 删除 / 修改"
    - label: "取消"
      description: "中止视频生成"
```

### 编辑模式

当用户选择“我想编辑”时：

```markdown
📝 编辑场景

可以通过下面这些表达进行修改：

- **新增**: “增加功能 X 的演示”
- **删除**: “删除场景 2”
- **修改**: “把 Intro 缩短到 3 秒”
- **互换**: “交换场景 2 和 3”
- **完成**: “这样就可以了”

你想修改哪一部分？
```

---

## 输出格式

`planner.md` 的输出（作为传给 `generator.md` 的输入）：

```yaml
video:
  type: "product-demo"
  total_duration: 45
  resolution: "1080p"
  fps: 30

scenes:
  - id: 1
    name: "intro"
    duration: 5
    template: "intro"
    content:
      title: "MyApp"
      tagline: "让任务管理更简单"
      logo: "public/logo.svg"

  - id: 2
    name: "auth-demo"
    duration: 15
    template: "ui-demo"
    source: "playwright"
    content:
      url: "http://localhost:3000/login"
      actions:
        - click: "[data-testid=email-input]"
        - type: "user@example.com"
        - click: "[data-testid=login-button]"

  - id: 3
    name: "dashboard"
    duration: 20
    template: "ui-demo"
    source: "playwright"
    content:
      url: "http://localhost:3000/dashboard"
      actions:
        - wait: 1000
        - scroll: "down"

  - id: 4
    name: "cta"
    duration: 5
    template: "cta"
    content:
      url: "https://myapp.com"
      text: "立即试用"
```

---

## Notes

- 如果场景数过多，会自动把优先级较低的内容从提案里排除
- 用户也可以手动追加场景
- 使用 Playwright 作为来源的场景，要求应用已经启动
