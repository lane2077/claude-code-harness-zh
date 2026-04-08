#!/bin/bash
# userprompt-track-command.sh
# 在 UserPromptSubmit 时检测 slash command 并记录 usage
# + 为必须使用 Skill 的命令创建 pending 文件
#
# Usage: 由 UserPromptSubmit hook 自动执行
# Input: stdin JSON (Claude Code hooks)
# Output: JSON (continue)

set +e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_DIR=".claude/state"
PENDING_DIR="${STATE_DIR}/pending-skills"
RECORD_USAGE="$SCRIPT_DIR/record-usage.js"

# 必须使用 Skill 的命令列表
# 这些命令默认预期会调用 Skill tool
SKILL_REQUIRED_COMMANDS="work|harness-review|validate|plan-with-agent"

# 从 JSON 中提取值（优先使用 jq）
json_get() {
  local json="$1"
  local key="$2"
  local default="${3:-}"

  if command -v jq >/dev/null 2>&1; then
    echo "$json" | jq -r "$key // \"$default\"" 2>/dev/null || echo "$default"
  else
    echo "$default"
  fi
}

# 从 stdin 读取 JSON 输入
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null)"
fi

[ -z "$INPUT" ] && { echo '{"continue":true}'; exit 0; }

# 提取 prompt
PROMPT=$(json_get "$INPUT" ".prompt" "")

# 空 prompt 直接跳过
[ -z "$PROMPT" ] && { echo '{"continue":true}'; exit 0; }

# 检测 slash command（行首以 /xxx 开头）
# 多行输入时只检查第一行
FIRST_LINE=$(echo "$PROMPT" | head -n1)

if [[ "$FIRST_LINE" =~ ^/([a-zA-Z0-9_:/-]+) ]]; then
  RAW_COMMAND="${BASH_REMATCH[1]}"

  # 规范化命令名（去掉插件前缀）
  # /claude-code-harness:core:work → work
  # /claude-code-harness/work → work
  # /work → work
  COMMAND_NAME="$RAW_COMMAND"
  # claude-code-harness:xxx:yyy → yyy（最后一个片段）
  if [[ "$COMMAND_NAME" =~ ^claude-code-harness[:/] ]]; then
    COMMAND_NAME=$(echo "$COMMAND_NAME" | sed 's|.*[:/]||')
  fi

  # 记录命令使用情况
  if [ -f "$RECORD_USAGE" ] && [ -n "$COMMAND_NAME" ]; then
    node "$RECORD_USAGE" command "$COMMAND_NAME" >/dev/null 2>&1 || true
  fi

  # 检查是否属于必须使用 Skill 的命令
  if echo "$COMMAND_NAME" | grep -qiE "^($SKILL_REQUIRED_COMMANDS)$"; then
    # Permission hardening: prompt_preview contains user input,
    # restrict file permissions to owner-only (rwx------/rw-------)
    OLD_UMASK=$(umask)
    umask 077

    # 创建 pending 目录（防止 symlink 绕过）
    if [ -L "$PENDING_DIR" ] || [ -L "$(dirname "$PENDING_DIR")" ]; then
      echo "[track-command] Warning: symlink detected in state path, skipping" >&2
      umask "$OLD_UMASK"
    else
    mkdir -p "$PENDING_DIR"

    # 创建 pending 文件（带时间戳）
    PENDING_FILE="${PENDING_DIR}/${COMMAND_NAME}.pending"
    # Security: refuse if pending file is a symlink
    if [ -L "$PENDING_FILE" ]; then
      echo "[track-command] Warning: symlink detected at $PENDING_FILE, skipping" >&2
      umask "$OLD_UMASK"
    else
    cat > "$PENDING_FILE" <<EOF
{
  "command": "$COMMAND_NAME",
  "started_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "prompt_preview": "$(echo "$PROMPT" | head -c 200 | tr '\n' ' ' | sed 's/"/\\"/g')"
}
EOF

    # Restore original umask
    umask "$OLD_UMASK"
    fi  # end symlink check for PENDING_FILE
    fi  # end symlink check for PENDING_DIR
  fi
fi

echo '{"continue":true}'
exit 0
