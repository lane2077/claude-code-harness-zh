#!/bin/bash
# check-simple-mode.sh
# CLAUDE_CODE_SIMPLE 模式检测工具
#
# Usage:
#   source scripts/check-simple-mode.sh
#   if is_simple_mode; then echo "SIMPLE mode"; fi
#
# Environment:
#   CLAUDE_CODE_SIMPLE=1  → skills / memory / agents 会被禁用 (CC v2.1.50+)
#
# Returns:
#   0 (true)  if SIMPLE mode is active
#   1 (false) if normal mode

# SIMPLE 模式判定
# 当 CLAUDE_CODE_SIMPLE=1 时，Claude Code 会移除 skills / memory / agents
is_simple_mode() {
  [ "${CLAUDE_CODE_SIMPLE:-0}" = "1" ]
}

# 生成 SIMPLE 模式警告消息（简体中文 / 日语 / 英语）
# Args: $1 = lang (zh|ja|en)
# Output: 警告消息字符串
simple_mode_warning() {
  local lang="${1:-zh}"

  if [ "$lang" = "en" ]; then
    cat <<'MSG'
WARNING: CLAUDE_CODE_SIMPLE mode detected (CC v2.1.50+)
- Skills DISABLED: /work, /breezing, /plan-with-agent, /harness-review unavailable
- Agents DISABLED: task-worker, code-reviewer, parallel execution unavailable
- Memory DISABLED: project memory and cross-session learning unavailable
- Hooks ACTIVE: safety guards and session management continue to operate
→ See docs/SIMPLE_MODE_COMPATIBILITY.md for details
MSG
  elif [ "$lang" = "ja" ]; then
    cat <<'MSG'
警告: CLAUDE_CODE_SIMPLE モードが検出されました (CC v2.1.50+)
- スキル無効: /work, /breezing, /plan-with-agent, /harness-review は使用不可
- エージェント無効: task-worker, code-reviewer, 並列実行は使用不可
- メモリ無効: プロジェクトメモリ・セッション間学習は使用不可
- フック有効: 安全ガード・セッション管理は引き続き動作
→ 詳細は docs/SIMPLE_MODE_COMPATIBILITY.md を参照
MSG
  else
    cat <<'MSG'
警告：检测到 CLAUDE_CODE_SIMPLE 模式 (CC v2.1.50+)
- 技能已禁用：/work、/breezing、/plan-with-agent、/harness-review 不可用
- Agent 已禁用：task-worker、code-reviewer、并行执行不可用
- 记忆已禁用：项目记忆和跨会话学习不可用
- Hook 仍然有效：安全防护和会话管理会继续运行
→ 详情见 docs/SIMPLE_MODE_COMPATIBILITY.md
MSG
  fi
}
