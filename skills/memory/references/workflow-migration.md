---
name: migrate-workflow-files
description: "把现有项目中的 AGENTS.md / CLAUDE.md / Plans.md 迁移到新格式：先审查现有内容，通过对话确认要保留的事项，再执行迁移（附带备份，Plans 采用保留任务的合并方式）。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Migrate Workflow Files (Interactive Merge)

## 目的

把现有项目中正在使用的以下文件，**在尊重现有内容的前提下更新到新格式**。

- `AGENTS.md`
- `CLAUDE.md`
- `Plans.md`

要点：

- **通过对话确认交接信息**（不擅自删除 / 不擅自覆盖）
- 修改前 **必须先备份**
- `Plans.md` 按 `merge-plans` 的策略执行：**保留任务内容，同时更新结构**

---

## 前提（重要）

为了同时兼顾“首次应用时的安全性”和“迁移后行为符合预期（新格式）”，
这个技能会按 **用户确认 → 备份 → 生成 → 差异确认** 的顺序推进。

---

## 输入（允许在技能内部自动检测）

- `project_name`: 通过 `basename $(pwd)` 推定
- `date`: `YYYY-MM-DD`
- 是否存在以下文件：
  - `AGENTS.md`
  - `CLAUDE.md`
  - `Plans.md`
- 新格式参考模板：
  - `templates/AGENTS.md.template`
  - `templates/CLAUDE.md.template`
  - `templates/Plans.md.template`

---

## 执行流程

### Step 0: 检测与确认（必需）

1. 用 `Read` 确认现有 `AGENTS.md` / `CLAUDE.md` / `Plans.md` 是否存在。
2. 如果存在，就向用户确认：
   - **是否允许迁移（更新到新格式）**
   - 重要：迁移**包含内容重整**（也就是可能发生位置调整和措辞变化）

如果用户回答 NO：

- 直接中止此技能（不修改任何文件）
- 改为建议更安全的工作，例如“只安全合并 `.claude/settings.json`”

### Step 1: 审查现有内容（摘要）

读取每个文件，并提取以下内容做简短摘要：

- **AGENTS.md**: 角色分工、交接步骤、禁止事项、环境 / 前提
- **CLAUDE.md**: 重要约束（禁止事项 / 权限 / 分支运维）、测试步骤、提交规范、运维规则
- **Plans.md**: 任务结构、marker 规则、当前 WIP / 委托中的任务

### Step 2: 确定要保留的事项（对话）

基于摘要，向用户确认哪些内容需要**保留 / 调整**（一般 5～10 个问题就够了）：

- 必须保留的约束（例如：禁止生产部署、禁止特定目录操作、安全要求）
- 角色分工前提（Solo / 2-agent）
- 分支运作方式（如 main / staging）
- 代表性的测试 / 构建命令
- Plans 的 marker 规则（如果已有规则，要保持兼容）

### Step 3: 创建备份（必做）

把备份统一放到项目内的 `.claude-code-harness/backups/` 下（大多数情况下不希望提交进 Git）。

例:

- `.claude-code-harness/backups/2025-12-13/AGENTS.md`
- `.claude-code-harness/backups/2025-12-13/CLAUDE.md`
- `.claude-code-harness/backups/2025-12-13/Plans.md`

可以通过 `Bash` 使用 `mkdir -p` 和 `cp`。

### Step 4: 生成新格式（合并）

#### 4-1. Plans.md（保留任务的合并）

按照 `merge-plans` 的策略执行：

- 保留现有的 🔴🟡🟢📦 任务
- marker 图例和最后更新信息用模板侧内容更新
- 如果无法解析，就保留备份并直接采用模板

#### 4-2. AGENTS.md / CLAUDE.md（模板 + 继承区块）

先用模板搭出骨架，再把 Step 2 中确认要保留的内容 **重新放到新格式里合适的位置**。

最低要求：

- 不删除现有的“重要规则”，保留为 **“项目特有规则（迁移）”** 区块
- 角色分工 / 流程需要按模板格式改写，但含义必须保持不变

### Step 5: 检查差异并完成

- 用 `git diff`（或文件差异）简要总结改动点
- 最后确认关键点（权限 / 禁止事项 / 任务状态）是否符合预期
- 如果有问题就立即修正

---

## 成果物（完了条件）

- 基于现有内容生成 **新格式版本** 的 `AGENTS.md` / `CLAUDE.md` / `Plans.md`
- `.claude-code-harness/backups/` 中保留了备份
- Plans 里的任务没有丢失（已保留）
