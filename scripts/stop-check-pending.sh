#!/bin/bash
# stop-check-pending.sh
# 在 Stop 时检查未处理的 pending-skills 并发出警告
#
# Usage: 由 Stop hook 自动执行（type: command）
# Input: stdin JSON (Claude Code hooks)
# Output: 面向人的文本警告（直接输出到 stdout）

set +e

STATE_DIR=".claude/state"
PENDING_DIR="${STATE_DIR}/pending-skills"

# 如果没有 pending 目录，则静默退出
if [ ! -d "$PENDING_DIR" ]; then
  exit 0
fi

# 检查 pending 文件
PENDING_FILES=$(ls "$PENDING_DIR"/*.pending 2>/dev/null || true)

if [ -z "$PENDING_FILES" ]; then
  exit 0
fi

# 如果存在未处理的 pending
PENDING_COMMANDS=""
for f in $PENDING_FILES; do
  CMD_NAME=$(basename "$f" .pending)
  PENDING_COMMANDS="${PENDING_COMMANDS}${CMD_NAME}, "
done
PENDING_COMMANDS=$(echo "$PENDING_COMMANDS" | sed 's/, $//')

# 清理 pending（已发出警告）
rm -f "$PENDING_DIR"/*.pending 2>/dev/null || true

# 向 stdout 输出面向人的文本警告
cat <<EOF

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
⚠️  尚未执行质量门的警告
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

以下命令已经执行，但对应的 Skill 没有被调用：
  → ${PENDING_COMMANDS}

这可能导致以下问题：
  1. 使用统计缺失：Skills 的使用历史没有被记录
  2. 质量护栏未执行：评审 / 验证技能可能没有生效

建议：手动执行 /harness-review 完成质量检查。
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

EOF

exit 0
