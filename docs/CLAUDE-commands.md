# 主要命令列表

这里汇总了开发 Claude harness 时常用的命令和 handoff 入口。

## 主要命令（开发时使用）

| 命令 | 用途 |
|------|------|
| `/plan-with-agent` | 把改进任务写入 Plans.md |
| `/work` | 实现任务（自动判断 scope，支持 `--codex`） |
| `/breezing` | 通过 Agent Teams 并行跑完整个流程（支持 `--codex`） |
| `/reload-plugins` | 编辑技能 / hook 后立即生效（无需重启） |
| `/harness-review` | 评审变更内容 |
| `/validate` | 验证插件结构 |
| `/remember` | 记录本次学习与经验 |

## Handoff

| 命令 | 用途 |
|------|------|
| `/handoff-to-cursor` | 在 Cursor 工作流里回报任务完成情况 |

**技能（会话中自动触发）**：
- `handoff-to-impl` - 用户说“交给实现角色”时触发，生成 PM → Impl 的委托
- `handoff-to-pm` - 用户说“向 PM 回报完成”时触发，生成 Impl → PM 的完成回报

## 相关文档

- [CLAUDE.md](../CLAUDE.md) - 项目开发指南
- [docs/CLAUDE-skill-catalog.md](./CLAUDE-skill-catalog.md) - 技能目录
- [docs/CLAUDE-feature-table.md](./CLAUDE-feature-table.md) - 新功能适配表
