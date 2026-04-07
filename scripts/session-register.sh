#!/bin/bash
# session-register.sh
# 将会话登记到 active.json（无输出）
#
# 使用方法:
#   ./session-register.sh [session_id]
#
# 若省略 session_id，则从 .claude/state/session.json 读取
# 被 hook 调用时要抑制输出，避免和 JSON 输出混在一起

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ===== 設定 =====
SESSIONS_DIR=".claude/sessions"
ACTIVE_FILE="${SESSIONS_DIR}/active.json"
SESSION_FILE=".claude/state/session.json"
STALE_THRESHOLD=3600  # 超过 1 小时的会话视为 stale

# ===== 辅助函数 =====
get_session_id_from_file() {
  if [ -f "$SESSION_FILE" ] && command -v jq >/dev/null 2>&1; then
    jq -r '.session_id // empty' "$SESSION_FILE" 2>/dev/null
  fi
}

get_current_timestamp() {
  date +%s
}

# ===== 主处理流程 =====
main() {
  # 获取会话 ID（优先使用参数，否则从文件读取）
  local session_id="${1:-}"
  if [ -z "$session_id" ]; then
    session_id=$(get_session_id_from_file)
  fi

  # 没有会话 ID 时不做任何事（也不报错）
  if [ -z "$session_id" ] || [ "$session_id" = "null" ]; then
    exit 0
  fi

  # 没有 jq 时不做任何事
  if ! command -v jq >/dev/null 2>&1; then
    exit 0
  fi

  # 创建目录
  mkdir -p "$SESSIONS_DIR"

  local current_time=$(get_current_timestamp)
  local short_id="${session_id:0:12}"

  # 读取 active.json（不存在时使用空对象）
  local session_data="{}"
  if [ -f "$ACTIVE_FILE" ]; then
    session_data=$(cat "$ACTIVE_FILE" 2>/dev/null || echo "{}")
  fi

  # 为临时文件设置清理逻辑
  local tmp_file=""
  cleanup_tmp() { [ -n "$tmp_file" ] && [ -f "$tmp_file" ] && rm -f "$tmp_file"; }
  trap cleanup_tmp EXIT

  # 注册 / 更新会话
  tmp_file=$(mktemp)
  echo "$session_data" | jq \
    --arg id "$session_id" \
    --arg short "$short_id" \
    --arg time "$current_time" \
    --arg pid "$$" \
    '.[$id] = {
      "short_id": $short,
      "last_seen": ($time | tonumber),
      "pid": $pid,
      "status": "active"
    }' > "$tmp_file" && mv "$tmp_file" "$ACTIVE_FILE"

  # 清理旧会话（超过 24 小时的记录）
  local cleanup_threshold=$((current_time - 86400))
  tmp_file=$(mktemp)
  jq --arg threshold "$cleanup_threshold" \
    'to_entries | map(select(.value.last_seen > ($threshold | tonumber))) | from_entries' \
    "$ACTIVE_FILE" > "$tmp_file" && mv "$tmp_file" "$ACTIVE_FILE"
}

main "$@"
