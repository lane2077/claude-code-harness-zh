---
name: core-read-repo-context
description: "读取并理解仓库上下文（README、Plans.md、现有代码）。适用于会话开始、新任务开始前，或需要理解项目结构的场景。"
allowed-tools: ["Read", "Grep", "Glob"]
---

# Read Repository Context

这是一个用于掌握仓库结构与上下文的技能。
适合在开始工作前或实现新功能前使用。

---

## 输入

- **必需**: 能访问仓库根目录
- **可选**: 指定聚焦的文件或目录

---

## 输出

包含仓库理解结果的结构化上下文信息

---

## 执行步骤

### Step 1: 掌握基本结构

```bash
# 目录结构
ls -la
find . -maxdepth 2 -type d | head -20

# 检查主要文件
cat README.md 2>/dev/null | head -50
cat package.json 2>/dev/null | head -20
```

### Step 2: 检查工作流文件

```bash
# Plans.md 状态
cat Plans.md 2>/dev/null || echo "Plans.md not found"

# AGENTS.md 的角色分工
cat AGENTS.md 2>/dev/null | head -100 || echo "AGENTS.md not found"

# CLAUDE.md 的设置
cat CLAUDE.md 2>/dev/null | head -50 || echo "CLAUDE.md not found"
```

### Step 3: 识别技术栈

```bash
# 前端
[ -f package.json ] && cat package.json | grep -E '"(react|vue|angular|next|nuxt)"'

# 后端
[ -f requirements.txt ] && head -10 requirements.txt
[ -f Gemfile ] && head -10 Gemfile
[ -f go.mod ] && head -10 go.mod

# 配置文件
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
- **Plans.md**: {{存在/不存在, 任务数}}
- **AGENTS.md**: {{存在/不存在}}
- **CLAUDE.md**: {{存在/不存在}}

### 最近的变更
{{最近 3 条 commit}}

### 重要文件
{{需要优先识别的主要文件列表}}
```

---

## 使用时机

1. **会话开始时**: 掌握当前状态
2. **实现新功能前**: 确认与现有代码的一致性
3. **排查错误时**: 定位相关文件
4. **评审时**: 理解改动影响范围

---

## 注意事项

- **大型仓库**: 文件过多时应先聚焦关键部分
- **敏感信息**: 不要读取 `.env` 或 `secrets/` 内容
- **利用缓存**: 同一会话内尽量减少重复读取
