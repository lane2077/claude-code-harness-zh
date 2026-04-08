#!/bin/bash
# plans-format-check.sh
# 检查 Plans.md 格式；如果发现旧格式，则给出警告和迁移建议

set -uo pipefail

PLANS_FILE="${1:-Plans.md}"

# JSON 输出函数
output_json() {
  local status="$1"
  local message="$2"
  local migration_needed="${3:-false}"
  local issues="${4:-[]}"

  cat <<EOF
{
  "status": "$status",
  "message": "$message",
  "migration_needed": $migration_needed,
  "issues": $issues,
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "$message"
  }
}
EOF
}

# 如果 Plans.md 不存在
if [ ! -f "$PLANS_FILE" ]; then
  output_json "skip" "未找到 Plans.md" "false"
  exit 0
fi

# 格式检查
ISSUES=()
MIGRATION_NEEDED=false

# 1. 检查已废弃 marker（cursor:WIP, cursor:完了）
if grep -qE 'cursor:(WIP|完了)' "$PLANS_FILE" 2>/dev/null; then
  MIGRATION_NEEDED=true
  ISSUES+=("\"cursor:WIP 和 cursor:完了 已废弃。请迁移到 pm:依頼中 / pm:確認済。\"")
fi

# 2. 检查 marker 图例章节
if ! grep -qE '## Marker 图例|## Marker Legend' "$PLANS_FILE" 2>/dev/null; then
  ISSUES+=("\"缺少 marker 图例章节。建议从模板中补上。\"")
fi

# 3. 检查是否存在有效的 harness marker
# 新格式: cc:TODO, cc:WIP, cc:WORK, cc:DONE, cc:完了, cc:blocked, pm:依頼中, pm:確認済, cursor:依頼中, cursor:確認済
if ! grep -qE 'cc:(TODO|WIP|WORK|DONE|完了|blocked)|pm:(依頼中|確認済)|cursor:(依頼中|確認済)' "$PLANS_FILE" 2>/dev/null; then
  # 同时检查旧格式（cursor:WIP/完了）
  if ! grep -qE 'cursor:(WIP|完了)' "$PLANS_FILE" 2>/dev/null; then
    ISSUES+=("\"未找到 harness marker（如 cc:TODO、cc:WIP 等）。\"")
  fi
fi

# 输出结果
if [ ${#ISSUES[@]} -eq 0 ]; then
  output_json "ok" "Plans.md 格式是最新的" "false"
else
  ISSUES_JSON=$(printf '%s,' "${ISSUES[@]}" | sed 's/,$//')
  if [ "$MIGRATION_NEEDED" = true ]; then
    output_json "migration_required" "检测到 Plans.md 使用旧格式。可通过 /harness-update 迁移。" "true" "[$ISSUES_JSON]"
  else
    output_json "warning" "Plans.md 存在可改进项" "false" "[$ISSUES_JSON]"
  fi
fi
