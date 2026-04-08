# Image Patterns Reference

这是图片生成 4 种模式（comparison、concept、flow、highlight）的使用指南。

---

## 概述

这里定义了针对视频场景优化的图片模式。每种模式都为特定目的而设计，并与 AI 图片生成提示词模板联动。

### 模式一览

| 模式 | 用途 | 最适合的场景 | 提示词模板 |
|---------|------|-----------|---------------------|
| **comparison** | 对比 Before/After、好例 / 坏例 | 问题提出、展示改善效果 | `templates/image-prompts/comparison.txt` |
| **concept** | 可视化抽象概念、层级结构、关系 | 架构讲解、概念说明 | `templates/image-prompts/concept.txt` |
| **flow** | 展示步骤、过程、工作流 | Demo 流程、处理流程 | `templates/image-prompts/flow.txt` |
| **highlight** | 强调重点、关键信息 | Hook、CTA、结论 | `templates/image-prompts/highlight.txt` |

---

## 1. Comparison 模式 {#comparison}

### 目的

通过视觉方式对比两种状态或方案，例如 Before/After、好例 / 坏例。

### 使用场景

| 场景 | 示例 |
|--------|-----|
| **提出问题** | 旧工具的复杂性 vs 本产品的简洁性 |
| **改善效果** | 导入前（手动、慢）vs 导入后（自动、快） |
| **功能对比** | 传统方法 vs 新功能 |
| **Release Notes** | 旧版本 vs 新版本 |

### 視覚構成

```
┌──────────────────────────────────────────┐
│                                          │
│  [坏例 / Before]  🠖  [好例 / After]      │
│                                          │
│  ❌ 问题点1         ✅ 改进点1           │
│  ❌ 问题点2         ✅ 改进点2           │
│  ❌ 问题点3         ✅ 改进点3           │
│                                          │
└──────────────────────────────────────────┘
```

### JSON 例

```json
{
  "type": "comparison",
  "topic": "任务管理优化",
  "style": "modern",
  "colorScheme": {
    "primary": "#3B82F6",
    "secondary": "#10B981",
    "background": "#1F2937"
  },
  "comparison": {
    "leftSide": {
      "label": "Before",
      "items": [
        "手动维护电子表格",
        "经常漏更新",
        "理解状态要花 30 分钟"
      ],
      "icon": "x",
      "sentiment": "negative"
    },
    "rightSide": {
      "label": "After",
      "items": [
        "自动更新仪表盘",
        "实时同步",
        "状态一眼就能看懂"
      ],
      "icon": "check",
      "sentiment": "positive"
    },
    "divider": "arrow"
  }
}
```

### 提示词生成要点

- **左侧（Before / 坏例）**: 用红色系、警告图标，营造杂乱感
- **右侧（After / 好例）**: 用绿色系、勾选图标，营造整洁感
- **分隔方式**: 用明确的箭头或 “VS” 来做视觉分离
- **文本**: 简短而具体（建议每条不超过 20 个字）

### 应避免的模式

| ❌ 避免 | ✅ 推荐 |
|----------|---------|
| 长段文字堆叠 | 短关键词 |
| 抽象描述 | 具体数字和结果 |
| 模糊中间态 | 明确的对比 |
| 两侧用同样图标 | 使用情绪不同的图标 |

---

## 2. Concept 模式 {#concept}

### 目的

用于可视化抽象概念、层级结构以及元素之间的关系。

### 使用场景

| 场景 | 示例 |
|--------|-----|
| **架构讲解** | 系统结构图、分层结构 |
| **概念说明** | 哲学、设计思想、价值呈现 |
| **关系展示** | 组件之间的依赖关系 |
| **整体流程** | 生态系统、完整工作流 |

### 视觉结构（层级示例）

