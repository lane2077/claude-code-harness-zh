---
name: core-read-repo-context
description: "读取并理解仓库上下文（README、Plans.md、现有代码）。适用于会话开始、新任务开始前，或需要理解项目结构时。"
allowed-tools: ["Read", "Grep", "Glob"]
---

# Read Repository Context

这是一个用来理解仓库结构和上下文的技能。
适用于开始工作前，或实现新功能之前。

---

## 输入

- **必需**: 能访问仓库根目录
- **可选**: 指定需要重点关注的文件或目录

---

## 输出

包含对仓库理解的结构化上下文信息

---

## 执行步骤

### Step 1: 理解基础结构

```bash
# ディレクトリ構造
ls -la
find . -maxdepth 2 -type d | head -20

# 主要ファイルの確認
cat README.md 2>/dev/null | head -50
cat package.json 2>/dev/null | head -20
```

### Step 2: 检查工作流文件

```bash
# Plans.md 状态
cat Plans.md 2>/dev/null || echo "Plans.md not found"

# AGENTS.md 角色分工
cat AGENTS.md 2>/dev/null | head -100 || echo "AGENTS.md not found"

# CLAUDE.md 配置
cat CLAUDE.md 2>/dev/null | head -50 || echo "CLAUDE.md not found"
```

### Step 3: 确定技术栈

```bash
# フロントエンド
[ -f package.json ] && cat package.json | grep -E '"(react|vue|angular|next|nuxt)"'

# バックエンド
[ -f requirements.txt ] && head -10 requirements.txt
[ -f Gemfile ] && head -10 Gemfile
[ -f go.mod ] && head -10 go.mod

# 設定ファイル
[ -f tsconfig.json ] && echo "TypeScript project"
[ -f .eslintrc* ] && echo "ESLint configured"
[ -f tailwind.config.* ] && echo "Tailwind CSS"
```

### Step 4: 检查 Git 状态

```bash
git status -sb
git log --oneline -5
git branch -a | head -10
```

---

## 输出格式

```markdown
## 📁 仓库上下文

### 基本信息
- **项目名**: {{name}}
- **技术栈**: {{framework}} + {{language}}
- **当前分支**: {{branch}}

### 工作流状态
- **Plans.md**: {{存在 / 不存在, 任务数量}}
- **AGENTS.md**: {{存在 / 不存在}}
- **CLAUDE.md**: {{存在 / 不存在}}

### 最近的变更
{{最近 3 条 commit}}

### 重要文件
{{需要重点识别的关键文件列表}}
```

---

## 使用时机

1. **会话开始时**: 理解当前状态
2. **实现新功能前**: 确认与现有代码的一致性
3. **排查错误时**: 定位相关文件
4. **评审时**: 理解变更影响范围

---

## 注意事项

- **大仓库**: 文件很多时要聚焦关键部分
- **敏感信息**: 不要读取 `.env` 或 `secrets/` 中的内容
- **利用缓存**: 同一会话内尽量减少重复读取
