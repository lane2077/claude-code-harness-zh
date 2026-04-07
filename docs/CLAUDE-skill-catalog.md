# 技能目录

这是技能层级结构、完整分类列表以及开发用技能说明的索引文档。

## 技能评估流程

> 💡 对于较重的任务（如并行评审、CI 修复循环），技能会通过 Task tool 并行拉起 `agents/` 下的子代理。

**开始工作前，务必先执行下面这套流程：**

1. **评估**：先检查现有技能中是否有适合当前请求的
2. **启动**：如果存在匹配技能，先通过 Skill 工具启动它，再开始工作
3. **执行**：按技能规定的步骤推进任务

```
用户请求
    ↓
评估技能（有没有匹配的？）
    ↓
YES → 用 Skill 工具启动 → 按技能步骤执行
NO  → 直接用常规推理处理
```

## 技能层级结构

技能采用**父技能（分类）**和**子技能（具体功能）**的层级结构。

```
skills/
├── impl/                  # 实现（功能新增、测试编写）
├── harness-review/        # 评审（质量、安全、性能）
├── verify/                # 验证（构建、错误恢复、修复应用）
├── setup/                 # 集成初始化（项目初始化、工具设置、2-Agent、harness-mem、Codex CLI、规则本地化）
├── memory/                # 记忆管理（SSOT、decisions.md、patterns.md、SSOT 晋升、记忆检索）
├── troubleshoot/          # 诊断与修复（含错误和 CI 故障）
├── principles/            # 原则与指南（VibeCoder、差异感知编辑）
├── auth/                  # 认证与支付（Clerk、Supabase、Stripe）
├── deploy/                # 部署（Vercel、Netlify、分析）
├── ui/                    # UI（组件、反馈表单）
├── handoff/               # 工作流（交接、自动修复）
├── notebookLM/            # 文档（NotebookLM、YAML）
└── maintenance/           # 维护（清理）
```

**使用方式：**
1. 用 Skill 工具启动父技能
2. 父技能会根据用户意图路由到合适的子技能（doc.md）
3. 按子技能的步骤执行

## 全部技能分类

| 分类 | 用途 | 触发示例 |
|------|------|---------|
| work | 任务实现（自动判断 scope，支持 `--codex`） | “实现一下”“全都做完”“/work” |
| breezing | 通过 Agent Teams 全自动跑完（支持 `--codex`） | “团队一起跑完”“breezing” |
| impl | 实现、功能新增、测试编写 | “帮我实现”“加个功能”“写代码” |
| harness-review | 代码评审、质量检查 | “帮我评审”“安全”“性能” |
| verify | 构建验证、错误恢复 | “构建一下”“恢复错误”“验证一下” |
| setup | 初始化集成入口（项目初始化、工具设置、2-Agent、harness-mem、Codex CLI、规则本地化） | “初始化”“CLAUDE.md”“CI setup”“2-Agent”“Cursor 设置”“harness-mem”“codex-setup” |
| memory | SSOT 管理、记忆搜索、SSOT 晋升、Cursor 联动记忆 | “SSOT”“decisions.md”“合并”“SSOT 晋升”“记忆搜索”“harness-mem” |
| principles | 开发原则、指导方针 | “原则”“VibeCoder”“安全性” |
| auth | 认证与支付功能 | “登录”“Clerk”“Stripe”“支付” |
| deploy | 部署与分析 | “部署”“Vercel”“GA” |
| ui | 生成 UI 组件 | “组件”“hero”“表单” |
| handoff | 交接与自动修复 | “交接”“向 PM 报告”“自动修复” |
| notebookLM | 生成文档 | “文档”“NotebookLM”“幻灯片” |
| troubleshoot | 诊断与修复（含 CI 故障） | “跑不起来”“报错”“CI 挂了” |
| maintenance | 文件整理 | “整理一下”“清理” |

## 开发用技能（非公开）

以下技能仅用于开发或实验，不会被纳入仓库（已通过 `.gitignore` 排除）：

```
skills/
├── test-*/      # 测试技能
└── x-promo/     # X 帖子生成技能（开发用）
```

这些技能只应在各自的开发环境中使用，不要放进插件分发包里。

## 相关文档

- [CLAUDE.md](../CLAUDE.md) - 项目开发指南（概览）
- [docs/CLAUDE-feature-table.md](./CLAUDE-feature-table.md) - Claude Code 新功能适配表
- [docs/CLAUDE-commands.md](./CLAUDE-commands.md) - 主要命令列表
- [.claude/rules/skill-editing.md](../.claude/rules/skill-editing.md) - 技能文件编辑规则
