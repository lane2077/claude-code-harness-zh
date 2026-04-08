---
name: session-control
description: "Apply /work --resume/--fork flags by updating session state files."
allowed-tools: ["Read", "Bash", "Write", "Edit"]
---

# Session Control

## 输入

workflow 变量:
- `resume_session_id` (string)
- `resume_latest` (boolean)
- `fork_session_id` (string)
- `fork_reason` (string)

## 执行

### 1) 决定参数
- resume:
  - `resume_latest == true` → `--resume latest`
  - 否则，如果存在 `resume_session_id`，则用 `--resume <id>`
- fork:
  - 如果存在 `fork_session_id`，则用 `--fork <id>`，否则用 `--fork current`
  - 如果存在 `fork_reason`，则追加 `--reason "<text>"`

### 2) 执行脚本
```bash
./scripts/session-control.sh --resume <id|latest>
./scripts/session-control.sh --fork <id|current> --reason "<text>"
```

## 期望结果
- `.claude/state/session.json` 会被更新
- `.claude/state/session.events.jsonl` 中会追加 `session.resume` 或 `session.fork`
- 出错时会向 stderr 输出原因
