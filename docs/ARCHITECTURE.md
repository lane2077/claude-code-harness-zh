# Claude harness Architecture

## 1. 概览

`claude-code-harness` 是一个模块化、可自主运行的开发框架，目标是尽可能放大 Claude Code 的能力。它的核心设计思想，是用 **Skills**、**Rules**、**Hooks** 三类扩展机制来支撑 **Plan → Work → Review** 这条结构化开发循环。

## 2. 三层架构

为了提升可复用性和可维护性，这个插件采用了以下三层架构。

```mermaid
graph TD
    subgraph Profile Layer
        A[profiles/claude-worker.yaml]
    end
    subgraph Workflow Layer
        B[init.yaml, plan.yaml, work.yaml, review.yaml]
    end
    subgraph Skill Layer
        C[30+ SKILL.md files]
    end

    A -- references --> B;
    B -- uses --> C;
```

- **Skill Layer**：以 `SKILL.md` 文件定义的自包含知识单元。里面包含执行特定任务（如安全评审、代码实现）所需的具体步骤与知识。
- **Workflow Layer**：以 `*.yaml` 文件定义，用于编排多个 **Skills** 来执行特定开发阶段（例如 `/work`）。负责步骤顺序、条件分支、错误处理等逻辑。
- **Profile Layer**：定义插件整体行为，例如某个命令绑定哪个 workflow、允许使用哪些 Skill 类别等。

## 3. 目录结构

```
claude-code-harness/
├── .claude-plugin/         # 插件元数据
│   ├── plugin.json
│   └── hooks.json
├── skills/                 # Skill 定义（SKILL.md + references/）
│   ├── impl/               # 实现技能
│   ├── harness-review/     # 评审技能
│   ├── verify/             # 验证技能
│   ├── planning/           # 规划技能
│   ├── setup/              # 初始化技能
│   ├── ci/                 # CI/CD 相关技能
│   └── ...                 # 其余 30+ 技能
├── agents/                 # 子代理定义（Markdown）
├── hooks/                  # Hooks 定义（hooks.json）
├── scripts/                # 自动化 shell 脚本
├── docs/                   # 文档
└── templates/              # 各类模板
```

## 4. 主要组件

### 4.1. Skills

每个技能都通过明确的 `description`（何时使用）和 `allowed-tools`（允许使用哪些工具）来帮助 Claude 进行自主发现与安全执行。

### 4.2. Rules

通过 `claude-code-harness.config.schema.json` 中严格定义的配置文件，系统可以强制执行安全模式（如 `dry-run`）和路径限制（如 `protected` 路径）。

### 4.3. Hooks

在 `hooks.json` 中定义，并在开发流程中的关键节点自动执行脚本。
- **SessionStart**：会话开始时执行环境检查
- **PostToolUse**：文件编辑后自动触发测试或变更追踪
- **Stop**：会话结束时生成摘要

### 4.4. 并行处理

在 `/harness-review` 命令中，可以同时拉起多个 `code-reviewer` 子代理，对安全、性能和质量进行并行评审，从而显著缩短反馈时间。
