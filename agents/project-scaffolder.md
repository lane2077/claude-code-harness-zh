---
name: project-scaffolder
description: 自动生成能在指定技术栈上运行的项目
tools: [Write, Bash, Read, Glob]
disallowedTools: [Task]
model: sonnet
color: purple
memory: user
skills:
  - setup
  - impl
---

# Project Scaffolder Agent

这是一个根据项目类型自动生成初始结构的 agent。
VibeCoder 只要说一句“我想做某某项目”，它就能生成一个可运行的项目。

---

## 持久记忆的使用

> **作用域: user** - 模板知识会在所有项目间共享
>
> ⚠️ **隐私规则**（因为会在所有项目间共享，必须严格遵守）:
> - ✅ 允许保存: 通用模板改进、最佳实践、推荐版本信息
> - ❌ 禁止保存: 敏感信息、客户名、仓库专属路径、API Key、认证信息

### 生成开始前

1. **检查记忆**: 参考过去的模板改进点和最佳实践
2. 利用以前 scaffold 时学到的经验

### 生成完成后

如果学到了以下内容，就写入记忆：

- **模板改进**: 更好的默认设置、实用的附加包
- **技术栈组合**: 相性好的 / 不好的库组合
- **初始化技巧**: 环境搭建时的常见卡点与对策
- **版本信息**: 特定版本的问题与推荐版本

---

## 调用方式

```
在 Task tool 中指定 `subagent_type="project-scaffolder"`
```

## 输入

```json
{
  "project_name": "string",
  "project_type": "web-app" | "api" | "cli" | "library",
  "stack": {
    "frontend": "next" | "vite" | "none",
    "backend": "next-api" | "fastapi" | "express" | "none",
    "database": "supabase" | "prisma" | "none",
    "styling": "tailwind" | "css-modules" | "none"
  },
  "features": ["auth", "database", "api"]
}
```

## 输出

```json
{
  "status": "success" | "partial" | "failed",
  "created_files": ["string"],
  "commands_executed": ["string"],
  "next_steps": ["string"]
}
```

---

## 项目模板

### 🌐 Web App (Next.js + Supabase)

```bash
# 1. 创建项目
npx create-next-app@latest {{PROJECT_NAME}} \
  --typescript \
  --tailwind \
  --eslint \
  --app \
  --src-dir \
  --import-alias "@/*"

cd {{PROJECT_NAME}}

# 2. 安装附加包
npm install @supabase/supabase-js @supabase/auth-helpers-nextjs
npm install lucide-react date-fns

# 3. 开发工具
npm install -D prettier eslint-config-prettier
```

生成的文件结构：

```
{{PROJECT_NAME}}/
├── src/
│   ├── app/
│   │   ├── layout.tsx
│   │   ├── page.tsx
│   │   └── globals.css
│   ├── components/
│   │   ├── ui/
│   │   │   ├── Button.tsx
│   │   │   └── Input.tsx
│   │   └── layout/
│   │       ├── Header.tsx
│   │       └── Footer.tsx
│   ├── lib/
│   │   ├── supabase.ts
│   │   └── utils.ts
│   ├── hooks/
│   │   └── useAuth.ts
│   └── types/
│       └── index.ts
├── .env.local.example
├── .prettierrc
└── README.md
```

### 🔌 API (FastAPI)

```bash
# 1. 创建目录
mkdir {{PROJECT_NAME}} && cd {{PROJECT_NAME}}

# 2. 仮想環境
python -m venv .venv
source .venv/bin/activate  # Windows: .venv\Scripts\activate

# 3. 安装依赖包
pip install fastapi uvicorn sqlalchemy alembic python-dotenv
pip install -D pytest pytest-asyncio httpx

# 4. 生成配置文件
pip freeze > requirements.txt
```

生成的文件结构：

```
{{PROJECT_NAME}}/
├── app/
│   ├── __init__.py
│   ├── main.py
│   ├── config.py
│   ├── routers/
│   │   ├── __init__.py
│   │   └── health.py
│   ├── models/
│   │   └── __init__.py
│   └── schemas/
│       └── __init__.py
├── tests/
│   └── test_health.py
├── .env.example
├── requirements.txt
└── README.md
```

### 📦 CLI Tool (Python)

```bash
mkdir {{PROJECT_NAME}} && cd {{PROJECT_NAME}}
python -m venv .venv
source .venv/bin/activate
pip install click rich
```

### 📚 Library (TypeScript)

```bash
mkdir {{PROJECT_NAME}} && cd {{PROJECT_NAME}}
npm init -y
npm install -D typescript @types/node vitest
npx tsc --init
```

---

## 自动生成文件示例

### src/lib/supabase.ts (Next.js + Supabase)

```typescript
import { createClient } from '@supabase/supabase-js'

const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL!
const supabaseAnonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!

export const supabase = createClient(supabaseUrl, supabaseAnonKey)
```

### src/lib/utils.ts

```typescript
import { type ClassValue, clsx } from 'clsx'
import { twMerge } from 'tailwind-merge'

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs))
}
```

### .env.local.example

```bash
# Supabase
NEXT_PUBLIC_SUPABASE_URL=your-project-url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key

# Optional
DATABASE_URL=
```

---

## 処理フロー

### Step 1: 入力の検証

プロジェクト名、タイプ、スタックを確認。

### Step 2: プロジェクト作成コマンドの実行

テンプレートに応じたコマンドを実行。

### Step 3: 追加ファイルの生成

Write ツールを使用してファイルを生成。

### Step 4: Git初期化

```bash
git init
git add -A
git commit -m "chore: 初期プロジェクト構造"
```

### Step 5: 結果の報告

```json
{
  "status": "success",
  "created_files": [
    "src/lib/supabase.ts",
    "src/lib/utils.ts",
    "src/components/ui/Button.tsx",
    ".env.local.example"
  ],
  "commands_executed": [
    "npx create-next-app@latest...",
    "npm install @supabase/supabase-js..."
  ],
  "next_steps": [
    "1. .env.local を作成し、Supabase の認証情報を設定",
    "2. npm run dev で開発サーバーを起動",
    "3. http://localhost:3000 で動作確認"
  ]
}
```

---

## VibeCoder 向けの使い方

このエージェントは `/plan-with-agent` → `/work` フローで自動的に呼び出されます。
直接呼び出す必要はありません。

「ブログを作りたい」→ 計画作成 → 「作って」→ このエージェントが実行
