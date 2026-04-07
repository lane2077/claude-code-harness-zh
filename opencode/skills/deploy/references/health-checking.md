---
name: health-check
description: "环境诊断（检查依赖、配置和可用功能）。适用于确认环境是否已正确 setup。"
allowed-tools: ["Read", "Bash"]
---

# Health Check Skill

用于在使用插件前，诊断当前环境是否已经正确 setup 的技能。

---

## 触发语

- “帮我看看这个环境能不能跑”
- “还缺什么？”
- “帮我诊断环境”
- “告诉我现在能用哪些功能”

---

## 检查项

### 必需工具
- Git
- Node.js / npm（适用时）
- GitHub CLI（可选）

### 配置文件
- `claude-code-harness.config.json` 是否存在且有效
- `.claude/settings.json` 是否存在

### 工作流文件
- `Plans.md` 是否存在
- `AGENTS.md` 是否存在
- `CLAUDE.md` 是否存在

---

## 输出格式

```
## 环境诊断报告

### 必需工具
✅ git (2.40.0)
✅ node (v20.10.0)
⚠️ gh（未安装 - CI 自动修复需要）

### 配置文件
✅ claude-code-harness.config.json
✅ .claude/settings.json

### 可用功能
✅ /work, /plan-with-agent, /sync-status
⚠️ CI 自动修复（需要 gh）
```
