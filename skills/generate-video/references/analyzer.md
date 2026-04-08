# Video Analyzer - 代码库分析引擎

自动分析项目，并提取生成视频所需的信息。

---

## 概述

这是在 `/generate-video` 的 Step 1 中执行的分析引擎。
它会解析代码库和项目资产，判断最合适的视频结构。

## 分析项

### 1. 框架检测

| 检测对象 | 判定方式 |
|---------|---------|
| Next.js | 是否存在 `next.config.*` |
| React | `package.json` 中的 dependencies |
| Vue | `vue.config.*` 或 `nuxt.config.*` |
| Svelte | `svelte.config.*` |
| Express/Fastify | `package.json` 中的 dependencies |

**执行命令**：
```bash
# 从 package.json 中提取依赖
cat package.json | jq '.dependencies, .devDependencies'

# 检查配置文件是否存在
ls -la *.config.* 2>/dev/null
```

### 2. 主要功能检测

| 功能 | 检测模式 |
|------|-------------|
| 認証 | `auth/`, `login/`, `@clerk`, `@auth0`, `supabase` |
| 決済 | `payment/`, `billing/`, `stripe`, `@stripe` |
| 仪表盘 | `dashboard/`, `admin/`, `analytics` |
| API | `api/`, `routes/`, `trpc`, `graphql` |
| DB | `prisma/`, `drizzle/`, `@supabase` |

**执行命令**：
```bash
# 从目录结构推测功能
find src app -type d -name "auth" -o -name "login" -o -name "dashboard" 2>/dev/null

# 从依赖包推测功能
grep -E "clerk|stripe|supabase|prisma" package.json
```

### 3. UI 组件检测

| 项目 | 检测方式 |
|------|---------|
| 页面数 | 统计 `app/**/page.tsx` 或 `pages/**/*.tsx` |
| 组件数 | 统计 `components/**/*.tsx` |
| UI 库 | 检测 `shadcn`, `radix`, `chakra`, `mui` |

**执行命令**：
```bash
# 统计页面数
find . -name "page.tsx" -o -name "page.jsx" 2>/dev/null | wc -l

# 统计组件数
find . -path "*/components/*" -name "*.tsx" 2>/dev/null | wc -l
```

### 4. 项目资产解析

| 资产 | 用途 |
|------|------|
| `package.json` | 项目名、description |
| `README.md` | 项目概述、tagline |
| `Plans.md` | 已完成任务（用于 release notes） |
| `CHANGELOG.md` | 变更点（用于 release notes） |
| `.claude/memory/decisions.md` | 技术决策（用于架构讲解） |

**执行命令**：
```bash
# 提取项目信息
cat package.json | jq '{name, description, version}'

# 提取 README 的第一段
head -20 README.md
```

---

## 自动判定视频类型

### 判定逻辑

```
根据分析结果判定视频类型：
    │
    ├─ CHANGELOG 最近有更新（7 天内）
    │   └─ → Release Notes 视频
    │
    ├─ 发生较大的结构调整（如新增目录）
    │   └─ → 架构讲解视频
    │
    ├─ UI 变更多（组件新增 / 修改）
    │   └─ → 产品演示视频
    │
    └─ 同时满足多个条件
        └─ → 复合型视频（向用户确认）
```

### 判定标准

| 类型 | 条件 |
|--------|------|
| **Release Notes** | `git log --since="7 days ago"` 中存在 tag/release |
| **架构讲解** | 新增 `src/*/` 目录，或发生大规模重构 |
| **产品演示** | UI 组件有新增或修改 |
| **默认** | 产品演示（最通用） |

---

## 输出格式

分析结果按以下格式输出：

```yaml
project:
  name: "MyAwesomeApp"
  description: "让任务管理更简单"
  version: "1.2.0"

framework:
  primary: "Next.js"
  ui_library: "shadcn/ui"

features:
  - name: "认证"
    type: "auth"
    path: "src/app/(auth)/"
    provider: "Clerk"
  - name: "仪表盘"
    type: "dashboard"
    path: "src/app/dashboard/"
  - name: "API"
    type: "api"
    path: "src/app/api/"

stats:
  pages: 12
  components: 45
  api_routes: 8

recent_changes:
  changelog_updated: true
  last_release: "2026-01-20"
  major_changes:
    - "新增认证流程"
    - "优化仪表盘"

recommended_video_type: "release-notes"
confidence: 0.85
```

---

## 执行示例

```
📊 正在分析项目...

✅ 分析完成

| 项目 | 结果 |
|------|------|
| 项目名 | MyAwesomeApp |
| 框架 | Next.js 14 |
| UI 库 | shadcn/ui |
| 页面数 | 12 |
| 组件数 | 45 |

🔍 检测到的功能：
- 认证（Clerk）
- 仪表盘
- API（8 个端点）

📋 最近的变更：
- v1.2.0 发布（3 天前）
- 新增认证流程
- 优化仪表盘

🎬 推荐视频类型：Release Notes 视频
   理由：最近有新版本发布，并且存在关键功能更新
```

---

## Notes

- 分析是非破坏性的（不会修改文件）
- 即使是大型项目，也通常能在几秒内完成
- 检测不到的功能可以手动补充（在 `planner.md` 中处理）
