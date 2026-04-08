#!/bin/bash
# pretooluse-inbox-check.sh
# PreToolUse Hook：在执行工具前检查未读消息
#
# 在执行 Write|Edit 前检查来自其他会话的消息，
# 避免漏掉重要的变更通知
#
# 输入：从 stdin 读取 JSON
# 输出：JSON（hookSpecificOutput）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ===== 设置 =====
SESSIONS_DIR=".claude/sessions"
BROADCAST_FILE="${SESSIONS_DIR}/broadcast.md"
SESSION_FILE=".claude/state/session.json"
CHECK_INTERVAL_FILE="${SESSIONS_DIR}/.last_inbox_check"
CHECK_INTERVAL=300  # 每 5 分钟检查一次（避免通知过于频繁）

# ===== 从 stdin 读取 JSON 输入 =====
INPUT=""
if [ -t 0 ]; then
  : # 如果 stdin 是 TTY，则没有输入
else
  INPUT=$(cat 2>/dev/null || true)
fi

# ===== 检查时间间隔 =====
current_time=$(date +%s)
last_check=0

if [ -f "$CHECK_INTERVAL_FILE" ]; then
  last_check=$(cat "$CHECK_INTERVAL_FILE" 2>/dev/null || echo "0")
fi

time_since_check=$((current_time - last_check))

# 如果仍处于检查间隔内则跳过（不输出任何内容，不影响权限判定）
if [ "$time_since_check" -lt "$CHECK_INTERVAL" ]; then
  exit 0
fi

# 更新时间戳
mkdir -p "$SESSIONS_DIR"
echo "$current_time" > "$CHECK_INTERVAL_FILE"

# ===== 检查未读消息 =====
if [ ! -f "$BROADCAST_FILE" ]; then
  exit 0
fi

# 使用 inbox-check 脚本
UNREAD_COUNT=$(bash "$SCRIPT_DIR/session-inbox-check.sh" --count 2>/dev/null || echo "0")

if [ "$UNREAD_COUNT" -gt 0 ]; then
  # 读取未读消息内容（最多 5 条）
  # 从 session-inbox-check.sh 输出中提取实际消息行
  INBOX_MESSAGES=$(bash "$SCRIPT_DIR/session-inbox-check.sh" 2>/dev/null | grep -E '^\[' | head -5 || echo "")

  if [ -n "$INBOX_MESSAGES" ]; then
    # 对消息内容做转义处理
    ESCAPED_MESSAGES=$(echo "$INBOX_MESSAGES" | sed 's/\\/\\\\/g; s/"/\\"/g; s/$/\\n/' | tr -d '\n' | sed 's/\\n$//')

    # 直接显示消息内容（permissionDecision: "allow" 不会影响权限判定）
    cat <<EOF
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","additionalContext":"📨 来自其他会话的消息 ${UNREAD_COUNT} 条:\\n---\\n${ESCAPED_MESSAGES}\\n---"}}
EOF
  else
    # 如果提取消息失败则回退
    cat <<EOF
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow","additionalContext":"📨 有 ${UNREAD_COUNT} 条来自其他会话的消息"}}
EOF
  fi
else
  # 没有未读消息：不输出任何内容（不影响权限判定）
  :
fi

exit 0
