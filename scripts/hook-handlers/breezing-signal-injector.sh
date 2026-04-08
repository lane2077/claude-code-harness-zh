#!/bin/bash
# breezing-signal-injector.sh
# 在 UserPromptSubmit hook 中读取 breezing-signals.jsonl 里的未消费信号，
# 并将其注入为 systemMessage。
#
# 用法：自动调用（UserPromptSubmit hook）
# Input: stdin JSON from Claude Code hooks (UserPromptSubmit)
# Output: JSON with optional systemMessage

set +e  # 出错时不要中断

# === 检测项目根目录 ===
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
if [ -f "${PARENT_DIR}/path-utils.sh" ]; then
  source "${PARENT_DIR}/path-utils.sh" 2>/dev/null || true
fi
PROJECT_ROOT="${PROJECT_ROOT:-$(cd "${PARENT_DIR}/.." && pwd)}"
STATE_DIR="${PROJECT_ROOT}/.claude/state"

# === 检查是否存在 breezing 会话 ===
ACTIVE_FILE="${STATE_DIR}/breezing-active.json"
if [ ! -f "${ACTIVE_FILE}" ]; then
  # 非 breezing 会话时跳过
  exit 0
fi

# === 检查信号文件是否存在 ===
SIGNALS_FILE="${STATE_DIR}/breezing-signals.jsonl"
if [ ! -f "${SIGNALS_FILE}" ]; then
  exit 0
fi

# === 读取未消费信号 ===
# 将 consumed_at 为 null 或不存在的记录视为未消费
UNCONSUMED_SIGNALS=""
if command -v jq >/dev/null 2>&1; then
  # 用 jq 提取 consumed_at 为 null 的信号
  UNCONSUMED_SIGNALS="$(grep -v '^$' "${SIGNALS_FILE}" 2>/dev/null | \
    while IFS= read -r line; do
      consumed="$(printf '%s' "${line}" | jq -r '.consumed_at // "null"' 2>/dev/null)"
      if [ "${consumed}" = "null" ]; then
        printf '%s\n' "${line}"
      fi
    done)" || UNCONSUMED_SIGNALS=""
elif command -v python3 >/dev/null 2>&1; then
  UNCONSUMED_SIGNALS="$(python3 -c "
import json, sys
lines = []
try:
    with open('${SIGNALS_FILE}', 'r') as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                d = json.loads(line)
                if d.get('consumed_at') is None:
                    lines.append(line)
            except:
                pass
print('\n'.join(lines))
" 2>/dev/null)" || UNCONSUMED_SIGNALS=""
fi

if [ -z "${UNCONSUMED_SIGNALS}" ]; then
  # 没有未消费信号
  exit 0
fi

# === 将信号整理为消息格式 ===
SYSTEM_MESSAGE=""
SIGNAL_COUNT=0

