# Harness for OpenCode

这是 Claude Code Harness 的 opencode.ai 兼容版本。

## 安装方式

### 方法 1：一条命令安装（推荐）

即使没有 Claude Code，也可以用下面的命令完成安装：

```bash
cd your-project
curl -fsSL https://raw.githubusercontent.com/Chachamaru127/claude-code-harness/main/scripts/setup-opencode.sh | bash
```

如果还想一并配置 Unified Memory：

```bash
cd your-project
/path/to/claude-code-harness/scripts/harness-mem setup --platform opencode
```

### 方法 2：从 Claude Code 中安装

如果你正在使用 Claude Code，可以直接用一条命令安装：

```bash
# 在 Claude Code 内执行
/opencode-setup
```

### 方法 3：手动安装

```bash
# 克隆 Harness
git clone https://github.com/Chachamaru127/claude-code-harness.git

# 复制 opencode 用命令
cp -r claude-code-harness/opencode/commands/ your-project/.opencode/commands/
cp claude-code-harness/opencode/AGENTS.md your-project/AGENTS.md
```

---

## MCP 服务器安装（可选）

启用 MCP 服务器后，可以在 opencode 中直接调用 Harness 的工作流工具。

```bash
# 构建 MCP 服务器
cd claude-code-harness/mcp-server
npm install
npm run build

# 把 opencode.json 复制到项目中并调整路径
cp claude-code-harness/opencode/opencode.json your-project/
# 把 opencode.json 里的路径改成真实路径
```

如果还想同时使用 Unified memory daemon（共享数据库）：

```bash
# 启动 memory daemon
./scripts/harness-memd start

# 检查 health
./scripts/harness-mem-client.sh health
```

或者直接用 `harness-mem` 运行到诊断步骤：

```bash
/path/to/claude-code-harness/scripts/harness-mem doctor --platform opencode --fix
```

---

## 可用命令

| 命令 | 说明 |
|----------|------|
| `/harness-init` | 项目初始化 |
| `/plan-with-agent` | 创建开发计划 |
| `/work` | 执行任务 |
| `/harness-review` | 代码评审 |
| `/sync-status` | 查看进度 |
| `/handoff-to-opencode` | 生成给 OpenCode PM 的完成汇报 |

---

## PM 模式（在 OpenCode 中管理计划）

如果把 OpenCode 当作 PM（Project Manager）使用，可用以下命令：

| 命令 | 说明 |
|----------|------|
| `/start-session` | 开始会话（先了解情况，再规划） |
| `/plan-with-cc` | 创建计划（包含 Evals） |
| `/project-overview` | 了解项目概览 |
| `/handoff-to-claude` | 生成发给 Claude Code 的请求 |
| `/review-cc-work` | 评审并批准工作结果 |

### 工作流（PM 模式）

```
OpenCode (PM)                    Claude Code (Impl)
    |                                   |
    | /start-session                    |
    | /plan-with-cc                     |
    | /handoff-to-claude ─────────────> |
    |                                   | /work
    |                                   | /handoff-to-opencode
    | <─────────────────────────────────|
    | /review-cc-work                   |
    |    ├── approve → 下一个任务 ────────>|
    |    └── request_changes ──────────>|
```

---

## MCP 工具

通过 MCP 服务器可以使用以下工具：

| 工具 | 说明 |
|--------|------|
| `harness_workflow_plan` | 创建计划 |
| `harness_workflow_work` | 执行任务 |
| `harness_workflow_review` | 代码评审 |
| `harness_session_broadcast` | 会话间通知 |
| `harness_status` | 查看状态 |
| `harness_mem_resume_pack` | 获取恢复上下文 |
| `harness_mem_search` | 搜索共享记忆 |
| `harness_mem_record_checkpoint` | 记录检查点 |
| `harness_mem_finalize_session` | 固化会话 |

---

## 使用方式

```bash
# 启动 opencode
cd your-project
opencode

# 执行命令
/plan-with-agent  # 创建计划
/work             # 执行任务
/harness-review   # 代码评审
```

---

## 限制事项

- Harness 插件系统（`.claude-plugin/`）无法在 opencode 中使用
- memory hooks 由 `opencode/plugins/harness-memory/index.ts` 提供（`chat.message` / `session.idle` / `session.compacted`）
- `description-en` 字段会被自动删除

---

## 相关链接

- [Claude Code Harness](https://github.com/Chachamaru127/claude-code-harness)
- [OpenCode Documentation](https://opencode.ai/docs/)
- [OpenCode Commands](https://opencode.ai/docs/commands/)
