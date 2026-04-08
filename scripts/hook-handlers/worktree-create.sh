#!/bin/bash
# worktree-create.sh — WorktreeCreate hook handler
# 初始化供 Breezing 并行 worker 使用的 worktree 环境
#
# 输入（stdin JSON）:
#   session_id, cwd, hook_event_name
#
# 设计: WorktreeCreate/Remove 只负责 worktree 专属资源
#       SessionEnd 负责整个会话级资源（职责分离）

set -euo pipefail

# === 从 stdin 读取 JSON payload ===
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null)"
fi

# 如果 payload 为空就跳过
if [ -z "${INPUT}" ]; then
  echo '{"decision":"approve","reason":"WorktreeCreate: no payload"}'
  exit 0
fi

# === 提取字段 ===
SESSION_ID=""
CWD=""

if command -v jq >/dev/null 2>&1; then
  _jq_parsed="$(echo "${INPUT}" | jq -r '[
    (.session_id // ""),
    (.cwd // "")
  ] | @tsv' 2>/dev/null)"
  if [ -n "${_jq_parsed}" ]; then
    IFS=$'\t' read -r SESSION_ID CWD <<< "${_jq_parsed}"
  fi
  unset _jq_parsed
elif command -v python3 >/dev/null 2>&1; then
  _parsed="$(echo "${INPUT}" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('session_id', ''))
    print(d.get('cwd', ''))
except:
    print('')
    print('')
" 2>/dev/null)"
  SESSION_ID="$(echo "${_parsed}" | sed -n '1p')"
  CWD="$(echo "${_parsed}" | sed -n '2p')"
fi

if [ -z "${CWD}" ]; then
  echo '{"decision":"approve","reason":"WorktreeCreate: no cwd"}'
  exit 0
fi

# === 确保 worktree 内存在 .claude/state/ 目录 ===
WORKTREE_STATE_DIR="${CWD}/.claude/state"
mkdir -p "${WORKTREE_STATE_DIR}" 2>/dev/null || true

# === 记录 worker ID（用于 Breezing 团队内识别） ===
WORKTREE_INFO_FILE="${WORKTREE_STATE_DIR}/worktree-info.json"

if command -v jq >/dev/null 2>&1; then
  jq -nc \
    --arg worker_id "${SESSION_ID}" \
    --arg created_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --arg cwd "${CWD}" \
    '{"worker_id":$worker_id,"created_at":$created_at,"cwd":$cwd}' \
    > "${WORKTREE_INFO_FILE}" 2>/dev/null || true
elif command -v python3 >/dev/null 2>&1; then
  python3 -c "
import json, sys
print(json.dumps({
    'worker_id': sys.argv[1],
    'created_at': sys.argv[2],
    'cwd': sys.argv[3]
}, ensure_ascii=False))
" "${SESSION_ID}" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "${CWD}" \
    > "${WORKTREE_INFO_FILE}" 2>/dev/null || true
else
  # 回退：直接写出简易 JSON
  printf '{"worker_id":"%s","created_at":"%s","cwd":"%s"}\n' \
    "${SESSION_ID//\"/\\\"}" \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    "${CWD//\"/\\\"}" \
    > "${WORKTREE_INFO_FILE}" 2>/dev/null || true
fi

# === 响应 ===
echo '{"decision":"approve","reason":"WorktreeCreate: initialized worktree state"}'
exit 0
