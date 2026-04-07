#!/bin/bash
# auto-cleanup-hook.sh
# PostToolUse Hook: 在写入 Plans.md 等文件后自动检查文件大小
#
# 环境变量:
#   $CLAUDE_FILE_PATHS - 已变更的文件路径（空格分隔）
#
# 配置:
#   可在 .claude-code-harness.config.yaml 中自定义阈值

# 默认阈值
PLANS_MAX_LINES=${PLANS_MAX_LINES:-200}
SESSION_LOG_MAX_LINES=${SESSION_LOG_MAX_LINES:-500}
CLAUDE_MD_MAX_LINES=${CLAUDE_MD_MAX_LINES:-100}

# 如果存在配置文件则读取
CONFIG_FILE=".claude-code-harness.config.yaml"
if [ -f "$CONFIG_FILE" ]; then
  # 简易 YAML 解析
  PLANS_MAX_LINES=$(grep -A5 "plans:" "$CONFIG_FILE" | grep "max_lines:" | head -1 | awk '{print $2}' || echo $PLANS_MAX_LINES)
  SESSION_LOG_MAX_LINES=$(grep -A5 "session_log:" "$CONFIG_FILE" | grep "max_lines:" | head -1 | awk '{print $2}' || echo $SESSION_LOG_MAX_LINES)
  CLAUDE_MD_MAX_LINES=$(grep -A5 "claude_md:" "$CONFIG_FILE" | grep "max_lines:" | head -1 | awk '{print $2}' || echo $CLAUDE_MD_MAX_LINES)
fi

# 用于保存反馈的变量
FEEDBACK=""

# 检查每个文件
for file in $CLAUDE_FILE_PATHS; do
  # 检查 Plans.md
  if [[ "$file" == *"Plans.md"* ]] || [[ "$file" == *"plans.md"* ]] || [[ "$file" == *"PLANS.MD"* ]]; then
    if [ -f "$file" ]; then
      lines=$(wc -l < "$file" | tr -d ' ')
      if [ "$lines" -gt "$PLANS_MAX_LINES" ]; then
        FEEDBACK="${FEEDBACK}Plans.md 当前有 ${lines} 行（上限: ${PLANS_MAX_LINES} 行）。建议用 \`/maintenance\` 归档较旧任务。\n"
      fi
    fi
  fi

  # 检查 session-log.md
  if [[ "$file" == *"session-log.md"* ]]; then
    if [ -f "$file" ]; then
      lines=$(wc -l < "$file" | tr -d ' ')
      if [ "$lines" -gt "$SESSION_LOG_MAX_LINES" ]; then
        FEEDBACK="${FEEDBACK}session-log.md 当前有 ${lines} 行（上限: ${SESSION_LOG_MAX_LINES} 行）。建议用 \`/maintenance\` 按月份拆分。\n"
      fi
    fi
  fi

  # 检查 CLAUDE.md
  if [[ "$file" == *"CLAUDE.md"* ]] || [[ "$file" == *"claude.md"* ]]; then
    if [ -f "$file" ]; then
      lines=$(wc -l < "$file" | tr -d ' ')
      if [ "$lines" -gt "$CLAUDE_MD_MAX_LINES" ]; then
        FEEDBACK="${FEEDBACK}CLAUDE.md 当前有 ${lines} 行。建议把非长期必需的信息拆到 docs/ 中，并通过 \`@docs/filename.md\` 引用。\n"
      fi
    fi
  fi
done

# 如果有反馈则输出（反馈给 Claude Code）
if [ -n "$FEEDBACK" ]; then
  echo -e "⚠️ 文件大小警告:\n${FEEDBACK}"
fi

# 始终成功退出（不阻断）
exit 0