while IFS= read -r signal_line; do
  [ -z "${signal_line}" ] && continue

  SIGNAL_COUNT=$((SIGNAL_COUNT + 1))
  signal_type=""
  signal_ts=""

  if command -v jq >/dev/null 2>&1; then
    signal_type="$(printf '%s' "${signal_line}" | jq -r '.signal // .type // "unknown"' 2>/dev/null)" || signal_type="unknown"
    signal_ts="$(printf '%s' "${signal_line}" | jq -r '.timestamp // ""' 2>/dev/null)" || signal_ts=""
  fi

  case "${signal_type}" in
    ci_failure_detected)
      conclusion=""
      trigger_cmd=""
      if command -v jq >/dev/null 2>&1; then
        conclusion="$(printf '%s' "${signal_line}" | jq -r '.conclusion // "unknown"' 2>/dev/null)"
        trigger_cmd="$(printf '%s' "${signal_line}" | jq -r '.trigger_command // ""' 2>/dev/null)"
      fi
      SYSTEM_MESSAGE="${SYSTEM_MESSAGE}[SIGNAL:ci_failure_detected] CI 失败（${conclusion}）。触发命令：${trigger_cmd}。建议考虑使用 ci-cd-fixer agent 自动修复。\n"
      ;;
    retake_requested)
      reason=""
      task_id=""
      if command -v jq >/dev/null 2>&1; then
        reason="$(printf '%s' "${signal_line}" | jq -r '.reason // ""' 2>/dev/null)"
        task_id="$(printf '%s' "${signal_line}" | jq -r '.task_id // ""' 2>/dev/null)"
      fi
      SYSTEM_MESSAGE="${SYSTEM_MESSAGE}[SIGNAL:retake_requested] 任务 #${task_id} 被要求重做。原因：${reason}\n"
      ;;
    reviewer_approved)
      task_id=""
      if command -v jq >/dev/null 2>&1; then
        task_id="$(printf '%s' "${signal_line}" | jq -r '.task_id // ""' 2>/dev/null)"
      fi
      SYSTEM_MESSAGE="${SYSTEM_MESSAGE}[SIGNAL:reviewer_approved] 任务 #${task_id} 已通过 reviewer 审核。\n"
      ;;
    escalation_required)
      reason=""
      task_id=""
      if command -v jq >/dev/null 2>&1; then
        reason="$(printf '%s' "${signal_line}" | jq -r '.reason // ""' 2>/dev/null)"
        task_id="$(printf '%s' "${signal_line}" | jq -r '.task_id // ""' 2>/dev/null)"
      fi
      SYSTEM_MESSAGE="${SYSTEM_MESSAGE}[SIGNAL:escalation_required] 任务 #${task_id} 需要升级处理。原因：${reason}\n"
      ;;
    *)
      # 未知信号按原样通知
      SYSTEM_MESSAGE="${SYSTEM_MESSAGE}[SIGNAL:${signal_type}] ${signal_line}\n"
      ;;
  esac
done <<< "${UNCONSUMED_SIGNALS}"

if [ -z "${SYSTEM_MESSAGE}" ] || [ "${SIGNAL_COUNT}" -eq 0 ]; then
  exit 0
fi

# === 写入 consumed_at 并标记为已处理 ===
# 原子更新：写入新文件并补上 consumed_at 后覆盖原文件
CONSUMED_TS="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
LOCK_DIR="${STATE_DIR}/.breezing-signals.lock"

_lock_acquired=0
for _i in $(seq 1 20); do
  if mkdir "${LOCK_DIR}" 2>/dev/null; then
    _lock_acquired=1
    break
  fi
  sleep 0.1
done

if [ "${_lock_acquired}" -eq 1 ]; then
  TMP_NEW_SIGNALS="$(mktemp /tmp/breezing-signals-new.XXXXXX)"

  if command -v jq >/dev/null 2>&1; then
    # 为所有信号补上 consumed_at 后重新写回
    while IFS= read -r line; do
      [ -z "${line}" ] && continue
      consumed="$(printf '%s' "${line}" | jq -r '.consumed_at // "null"' 2>/dev/null)"
      if [ "${consumed}" = "null" ]; then
        printf '%s' "${line}" | jq -c --arg ts "${CONSUMED_TS}" '. + {consumed_at: $ts}' 2>/dev/null >> "${TMP_NEW_SIGNALS}" || printf '%s\n' "${line}" >> "${TMP_NEW_SIGNALS}"
      else
        printf '%s\n' "${line}" >> "${TMP_NEW_SIGNALS}"
      fi
    done < "${SIGNALS_FILE}"

    mv "${TMP_NEW_SIGNALS}" "${SIGNALS_FILE}" 2>/dev/null || rm -f "${TMP_NEW_SIGNALS}"
  else
    rm -f "${TMP_NEW_SIGNALS}"
  fi

  rmdir "${LOCK_DIR}" 2>/dev/null || true
fi

# === 作为 systemMessage 输出 ===
HEADER="[breezing-signal-injector] 当前有 ${SIGNAL_COUNT} 条未消费信号：\n"
FULL_MESSAGE="${HEADER}${SYSTEM_MESSAGE}"

if command -v jq >/dev/null 2>&1; then
  jq -nc --arg msg "${FULL_MESSAGE}" '{"systemMessage": $msg}'
else
  # jq 不可用时做简单转义
  _escaped="${FULL_MESSAGE//\\/\\\\}"
  _escaped="${_escaped//\"/\\\"}"
  printf '{"systemMessage":"%s"}\n' "${_escaped}"
fi

exit 0
