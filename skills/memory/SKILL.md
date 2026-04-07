---
name: memory
description: "管理 SSOT、记忆以及跨工具记忆搜索，是 `decisions.md` 和 `patterns.md` 的守护者。用户提到 memory、SSOT、`decisions.md`、`patterns.md`、合并、迁移、SSOT 晋升、同步记忆、保存经验、记忆搜索、harness-mem、历史决策或“把这个记下来”时使用。不要用于：实现工作、评审、临时笔记或会话内日志记录。"
description-en: "Manage SSOT, memory, and cross-tool memory search. Guardian of decisions.md and patterns.md. Use when user mentions memory, SSOT, decisions.md, patterns.md, merging, migration, SSOT promotion, sync memory, save learnings, memory search, harness-mem, past decisions, or record this. Do NOT load for: implementation work, reviews, ad-hoc notes, or in-session logging."
description-zh: "管理 SSOT、记忆以及跨工具记忆搜索，是 `decisions.md` 和 `patterns.md` 的守护者。用户提到 memory、SSOT、`decisions.md`、`patterns.md`、合并、迁移、SSOT 晋升、同步记忆、保存经验、记忆搜索、harness-mem、历史决策或“把这个记下来”时使用。不要用于：实现工作、评审、临时笔记或会话内日志记录。"
description-ja: "管理 SSOT、记忆以及跨工具记忆搜索，是 `decisions.md` 和 `patterns.md` 的守护者。用户提到 memory、SSOT、`decisions.md`、`patterns.md`、合并、迁移、SSOT 晋升、同步记忆、保存经验、记忆搜索、harness-mem、历史决策或“把这个记下来”时使用。不要用于：实现工作、评审、临时笔记或会话内日志记录。"
allowed-tools: ["Read", "Write", "Edit", "Bash", "mcp__harness__harness_mem_*"]
argument-hint: "[ssot|sync|migrate|search|record]"
context: fork
---

# Memory Skills

这是一组负责管理记忆与 SSOT 的技能。

## 功能详情

| 機能 | 詳細 |
|------|------|
| **SSOT初期化** | See [references/ssot-initialization.md](${CLAUDE_SKILL_DIR}/references/ssot-initialization.md) |
| **Plans.md 合并** | See [references/plans-merging.md](${CLAUDE_SKILL_DIR}/references/plans-merging.md) |
| **迁移处理** | See [references/workflow-migration.md](${CLAUDE_SKILL_DIR}/references/workflow-migration.md) |
| **项目规格同步** | See [references/sync-project-specs.md](${CLAUDE_SKILL_DIR}/references/sync-project-specs.md) |
| **记忆→SSOT 晋升** | See [references/sync-ssot-from-memory.md](${CLAUDE_SKILL_DIR}/references/sync-ssot-from-memory.md) |

## Unified Harness Memory（共享数据库）

Claude Code / Codex / OpenCode 之间共享的记录与搜索，优先通过 `harness_mem_*` MCP 完成。

- 搜索: `harness_mem_search`, `harness_mem_timeline`, `harness_mem_get_observations`
- 注入: `harness_mem_resume_pack`
- 记录: `harness_mem_record_checkpoint`, `harness_mem_finalize_session`, `harness_mem_record_event`

## 与 Claude Code 自动记忆的关系（D22）

Harness 的 SSOT 记忆（Layer 2）会与 Claude Code 的自动记忆（Layer 1）共存。
自动记忆负责隐式记录通用学习结果，SSOT 则显式管理项目特有的决策。
如果 Layer 1 中的经验对整个项目都重要，请通过 `/memory ssot` 将其提升到 Layer 2。

详情: [D22: 3 层记忆架构](../../.claude/memory/decisions.md#d22-3層メモリアーキテクチャ)

## 执行步骤

1. 对用户请求进行分类
2. 从上面的“功能详情”里读取合适的参考文件
3. 按照对应内容执行

## SSOT 晋升

把记忆系统（Claude-mem / Serena）中的重要经验持久化到 SSOT。

- "**Save what we learned**" → [references/sync-ssot-from-memory.md](${CLAUDE_SKILL_DIR}/references/sync-ssot-from-memory.md)
- "**Promote decisions to SSOT**" → [references/sync-ssot-from-memory.md](${CLAUDE_SKILL_DIR}/references/sync-ssot-from-memory.md)
