#!/bin/bash
# stop-cleanup-check.sh
# 用于 Stop Hook：判断是否应在会话结束时建议执行清理
#
# 兼容 Claude Code 2.1.1：使用 command 类型实现，而不是 prompt 类型
# 输出: JSON 格式 {"decision": "approve", "reason": "...", "systemMessage": "..."}

set -euo pipefail

# 判定变量
RECOMMEND_CLEANUP="false"
REASON=""
MESSAGE=""

# 分析 Plans.md
if [ -f "Plans.md" ]; then
  PLANS_LINES=$(wc -l < "Plans.md" | tr -d ' ')
  COMPLETED_TASKS=$(grep -c "\[x\].*cc:完了\|pm:確認済\|cursor:確認済" Plans.md 2>/dev/null || echo "0")

  # 条件 1：完成任务达到 10 件以上
  if [ "$COMPLETED_TASKS" -ge 10 ]; then
    RECOMMEND_CLEANUP="true"
    REASON="completed_tasks >= 10"
    MESSAGE="建议清理：已有 ${COMPLETED_TASKS} 个完成任务（输入“整理一下”可启动 maintenance 技能）"
  fi

  # 条件 2：Plans.md 超过 200 行
  if [ "$PLANS_LINES" -gt 200 ]; then
    RECOMMEND_CLEANUP="true"
    REASON="Plans.md > 200 lines"
    MESSAGE="建议清理：Plans.md 已膨胀到 ${PLANS_LINES} 行（输入“整理一下”可启动 maintenance 技能）"
  fi
fi

# 条件 3：session-log.md 超过 500 行
if [ -f ".claude/memory/session-log.md" ]; then
  SESSION_LOG_LINES=$(wc -l < ".claude/memory/session-log.md" | tr -d ' ')
  if [ "$SESSION_LOG_LINES" -gt 500 ]; then
    RECOMMEND_CLEANUP="true"
    REASON="session-log.md > 500 lines"
    MESSAGE="建议清理：session-log.md 已膨胀到 ${SESSION_LOG_LINES} 行（输入“整理一下”可启动 maintenance 技能）"
  fi
fi

# 条件 4：CLAUDE.md 超过 100 行
if [ -f "CLAUDE.md" ]; then
  CLAUDE_MD_LINES=$(wc -l < "CLAUDE.md" | tr -d ' ')
  if [ "$CLAUDE_MD_LINES" -gt 100 ]; then
    RECOMMEND_CLEANUP="true"
    REASON="CLAUDE.md > 100 lines"
    MESSAGE="建议清理：CLAUDE.md 目前有 ${CLAUDE_MD_LINES} 行（可考虑拆分到 .claude/rules/）"
  fi
fi

# JSON 出力
if [ "$RECOMMEND_CLEANUP" = "true" ]; then
  cat << EOF
{"decision": "approve", "reason": "$REASON", "systemMessage": "$MESSAGE"}
EOF
else
  cat << EOF
{"decision": "approve", "reason": "No cleanup needed", "systemMessage": ""}
EOF
fi
