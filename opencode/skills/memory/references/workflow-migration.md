---
name: migrate-workflow-files
description: "将现有项目中的 AGENTS.md / CLAUDE.md / Plans.md 在保留既有内容的前提下迁移到新格式（带备份；Plans 采用保留任务的合并更新）。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Migrate Workflow Files (Interactive Merge)

## 目标

把现有项目中正在使用的以下文件，**在尊重既有内容的前提下升级到新格式**：

- `AGENTS.md`
- `CLAUDE.md`
- `Plans.md`

要点：

- **通过对话确认交接信息**（不擅自丢弃 / 不擅自覆盖）
- 修改前 **必须先备份**
- `Plans.md` 按 `merge-plans` 方针执行，**保留任务并更新结构**

---

## 前提（重要）

为了兼顾“首次应用时的安全性”和“迁移到目标新格式”，
这个技能必须按 **用户同意 → 备份 → 生成 → 差异确认** 的顺序执行。

---

## 输入（允许在技能内部自动检测）

- `project_name`: 通过 `basename $(pwd)` 推断
- `date`: `YYYY-MM-DD`
- 现有文件是否存在：
  - `AGENTS.md`
  - `CLAUDE.md`
  - `Plans.md`
- 新格式参考模板：
  - `templates/AGENTS.md.template`
  - `templates/CLAUDE.md.template`
  - `templates/Plans.md.template`

---

## 执行流程

### Step 0: 检测并取得同意（必需）

1. 用 `Read` 确认现有 `AGENTS.md` / `CLAUDE.md` / `Plans.md` 是否存在。
2. 如果存在，就向用户确认：
   - **是否允许迁移（升级到新格式）**
   - 重要：迁移会 **包含内容重整**（也就是可能会重新安排位置、调整表述）

如果用户回答 NO：

- 停止这个技能（不改写任何文件）
- 改为只建议更安全的操作，例如“仅安全合并 `.claude/settings.json`”

### Step 1: 审核现有内容（摘要）

读取每个文件，并提取以下内容做简要摘要：

- **AGENTS.md**: 角色分工、handoff 流程、禁止事项、环境 / 前提
- **CLAUDE.md**: 重要约束（禁止事项 / 权限 / 分支策略）、测试步骤、提交规范、运维规则
- **Plans.md**: 任务结构、标记规则、当前 WIP / 待处理任务

### Step 2: 确认交接项（对话）

基于摘要，向用户确认希望 **保留 / 调整** 的内容（5-10 个问题就足够）：

- 必须保留的约束（如禁止生产部署、禁止修改某些目录、安全要求）
- 角色分工前提（Solo / 2-agent）
- 分支策略（如 main / staging）
- 测试 / 构建代表命令
- Plans 的标记规则（如果已有规则，就对齐它）

### Step 3: 创建备份（必需）

把备份统一放到项目内的 `.claude-code-harness/backups/` 下（通常不希望进 Git）。

例:

- `.claude-code-harness/backups/2025-12-13/AGENTS.md`
- `.claude-code-harness/backups/2025-12-13/CLAUDE.md`
- `.claude-code-harness/backups/2025-12-13/Plans.md`

可以通过 `Bash` 使用 `mkdir -p` 和 `cp`。

### Step 4: 生成新格式（合并）

#### 4-1. Plans.md（保留任务的合并）

按 `merge-plans` 方针执行：

- 保留现有的 🔴🟡🟢📦 任务
- 标记图例和最后更新信息用模板版本覆盖
- 如果无法解析，就保留备份并直接采用模板

#### 4-2. AGENTS.md / CLAUDE.md（模板 + 交接块）

先用模板搭好骨架，再把 Step 2 中确认的内容 **重新放到新格式里合适的位置**。

最低方针：

- 不删除现有的“重要规则”，而是以 **“项目特有规则（迁移）”** 的章节保留下来
- 角色分工 / 流程按模板格式重写，但保持原意

### Step 5: 差异确认并完成

- 用 `git diff`（或文件差异）简要总结改动点
- 最终确认重要部分（权限 / 禁止事项 / 任务状态）是否符合预期
- 如有问题立即修正

---

## 产出物（完成条件）

- 基于现有内容整理出的 **新格式版** `AGENTS.md` / `CLAUDE.md` / `Plans.md`
- `.claude-code-harness/backups/` 中保留了备份
- Plans 里的任务没有丢失（已保留）

