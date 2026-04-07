---
name: session
description: "统一的会话管理入口。集中处理初始化、记忆和状态。用于管理 Claude Code 会话或 /session 命令。不要用于应用用户会话、登录状态或认证功能。"
description-en: "Unified session management window. Handles initialization, memory, state all-in-one. Use when managing Claude Code sessions, /session command. Do NOT load for: app user sessions, login state, authentication features."
description-zh: "统一的会话管理入口。集中处理初始化、记忆和状态。用于管理 Claude Code 会话或 /session 命令。不要用于应用用户会话、登录状态或认证功能。"
description-ja: "统一的会话管理入口。集中处理初始化、记忆和状态。用于管理 Claude Code 会话或 /session 命令。不要用于应用用户会话、登录状态或认证功能。"
allowed-tools: ["Read", "Bash", "Write", "Edit", "Glob"]
argument-hint: "[list|inbox|broadcast \"message\"]"
---

# Session Skill (Unified)

Consolidates all session-related functionality into one skill.

## Usage

```bash
/session              # Show available options
/session list         # Show active sessions
/session inbox        # Check incoming messages
/session broadcast "message"  # Send message to all sessions
```

## Subcommands

### `/session list` - List Active Sessions

Shows all active Claude Code sessions in the current project.

```
📋 Active Sessions

| Session ID | Status | Last Activity |
|------------|--------|---------------|
| abc123     | active | 2 min ago     |
| def456     | idle   | 15 min ago    |
```

### `/session inbox` - Check Inbox

Checks for incoming messages from other sessions.

```
📬 Session Inbox

| From | Time | Message |
|------|------|---------|
| abc123 | 5m ago | "Ready for review" |
| def456 | 10m ago | "API implementation done" |
```

### `/session broadcast "message"` - Broadcast Message

Sends a message to all active sessions.

```bash
/session broadcast "Review complete, ready for merge"
```

---

## Capabilities

| Feature | Description | Reference |
|---------|-------------|-----------|
| **Initialization** | Start new session, load context | See [../session-init/SKILL.md](../session-init/SKILL.md) |
| **Memory** | Persist learnings across sessions | See [../session-memory/SKILL.md](../session-memory/SKILL.md) |
| **State Control** | Resume/fork session based on flags | See [references/session-control.md](${CLAUDE_SKILL_DIR}/references/session-control.md) |
| **Communication** | Cross-session messaging | See [../session-state/SKILL.md](../session-state/SKILL.md) |

---

## 内存优化（CC 2.1.49+）

从 Claude Code 2.1.49 开始，会话恢复时的内存占用降低了 **68%**。

### 长时会话管理最佳实践

| 工作负载 | 推荐策略 |
|---------|---------|
| **常规实现** | 每 1-2 小时用一次 `--resume` 重新进入 |
| **大型重构** | 按功能拆分会话，每个会话都通过 `--resume` 延续 |
| **并行任务** | 使用 `/work all` 并行执行；如果持续时间较长，中途用 `--resume` 接力 |
| **出现内存警告时** | 立刻通过 `--resume` 恢复，会比以前更快 |

### 自动生成会话名（CC 2.1.41+）

执行不带参数的 `/rename` 时，会根据对话上下文自动生成会话名。
对于长时会话或频繁使用 `--resume` 的流程，这能明显提升识别效率。

### 高效工作流示例

```bash
# 实现阶段 1
claude "实现认证功能"
# → 1 小时后

# 恢复会话（内存更省）
claude --resume "增加密码重置功能"
# → 1 小时后

# 再次恢复
claude --resume "补充测试"
```

### 内存管理建议

| 建议 | 原因 |
|------|------|
| **积极使用会话恢复** | 内存占用降低 68%，恢复成本更低 |
| **定期重新进入会话** | 有助于整理上下文并保持专注 |
| **按功能切分任务** | 大任务拆小后更适合逐段恢复 |
| **结合 Plans.md 使用** | 恢复时的交接会更顺畅 |

> 💡 既然恢复成本已经显著下降，建议把 `--resume` 当作常规工作流的一部分。

---

## When to Use

- Session initialization (`/harness-init`)
- Session resume/fork (`/work --resume`, `/work --fork`)
- Memory persistence (automatic)
- Cross-session communication (`/session broadcast`)

## Execution Flow

### 1. Session Initialization

```
/harness-init
    ↓
├── Load project context
├── Initialize session.json
├── Load previous session memory (if exists)
└── Display session status
```

### 2. Session Control (from /work)

```
/work --resume
    ↓
├── Check session.json exists
├── Load session state
└── Continue from last checkpoint

/work --fork
    ↓
├── Create new session branch
├── Copy relevant context
└── Start fresh with context
```

### 3. Memory Persistence

```
Session end
    ↓
├── Extract learnings (gotchas, patterns)
├── Update .claude/memory/*.md
└── Prepare handoff summary
```

### 4. Cross-Session Communication

```
/session broadcast "message"
    ↓
├── Find active sessions
├── Write to session.events.jsonl
└── Notify all sessions
```

## Files Managed

| File | Purpose |
|------|---------|
| `.claude/state/session.json` | Current session state |
| `.claude/state/session.events.jsonl` | Event log for cross-session communication |
| `.claude/memory/*.md` | Persistent memory files |

## Migration Note

This skill consolidates:
- `session-init` → Session initialization
- `session-memory` → Memory persistence
- `session-control` → Resume/fork control
- `session-state` → State management & communication

The individual skills are deprecated but still work for backward compatibility.
