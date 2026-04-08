---
name: state-transition
description: "Execute session state transitions using session-state.sh"
allowed-tools: [Read, Bash]
---

# State Transition

执行会话状态迁移。

## 输入

workflow 变量：
- `target_state` (string): 目标状态
- `event_name` (string): 触发事件
- `event_data` (string, optional): 事件附加数据（JSON）

## 有效状态

| 状态 | 说明 |
|------|------|
| `idle` | 会话未开始 |
| `initialized` | SessionStart 完成 |
| `planning` | 正在准备 Plan/Work |
| `executing` | `/work` 执行中 |
| `reviewing` | review 执行中 |
| `verifying` | build/test 执行中 |
| `escalated` | 等待人工确认 |
| `completed` | 成果已确认 |
| `failed` | 无法恢复 |
| `stopped` | 已触发 Stop hook |

## 常见迁移

| From | Event | To |
|------|-------|----|
| idle | session.start | initialized |
| initialized | plan.ready | planning |
| planning | work.start | executing |
| executing | work.task_complete | reviewing |
| reviewing | verify.start | verifying |
| verifying | verify.passed | completed |
| verifying | verify.failed | escalated |
| * | session.stop | stopped |
| stopped | session.resume | initialized |

## 执行

```bash
./scripts/session-state.sh --state <state> --event <event> [--data <json>]
```

### 示例：迁移到执行状态

```bash
./scripts/session-state.sh --state executing --event work.start
```

### 示例：升级处理（带数据）

```bash
./scripts/session-state.sh --state escalated --event escalation.requested \
  --data '{"reason":"Build failed 3 times","retry_count":3}'
```

## 预期结果

- `.claude/state/session.json` 中的 `state`、`updated_at`、`last_event_id`、`event_seq` 会被更新
- `.claude/state/session.events.jsonl` 会追加事件记录
- 非法迁移会向 stderr 输出错误，并以非零状态结束

## 错误处理

当迁移失败时（例如非法迁移）：
1. 将当前状态与允许的迁移输出到 stderr
2. 返回非零退出码
3. 由调用方（workflow）执行升级处理
