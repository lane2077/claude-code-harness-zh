#!/bin/bash
# auto-cleanup-hook.sh
# PostToolUse Hook: 在写入 Plans.md 等文件后自动检查大小
#
# 输入: 通过 stdin 传入 JSON（tool_name、tool_input 等）
# 输出: 通过 additionalContext 返回反馈

set +e

# 读取输入 JSON（Claude Code hooks 会通过 stdin 传入 JSON）
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null)"
fi

# 从 stdin JSON 中获取 file_path / cwd（没有 jq 时尝试 python3）
FILE_PATH=""
CWD=""
if [ -n "$INPUT" ]; then
  if command -v jq >/dev/null 2>&1; then
    FILE_PATH="$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // .tool_response.filePath // empty' 2>/dev/null)"
    CWD="$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)"
  elif command -v python3 >/dev/null 2>&1; then
    eval "$(printf '%s' "$INPUT" | python3 -c '
import json, shlex, sys
try:
    data = json.load(sys.stdin)
except Exception:
    data = {}
cwd = data.get("cwd") or ""
tool_input = data.get("tool_input") or {}
tool_response = data.get("tool_response") or {}
file_path = tool_input.get("file_path") or tool_response.get("filePath") or ""
print(f"CWD_FROM_STDIN={shlex.quote(cwd)}")
print(f"FILE_PATH_FROM_STDIN={shlex.quote(file_path)}")
' 2>/dev/null)"
    FILE_PATH="${FILE_PATH_FROM_STDIN:-}"
    CWD="${CWD_FROM_STDIN:-}"
  fi
fi

# file_path 为空则退出
if [ -z "$FILE_PATH" ]; then
  exit 0
fi

# 如可行则规范化为项目相对路径（绝对路径也能工作，但相对路径更稳定）
if [ -n "$CWD" ] && [[ "$FILE_PATH" == "$CWD/"* ]]; then
  FILE_PATH="${FILE_PATH#$CWD/}"
fi

# 默认阈值
PLANS_MAX_LINES=${PLANS_MAX_LINES:-200}
SESSION_LOG_MAX_LINES=${SESSION_LOG_MAX_LINES:-500}
CLAUDE_MD_MAX_LINES=${CLAUDE_MD_MAX_LINES:-100}

# 存放反馈内容的变量
FEEDBACK=""

# 检查 Plans.md
if [[ "$FILE_PATH" == *"Plans.md"* ]] || [[ "$FILE_PATH" == *"plans.md"* ]]; then
  if [ -f "$FILE_PATH" ]; then
    lines=$(wc -l < "$FILE_PATH" | tr -d ' ')
    if [ "$lines" -gt "$PLANS_MAX_LINES" ]; then
      FEEDBACK="⚠️ Plans.md 当前有 ${lines} 行（上限: ${PLANS_MAX_LINES} 行）。建议用 /maintenance 归档旧任务。"
    fi

    # 在检测到 Plans.md 清理（移动到归档）时，检查 SSOT 是否已同步
    # 如果归档区被编辑，确认是否已事先执行 /memory sync
    if grep -q "📦 归档\|## 归档\|## Marker 图例\|Archive" "$FILE_PATH" 2>/dev/null; then
      # Resolve repository root for consistent state directory lookup
      CWD="${CWD:-$(pwd)}"  # Fallback to pwd if empty
      REPO_ROOT=$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null) || REPO_ROOT="$CWD"
      STATE_DIR="${REPO_ROOT}/.claude/state"

      SSOT_FLAG="${STATE_DIR}/.ssot-synced-this-session"

      if [ ! -f "$SSOT_FLAG" ]; then
        # 如果没有标记，就附加一条 SSOT 同步警告
        SSOT_WARNING="**在清理 Plans.md 前请先执行 /memory sync** - 重要决策或经验可能还没有同步到 SSOT（decisions.md / patterns.md）。"

        if [ -n "$FEEDBACK" ]; then
          FEEDBACK="${FEEDBACK} | ${SSOT_WARNING}"
        else
          FEEDBACK="⚠️ ${SSOT_WARNING}"
        fi
      fi
    fi
  fi
fi

# 检查 session-log.md
if [[ "$FILE_PATH" == *"session-log.md"* ]]; then
  if [ -f "$FILE_PATH" ]; then
    lines=$(wc -l < "$FILE_PATH" | tr -d ' ')
    if [ "$lines" -gt "$SESSION_LOG_MAX_LINES" ]; then
      FEEDBACK="⚠️ session-log.md 当前有 ${lines} 行（上限: ${SESSION_LOG_MAX_LINES} 行）。建议用 /maintenance 按月拆分。"
    fi
  fi
fi

# 检查 CLAUDE.md
if [[ "$FILE_PATH" == *"CLAUDE.md"* ]] || [[ "$FILE_PATH" == *"claude.md"* ]]; then
  if [ -f "$FILE_PATH" ]; then
    lines=$(wc -l < "$FILE_PATH" | tr -d ' ')
    if [ "$lines" -gt "$CLAUDE_MD_MAX_LINES" ]; then
      FEEDBACK="⚠️ CLAUDE.md 当前有 ${lines} 行。请考虑拆分到 .claude/rules/，或移到 docs/ 后通过 @docs/filename.md 引用。"
    fi
  fi
fi

# 如果有反馈，则以 JSON 输出
if [ -n "$FEEDBACK" ]; then
  echo "{\"hookSpecificOutput\": {\"hookEventName\": \"PostToolUse\", \"additionalContext\": \"$FEEDBACK\"}}"
fi

# 始终以成功状态退出
exit 0