```
        ┌───────────┐
│  最上层   │
        └─────┬─────┘
              │
     ┌────────┴────────┐
     │                 │
┌────▼────┐       ┌────▼────┐
│ 第1层  │       │ 第1层  │
└─────────┘       └────┬────┘
                       │
                  ┌────▼────┐
                  │ 第2层  │
                  └─────────┘
```

### JSON 示例

```json
{
  "type": "concept",
  "topic": "微服务架构",
  "style": "technical",
  "colorScheme": {
    "primary": "#6366F1",
    "secondary": "#8B5CF6",
    "background": "#0F172A"
  },
  "concept": {
    "elements": [
      {
        "id": "api-gateway",
        "label": "API Gateway",
        "description": "所有请求的入口",
        "level": 0,
        "icon": "cloud",
        "emphasis": "high"
      },
      {
        "id": "auth-service",
        "label": "认证服务",
        "level": 1,
        "parentId": "api-gateway",
        "icon": "server",
        "emphasis": "medium"
      },
      {
        "id": "data-service",
        "label": "数据服务",
        "level": 1,
        "parentId": "api-gateway",
        "icon": "database",
        "emphasis": "medium"
      }
    ],
    "relationships": [
      {
        "from": "api-gateway",
        "to": "auth-service",
        "label": "认证校验",
        "type": "flow"
      },
      {
        "from": "api-gateway",
        "to": "data-service",
        "label": "获取数据",
        "type": "flow"
      }
    ],
    "layout": "hierarchy"
  }
}
```

### 布局类型

| 布局 | 用途 | 视觉印象 |
|-----------|------|------------|
| **hierarchy** | 层级结构（组织图、依赖关系） | 自上而下的树状结构 |
| **radial** | 从中心向外辐射（生态系统） | 中间放主元素，周围放关联元素 |
| **grid** | 并列布局（类别分类） | 矩阵式排列 |
| **flow** | 处理流程（pipeline） | 从左到右的流向 |
| **circular** | 循环流程（生命周期） | 环状结构 |

### 提示词生成要点

- **元素数量**: 2-10 个（太多会难以阅读）
- **层级深度**: 最多 3-4 层
- **图标**: 直观表达元素属性
- **关系表达**: 通过箭头粗细或颜色体现重要程度

### 应避免的模式

| ❌ 避免 | ✅ 推荐 |
|----------|---------|
| 超过 10 个元素 | 控制在 7 个以内 |
| 关系线过于复杂 | 只保留主要关系 |
| 说明文字过长 | 使用短标签 + 图标 |
| 元素外观完全相同 | 通过强调程度做区分 |

---

## 3. Flow 模式 {#flow}

### 目的

按时间顺序或步骤顺序可视化手顺、流程和工作流。

### 使用场景

| 场景 | 示例 |
|--------|-----|
| **Demo 步骤** | 从 setup 到执行的完整步骤 |
| **用户流程** | 登录 → 操作 → 完成 的路径 |
| **处理流程** | 数据 pipeline、CI/CD 流程 |
| **Onboarding** | 首次使用的引导路径 |

### 视觉结构（横向示例）

```
[1. 开始] ──▶ [2. 输入] ──▶ [3. 处理] ──▶ [4. 完成]
   ⏱2分         ⏱1分         ⏱3秒         即时
```

### JSON 示例

```json
{
  "type": "flow",
  "topic": "视频生成流程",
  "style": "modern",
  "colorScheme": {
    "primary": "#F59E0B",
    "secondary": "#EF4444",
    "background": "#111827"
  },
  "flow": {
    "steps": [
      {
        "id": "analyze",
        "label": "代码库分析",
        "description": "自动检测项目结构",
        "order": 1,
        "type": "start",
        "icon": "circle",
        "duration": "10秒"
      },
      {
        "id": "plan",
        "label": "场景生成",
        "description": "提出最优视频结构",
        "order": 2,
        "type": "process",
        "icon": "square",
        "duration": "20秒"
      },
      {
        "id": "generate",
        "label": "并行生成",
        "description": "同时创建各个场景",
        "order": 3,
        "type": "parallel",
        "icon": "rounded",
        "duration": "2分"
      },
      {
        "id": "render",
        "label": "渲染",
        "description": "输出最终视频",
        "order": 4,
        "type": "end",
        "icon": "hexagon",
        "duration": "30秒"
      }
    ],
    "direction": "horizontal",
    "arrowStyle": "solid",
    "showNumbers": true
  }
}
```

