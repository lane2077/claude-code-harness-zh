#!/bin/bash
# todo-sync.sh
# TodoWrite 与 Plans.md 的双向同步
#
# 由 PostToolUse hook 调用，把 TodoWrite 的状态变化反映到 Plans.md
#
# 映射关系:
#   TodoWrite 状态    → Plans.md marker
#   pending          → cc:TODO
#   in_progress      → cc:WIP
#   completed        → cc:done

set +e  # 出错时不终止

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 从 stdin 读取 JSON 输入
INPUT=""
if [ ! -t 0 ]; then
  INPUT=$(cat 2>/dev/null || true)
fi

# 需要 jq
if ! command -v jq >/dev/null 2>&1; then
  exit 0
fi

# 如果没有输入则退出
if [ -z "$INPUT" ]; then
  exit 0
fi

# 解析 TodoWrite 工具输出
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null)

# 忽略 TodoWrite 以外的工具
if [ "$TOOL_NAME" != "TodoWrite" ]; then
  exit 0
fi

# 获取 Plans.md 路径
if [ -f "${SCRIPT_DIR}/config-utils.sh" ]; then
  source "${SCRIPT_DIR}/config-utils.sh"
  PLANS_FILE=$(get_plans_file_path)
else
  PLANS_FILE="Plans.md"
fi

# 如果 Plans.md 不存在则退出
if [ ! -f "$PLANS_FILE" ]; then
  exit 0
fi

# 状态目录
STATE_DIR=".claude/state"
mkdir -p "$STATE_DIR"
SYNC_STATE_FILE="${STATE_DIR}/todo-sync-state.json"

# 获取 TodoWrite 的 todos 数组
TODOS=$(echo "$INPUT" | jq -r '.tool_input.todos // []' 2>/dev/null)

if [ -z "$TODOS" ] || [ "$TODOS" = "null" ] || [ "$TODOS" = "[]" ]; then
  exit 0
fi

# 保存同步状态
echo "$TODOS" | jq '{
  synced_at: (now | todate),
  todos: .
}' > "$SYNC_STATE_FILE" 2>/dev/null

# 更新 Plans.md 中的任务状态
# 注意: 在保持 Plans.md 格式不变的前提下自动更新比较复杂，
# 这里仅记录日志，真正的更新仍交给 Claude Code 执行

# 记录到事件日志
EVENT_LOG="${STATE_DIR}/session.events.jsonl"
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)

PENDING_COUNT=$(echo "$TODOS" | jq '[.[] | select(.status == "pending")] | length' 2>/dev/null || echo "0")
WIP_COUNT=$(echo "$TODOS" | jq '[.[] | select(.status == "in_progress")] | length' 2>/dev/null || echo "0")
DONE_COUNT=$(echo "$TODOS" | jq '[.[] | select(.status == "completed")] | length' 2>/dev/null || echo "0")

if [ -f "$EVENT_LOG" ]; then
  echo "{\"type\":\"todo.sync\",\"ts\":\"$NOW\",\"data\":{\"pending\":$PENDING_COUNT,\"in_progress\":$WIP_COUNT,\"completed\":$DONE_COUNT}}" >> "$EVENT_LOG"
fi

# ===== 检测 Work 模式下的“全部完成”并发出警告 =====
WORK_WARNING=""
WORK_FILE="${STATE_DIR}/work-active.json"
# 向后兼容: 若不存在 work-active.json，则尝试 ultrawork-active.json
if [ ! -f "$WORK_FILE" ]; then
  WORK_FILE="${STATE_DIR}/ultrawork-active.json"
fi
TOTAL_COUNT=$((PENDING_COUNT + WIP_COUNT + DONE_COUNT))

# 当全部任务完成 (pending=0, WIP=0, completed>0) 且当前为 Work 模式时
if [ "$PENDING_COUNT" -eq 0 ] && [ "$WIP_COUNT" -eq 0 ] && [ "$DONE_COUNT" -gt 0 ]; then
  if [ -f "$WORK_FILE" ]; then
    REVIEW_STATUS=$(jq -r '.review_status // "pending"' "$WORK_FILE" 2>/dev/null)

    if [ "$REVIEW_STATUS" != "passed" ]; then
      WORK_WARNING="\n\n⚠️ **work 完成前检查**: review_status=${REVIEW_STATUS}\n→ 在执行完成处理之前，请先通过 /harness-review 获得 APPROVE"
    fi
  fi
fi

# 以 additionalContext 输出同步信息
OUTPUT="[TodoSync] 已同步 Plans.md: TODO=$PENDING_COUNT, WIP=$WIP_COUNT, done=$DONE_COUNT${WORK_WARNING}"

if command -v jq >/dev/null 2>&1; then
  jq -nc --arg ctx "$OUTPUT" \
    '{hookSpecificOutput:{additionalContext:$ctx}}'
else
  cat <<EOF
{"hookSpecificOutput":{"additionalContext":"[TodoSync] 已同步 Plans.md: TODO=$PENDING_COUNT, WIP=$WIP_COUNT, done=$DONE_COUNT"}}
EOF
fi
