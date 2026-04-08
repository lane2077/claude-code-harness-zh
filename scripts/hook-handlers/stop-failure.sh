#!/bin/bash
# stop-failure.sh
# StopFailure hook handler（v2.1.78+）
#
# 在 API 错误（如限流、认证失败等）导致会话停止失败时触发。
# 会把错误信息写入日志，并在 Breezing 模式下尝试通知 Lead。
#
# Input:  stdin (JSON: { error, session_id, ... })
# Output: 无（仅记录日志）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# 读取 path-utils.sh
if [ -f "${PARENT_DIR}/path-utils.sh" ]; then
  source "${PARENT_DIR}/path-utils.sh"
fi

# 先确认 detect_project_root 已定义，再调用
if declare -F detect_project_root > /dev/null 2>&1; then
  PROJECT_ROOT="${PROJECT_ROOT:-$(detect_project_root 2>/dev/null || pwd)}"
else
  PROJECT_ROOT="${PROJECT_ROOT:-$(pwd)}"
fi

# 状态目录（使用 CLAUDE_PLUGIN_DATA 时按项目隔离）
if [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
  _project_hash="$(printf '%s' "${PROJECT_ROOT}" | { shasum -a 256 2>/dev/null || sha256sum 2>/dev/null || echo "default  -"; } | cut -c1-12)"
  [ -z "${_project_hash}" ] && _project_hash="default"
  STATE_DIR="${CLAUDE_PLUGIN_DATA}/projects/${_project_hash}"
else
  STATE_DIR="${PROJECT_ROOT}/.claude/state"
fi
LOG_FILE="${STATE_DIR}/stop-failures.jsonl"

# === 工具函数 ===

ensure_state_dir() {
  local state_parent
  state_parent="$(dirname "${STATE_DIR}")"

  # Security: 拒绝使用符号链接状态路径，避免覆盖任意文件。
  if [ -L "${state_parent}" ] || [ -L "${STATE_DIR}" ]; then
    return 1
  fi

  mkdir -p "${STATE_DIR}" 2>/dev/null || true
  chmod 700 "${STATE_DIR}" 2>/dev/null || true

  [ -d "${STATE_DIR}" ] || return 1
  [ ! -L "${STATE_DIR}" ] || return 1
  return 0
}

# JSONL 轮转（超过 500 行时截断到 400 行）
rotate_jsonl() {
  local file="$1"

  # Security: 拒绝使用符号链接日志文件或临时文件
  if [ -L "${file}" ] || [ -L "${file}.tmp" ]; then
    return 1
  fi

  local _lines
  _lines="$(wc -l < "${file}" 2>/dev/null)" || _lines=0
  if [ "${_lines}" -gt 500 ] 2>/dev/null; then
    tail -400 "${file}" > "${file}.tmp" 2>/dev/null && \
      mv "${file}.tmp" "${file}" 2>/dev/null || true
  fi
}

# === 从 stdin 读取输入 ===
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null)" || true
fi

# 如果 payload 为空则跳过
if [ -z "${INPUT}" ]; then
  exit 0
fi

# === 确保状态目录存在 ===
if ! ensure_state_dir; then
  exit 0
fi

# === 提取错误信息 ===
ERROR_MSG="unknown"
ERROR_CODE="unknown"
SESSION_ID="unknown"

if command -v jq > /dev/null 2>&1; then
  ERROR_MSG="$(printf '%s' "${INPUT}" | jq -r '.error.message // .error // "unknown"' 2>/dev/null || echo "unknown")"
  ERROR_CODE="$(printf '%s' "${INPUT}" | jq -r '.error.status // .error.code // "unknown"' 2>/dev/null || echo "unknown")"
  SESSION_ID="$(printf '%s' "${INPUT}" | jq -r '.session_id // "unknown"' 2>/dev/null || echo "unknown")"
elif command -v python3 > /dev/null 2>&1; then
  _parsed="$(printf '%s' "${INPUT}" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    err = d.get('error', {})
    if isinstance(err, dict):
        print(err.get('message', 'unknown'))
        print(err.get('status', err.get('code', 'unknown')))
    else:
        print(str(err))
        print('unknown')
    print(d.get('session_id', 'unknown'))
except:
    print('unknown')
    print('unknown')
    print('unknown')
" 2>/dev/null)" || _parsed=""
  if [ -n "${_parsed}" ]; then
    ERROR_MSG="$(echo "${_parsed}" | sed -n '1p')"
    ERROR_CODE="$(echo "${_parsed}" | sed -n '2p')"
    SESSION_ID="$(echo "${_parsed}" | sed -n '3p')"
  fi
fi

TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date +"%Y-%m-%dT%H:%M:%SZ")"

# === 记录到 JSONL（通过 jq/python3 安全转义）===
log_entry=""
if command -v jq > /dev/null 2>&1; then
  log_entry="$(jq -nc \
    --arg event "stop_failure" \
    --arg timestamp "${TIMESTAMP}" \
    --arg session_id "${SESSION_ID}" \
    --arg error_code "${ERROR_CODE}" \
    --arg message "${ERROR_MSG}" \
    '{event:$event, timestamp:$timestamp, session_id:$session_id, error_code:$error_code, message:$message}')"
elif command -v python3 > /dev/null 2>&1; then
  log_entry="$(python3 -c "
import json, sys
print(json.dumps({
    'event': 'stop_failure',
    'timestamp': sys.argv[1],
    'session_id': sys.argv[2],
    'error_code': sys.argv[3],
    'message': sys.argv[4]
}, ensure_ascii=False))
" "${TIMESTAMP}" "${SESSION_ID}" "${ERROR_CODE}" "${ERROR_MSG}" 2>/dev/null)" || log_entry=""
fi

if [ -n "${log_entry}" ]; then
  # Security: 拒绝使用符号链接日志文件
  if [ -L "${LOG_FILE}" ]; then
    exit 0
  fi
  echo "${log_entry}" >> "${LOG_FILE}" 2>/dev/null || true
  rotate_jsonl "${LOG_FILE}"
fi

# === 通知 Lead（429 限流时）===
if [ "${ERROR_CODE}" = "429" ]; then
  # 通过 systemMessage 通知 Lead（遵循 CC hooks 协议）
  # 使用 jq/python3 安全转义 SESSION_ID 并生成 JSON
  _sys_msg=""
  if command -v jq > /dev/null 2>&1; then
    _sys_msg="$(jq -nc --arg sid "${SESSION_ID}" \
      '{systemMessage: ("[StopFailure] Worker " + $sid + " 因速率限制 (429) 停止。请让 Breezing Lead 在指数退避后尝试自动恢复。")}')"
  elif command -v python3 > /dev/null 2>&1; then
    _sys_msg="$(python3 -c "
import json, sys
print(json.dumps({'systemMessage': '[StopFailure] Worker ' + sys.argv[1] + ' 因速率限制 (429) 停止。请让 Breezing Lead 在指数退避后尝试自动恢复。'}, ensure_ascii=False))
" "${SESSION_ID}" 2>/dev/null)" || _sys_msg=""
  fi
  [ -n "${_sys_msg}" ] && echo "${_sys_msg}"
fi

# 同时输出到 stderr（便于调试）
echo "[StopFailure] session=${SESSION_ID} code=${ERROR_CODE} msg=${ERROR_MSG}" >&2

exit 0