### 步骤类型

| 类型 | 用途 | 视觉表现 |
|--------|------|---------|
| **start** | 流程起点 | 圆形图标、绿色 |
| **process** | 常规处理步骤 | 方形、蓝色 |
| **decision** | 条件分支 | 菱形、黄色 |
| **parallel** | 并行处理 | 多图标、紫色 |
| **subprocess** | 子流程 | 圆角方框 |
| **end** | 流程终点 | 双圆、红色 |

### 提示词生成要点

- **方向**: 横向（horizontal）更易阅读
- **步骤数**: 2-10 步（太多会变复杂）
- **所需时间**: 给每个步骤标时间会更实用
- **编号**: 明确标出顺序（`showNumbers: true`）

### 应避免的模式

| ❌ 避免 | ✅ 推荐 |
|----------|---------|
| 超过 10 个步骤 | 收敛到 7 步以内 |
| 分支过于复杂 | 简化成线性流程 |
| 步骤名太长 | 用“动词 + 名词”保持简洁 |
| 顺序不明确 | 通过 `order` 字段明确顺序 |

---

## 4. Highlight 模式 {#highlight}

### 目的

强调单一的信息、关键词或数字。

### 使用场景

| 场景 | 示例 |
|--------|-----|
| **Hook（开头）** | “你还在被手工操作消耗吗？” |
| **CTA（行动号召）** | “立即试用” |
| **结论** | “快 3 倍，简单 10 倍” |
| **关键指标** | “节省 95% 时间” |

### 视觉结构

```
┌────────────────────────────────────────┐
│                                        │
│                                        │
│          ⚡ 快 3 倍，简单 10 倍 ⚡       │
│                                        │
│         自动化改变开发体验              │
│                                        │
└────────────────────────────────────────┘
```

### JSON 示例

```json
{
  "type": "highlight",
  "topic": "强调产品价值",
  "style": "gradient",
  "colorScheme": {
    "primary": "#EC4899",
    "accent": "#8B5CF6",
    "background": "#18181B"
  },
  "highlight": {
    "mainText": "节省 95% 时间",
    "subText": "让开发团队从手工作业中解放出来",
    "icon": "rocket",
    "position": "center",
    "effect": "glow",
    "fontSize": "xlarge",
    "emphasis": "high"
  }
}
```

### 效果类型

| 效果 | 用途 | 视觉表现 |
|-----------|------|---------|
| **glow** | 神圣感强调（CTA、结论） | 发光效果 |
| **shadow** | 沉稳的强调（Hook） | 投影 |
| **gradient** | 现代感 | 渐变背景 |
| **outline** | 锐利感 | 仅保留轮廓线 |
| **none** | 极简 | 无装饰 |

### 图标与情绪

| 图标 | 情绪 / 含义 | 使用场景 |
|---------|-----------|---------|
| **star** | 优秀、品质 | 功能介绍、评价 |
| **check** | 完成、成功 | 导入效果、结果 |
| **alert** | 提醒、警告 | 问题提出、警告场景 |
| **trophy** | 达成、胜利 | 成果、业绩 |
| **rocket** | 高速、创新 | 性能、新功能 |
| **fire** | 热门、话题性 | 趋势、关注点 |
| **bolt** | 立即、力量感 | 速度、效率 |

### 提示词生成要点

