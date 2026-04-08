#!/bin/bash
# stop-plans-reminder.sh
# 用于 Stop Hook：提醒更新 Plans.md 的 marker
#
# 兼容 Claude Code 2.1.1：使用 command 类型实现，而不是 prompt 类型
# 输出: JSON 格式 {"decision": "approve", "reason": "...", "systemMessage": "..."}

set -euo pipefail

# 判定变量
NEED_REMINDER="false"
REASON=""
MESSAGE=""

# 检查是否存在变更
HAS_CHANGES="false"

# Git 未提交改动
if [ -d ".git" ]; then
  GIT_UNCOMMITTED=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ' || echo "0")
  if [ "$GIT_UNCOMMITTED" -gt 0 ]; then
    HAS_CHANGES="true"
  fi
fi

# 当前会话中的变更
if [ -f ".claude/state/session.json" ] && command -v jq >/dev/null 2>&1; then
  SESSION_CHANGES=$(jq '.changes_this_session // 0' .claude/state/session.json 2>/dev/null || echo "0")
  if [ "$SESSION_CHANGES" != "0" ] && [ "$SESSION_CHANGES" != "null" ]; then
    HAS_CHANGES="true"
  fi
fi

# 仅在存在变更时检查 Plans.md
if [ "$HAS_CHANGES" = "true" ] && [ -f "Plans.md" ]; then
  PM_PENDING=$(( $(grep -c "pm:依頼中" Plans.md 2>/dev/null || echo "0") + $(grep -c "cursor:依頼中" Plans.md 2>/dev/null || echo "0") ))
  CC_WIP=$(grep -c "cc:WIP" Plans.md 2>/dev/null || echo "0")
  CC_DONE=$(grep -c "cc:完了" Plans.md 2>/dev/null || echo "0")

  # 如果存在来自 PM 的委托
  if [ "$PM_PENDING" -gt 0 ]; then
    NEED_REMINDER="true"
    REASON="pm_pending_tasks > 0"
    MESSAGE="Plans.md: 当前有 ${PM_PENDING} 个 pm:依頼中。开始工作时请改为 cc:WIP，完成后请改为 cc:完了"
  fi

  # 如果存在 WIP 任务
  if [ "$CC_WIP" -gt 0 ]; then
    NEED_REMINDER="true"
    REASON="cc_wip_tasks > 0"
    MESSAGE="Plans.md: 当前有 ${CC_WIP} 个 cc:WIP。完成后请更新为 cc:完了"
  fi

  # 如果存在已完成任务（等待 PM 确认）
  if [ "$CC_DONE" -gt 0 ]; then
    NEED_REMINDER="true"
    REASON="cc_done_tasks > 0"
    MESSAGE="Plans.md: 当前有 ${CC_DONE} 个 cc:完了。待 PM 确认后请更新为 pm:確認済"
  fi
fi

# JSON 输出
if [ "$NEED_REMINDER" = "true" ]; then
  cat << EOF
{"decision": "approve", "reason": "$REASON", "systemMessage": "$MESSAGE"}
EOF
else
  cat << EOF
{"decision": "approve", "reason": "No reminder needed", "systemMessage": ""}
EOF
fi