- **越短越好**: 主文本理想情况下不超过 10 个字
- **数字很关键**: 具体数字更有说服力（如 "95%"、"3 倍"）
- **对比表达**: 可并列两个价值点，例如“更快、更简单”
- **情绪放大**: 通过图标 + 效果增强情绪力度

### 应避免的模式

| ❌ 避免 | ✅ 推荐 |
|----------|---------|
| 长句（20 字以上） | 短促有力的口号 |
| 同时表达多个主张 | 聚焦 1 个核心主张 |
| 设计过于平淡 | 通过效果让重点更醒目 |
| 字体过小 | 推荐使用 xlarge |

---

## 模式选择指南

### 按场景类型推荐的模式

| 场景类型 | 第一推荐 | 第二推荐 | 用途 |
|------------|---------|---------|------|
| **Hook** | highlight | comparison | 打造强烈第一印象 |
| **Problem** | comparison | concept | 明确表达当前问题 |
| **Solution** | concept | flow | 讲清解决方案机制 |
| **Demo** | flow | comparison | 可视化操作步骤 |
| **Differentiator** | comparison | concept | 突出差异化优势 |
| **CTA** | highlight | - | 行动号召 |

### 按 funnel 划分的使用频率

| 模式 | 认知 / 兴趣 | 评估 | 确信 | 持续使用 |
|---------|-----------|------|------|------|
| **comparison** | ★★★ | ★★★ | ★★☆ | ★☆☆ |
| **concept** | ★☆☆ | ★★★ | ★★★ | ★★☆ |
| **flow** | ★★☆ | ★★★ | ★★☆ | ★★★ |
| **highlight** | ★★★ | ★★☆ | ★★★ | ★☆☆ |

### 多种模式的组合方式

**90 秒 teaser（适用于 LP / 广告）的示例**：

| 时间 | 场景 | 模式 | 内容 |
|------|--------|---------|------|
| 0-5 秒 | Hook | **highlight** | “你还在被手工操作消耗吗？” |
| 5-15 秒 | Problem | **comparison** | Before（手动）vs After（自动） |
| 15-55 秒 | Solution | **flow** | Setup → 执行 → 完成 的 3 步流程 |
| 55-70 秒 | Proof | **concept** | 说明架构的稳健性 |
| 70-90 秒 | CTA | **highlight** | “立即免费开始” |

---

## 实现时的注意事项

### 1. JSON Schema 校验

- **必填**: `type`、`topic` 字段必须存在
- **oneOf**: 必须包含与模式对应的专用字段（例如 `type="comparison"` 时必须有 `comparison` 字段）
- **校验方式**: 使用 `scripts/validate-visual-pattern.js` 验证

### 2. 与提示词模板联动

- **模板**: 使用 `templates/image-prompts/{type}.txt`
- **占位符**: 用 JSON 值替换 `{{topic}}`、`{{items}}`、`{{style}}` 等
- **生成执行**: 实际生成由 `references/image-generator.md` 负责

### 3. 图片质量检查

- **自动判定**: 通过 `references/image-quality-check.md` 做质量评估
- **重试机制**: 如果不合格，最多可重生成 3 次
- **可复现性**: 保存 seed 值，确保结果可重现

### 4. 资产管理

- **出力先**: `out/video-{id}/assets/generated/`
- **Manifest**: 记录到 `assets.manifest.schema.json`
- **Hash**: 通过 SHA-256 检测篡改

---

## 相关文档

- [visual-patterns.schema.json](../schemas/visual-patterns.schema.json) - JSON Schema 定义
- [image-generator.md](./image-generator.md) - AI 图片生成实现
- [image-quality-check.md](./image-quality-check.md) - 质量判定逻辑
- [templates/image-prompts/](../templates/image-prompts/) - 提示词模板
- [best-practices.md](./best-practices.md) - 视频整体最佳实践

---

**创建日期**: 2026-02-02
**对应阶段**: Phase 6 - 图片生成模式
**维护方式**: Schema 变更时同步更新
