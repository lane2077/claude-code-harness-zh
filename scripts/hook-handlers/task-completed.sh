#!/bin/bash
# task-completed.sh
# TaskCompleted hook handler
# 在任务完成时写入时间线记录
#
# Input: stdin JSON from Claude Code hooks
# Output: JSON to approve the event

set -euo pipefail

# === 设置 ===
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# 读取 path-utils.sh
if [ -f "${PARENT_DIR}/path-utils.sh" ]; then
  source "${PARENT_DIR}/path-utils.sh"
fi

# 检测项目根目录
PROJECT_ROOT="${PROJECT_ROOT:-$(detect_project_root 2>/dev/null || pwd)}"

# 时间线文件
STATE_DIR="${PROJECT_ROOT}/.claude/state"
TIMELINE_FILE="${STATE_DIR}/breezing-timeline.jsonl"
PENDING_FIX_PROPOSALS_FILE="${STATE_DIR}/pending-fix-proposals.jsonl"
FINALIZE_MARKER_FILE="${STATE_DIR}/harness-mem-finalize-work-completed.json"
TOTAL_TASKS=0
COMPLETED_COUNT=0

# === 工具函数 ===

ensure_state_dir() {
  mkdir -p "${STATE_DIR}" 2>/dev/null || true
  chmod 700 "${STATE_DIR}" 2>/dev/null || true
}

# JSONL 轮转（超过 500 行时截断到 400 行）
rotate_jsonl() {
  local file="$1"
  local _lines
  _lines="$(wc -l < "${file}" 2>/dev/null)" || _lines=0
  if [ "${_lines}" -gt 500 ] 2>/dev/null; then
    tail -400 "${file}" > "${file}.tmp" 2>/dev/null && \
      mv "${file}.tmp" "${file}" 2>/dev/null || true
  fi
}

get_timestamp() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

sanitize_inline_text() {
  local input="${1:-}"
  input="${input//$'\n'/ }"
  input="${input//|/ /}"
  input="${input//  / }"
  printf '%s' "${input}"
}

path_has_symlink_component_within_root() {
  local path="${1:-}"
  local root="${2:-}"
  [ -z "${path}" ] && return 1
  [ -z "${root}" ] && return 1

  path="${path%/}"
  root="${root%/}"

  while [ -n "${path}" ]; do
    if [ -L "${path}" ]; then
      return 0
    fi
    [ "${path}" = "${root}" ] && break
    path="$(dirname "${path}")"
    [ "${path}" = "." ] && break
  done

  [ -L "${root}" ]
}

build_fix_task_id() {
  local source_task_id="${1:-}"
  if [[ "${source_task_id}" =~ ^(.+)\.fix([0-9]+)$ ]]; then
    printf '%s.fix%d' "${BASH_REMATCH[1]}" "$((BASH_REMATCH[2] + 1))"
  elif [[ "${source_task_id}" =~ ^(.+)\.fix$ ]]; then
    printf '%s.fix2' "${BASH_REMATCH[1]}"
  else
    printf '%s.fix' "${source_task_id}"
  fi
}

upsert_fix_proposal() {
  local proposal_json="${1:-}"
  [ -z "${proposal_json}" ] && return 1

  if path_has_symlink_component_within_root "${STATE_DIR}" "${PROJECT_ROOT}" || [ -L "${PENDING_FIX_PROPOSALS_FILE}" ]; then
    return 1
  fi

  if command -v python3 >/dev/null 2>&1; then
    FIX_PROPOSAL_JSON="${proposal_json}" python3 - "${PENDING_FIX_PROPOSALS_FILE}" <<'PY'
import json
import os
import sys
from pathlib import Path

path = Path(sys.argv[1])
proposal = json.loads(os.environ["FIX_PROPOSAL_JSON"])
if path.is_symlink():
    sys.exit(1)
rows = []
if path.exists():
    for raw in path.read_text().splitlines():
        raw = raw.strip()
        if not raw:
            continue
        try:
            row = json.loads(raw)
        except Exception:
            continue
        if row.get("source_task_id") != proposal.get("source_task_id"):
            rows.append(row)
rows.append(proposal)
path.parent.mkdir(parents=True, exist_ok=True)
with path.open("w", encoding="utf-8") as fh:
    for row in rows:
        fh.write(json.dumps(row, ensure_ascii=False) + "\n")
PY
    return $?
  fi

  return 1
}

resolve_session_state_field() {
  local field="${1:-}"
  [ -z "${field}" ] && return 1
  [ -f "${STATE_DIR}/session.json" ] || return 1

  if command -v jq >/dev/null 2>&1; then
    jq -r --arg field "${field}" '.[$field] // empty' "${STATE_DIR}/session.json" 2>/dev/null
    return $?
  fi

  if command -v python3 >/dev/null 2>&1; then
    python3 - "${STATE_DIR}/session.json" "${field}" <<'PY'
import json
import sys

try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
    value = data.get(sys.argv[2], "")
    if value is None:
        value = ""
    print(value)
except Exception:
    print("")
PY
    return $?
  fi

  return 1
}

resolve_finalize_session_id() {
  if [ -n "${SESSION_ID:-}" ]; then
    printf '%s' "${SESSION_ID}"
    return 0
  fi

  resolve_session_state_field "session_id"
}

resolve_finalize_project_name() {
  if [ -n "${PROJECT_NAME:-}" ]; then
    printf '%s' "${PROJECT_NAME}"
    return 0
  fi

  local session_project=""
  session_project="$(resolve_session_state_field "project_name" 2>/dev/null || true)"
  if [ -n "${session_project}" ]; then
    printf '%s' "${session_project}"
    return 0
  fi

  basename "${PROJECT_ROOT}"
}

finalize_marker_exists_for_session() {
  local session_id="${1:-}"
  [ -n "${session_id}" ] || return 1
  [ -f "${FINALIZE_MARKER_FILE}" ] || return 1

  if path_has_symlink_component_within_root "${STATE_DIR}" "${PROJECT_ROOT}" || [ -L "${FINALIZE_MARKER_FILE}" ]; then
    return 1
  fi

  if command -v jq >/dev/null 2>&1; then
    jq -e --arg sid "${session_id}" \
      '.session_id == $sid and .summary_mode == "work_completed" and .status == "success"' \
      "${FINALIZE_MARKER_FILE}" >/dev/null 2>&1
    return $?
  fi

  if command -v python3 >/dev/null 2>&1; then
    python3 - "${FINALIZE_MARKER_FILE}" "${session_id}" <<'PY'
import json
import sys

try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(1)

ok = (
    data.get("session_id") == sys.argv[2]
    and data.get("summary_mode") == "work_completed"
    and data.get("status") == "success"
)
sys.exit(0 if ok else 1)
PY
    return $?
  fi

  return 1
}

write_finalize_marker() {
  local session_id="${1:-}"
  local project_name="${2:-}"
  local finalized_at="${3:-}"
  [ -n "${session_id}" ] || return 0

  if path_has_symlink_component_within_root "${STATE_DIR}" "${PROJECT_ROOT}" || [ -L "${FINALIZE_MARKER_FILE}" ]; then
    return 0
  fi

  local marker_json=""
  if command -v jq >/dev/null 2>&1; then
    marker_json="$(jq -nc \
      --arg session_id "${session_id}" \
      --arg project "${project_name}" \
      --arg finalized_at "${finalized_at}" \
      '{session_id:$session_id, project:$project, summary_mode:"work_completed", finalized_at:$finalized_at, status:"success"}')"
  elif command -v python3 >/dev/null 2>&1; then
    marker_json="$(python3 - "${session_id}" "${project_name}" "${finalized_at}" <<'PY'
import json
import sys

print(json.dumps({
    "session_id": sys.argv[1],
    "project": sys.argv[2],
    "summary_mode": "work_completed",
    "finalized_at": sys.argv[3],
    "status": "success",
}, ensure_ascii=False))
PY
)"
  fi

  [ -n "${marker_json}" ] || return 0

  printf '%s\n' "${marker_json}" > "${FINALIZE_MARKER_FILE}.tmp" 2>/dev/null && \
    mv "${FINALIZE_MARKER_FILE}.tmp" "${FINALIZE_MARKER_FILE}" 2>/dev/null || \
    rm -f "${FINALIZE_MARKER_FILE}.tmp" 2>/dev/null || true
}

maybe_finalize_harness_mem_on_completion() {
  [ "${TOTAL_TASKS}" -gt 0 ] 2>/dev/null || return 0
  [ "${COMPLETED_COUNT}" -ge "${TOTAL_TASKS}" ] 2>/dev/null || return 0
  command -v curl >/dev/null 2>&1 || return 0

  local session_id=""
  session_id="$(resolve_finalize_session_id 2>/dev/null || true)"
  [ -n "${session_id}" ] || return 0

  if finalize_marker_exists_for_session "${session_id}"; then
    return 0
  fi

  local project_name=""
  project_name="$(resolve_finalize_project_name 2>/dev/null || true)"
  [ -n "${project_name}" ] || project_name="$(basename "${PROJECT_ROOT}")"

  local payload=""
  if command -v jq >/dev/null 2>&1; then
    payload="$(jq -nc \
      --arg project "${project_name}" \
      --arg session_id "${session_id}" \
      --arg summary_mode "work_completed" \
      '{project:$project, session_id:$session_id, summary_mode:$summary_mode}')"
  elif command -v python3 >/dev/null 2>&1; then
    payload="$(python3 - "${project_name}" "${session_id}" <<'PY'
import json
import sys

print(json.dumps({
    "project": sys.argv[1],
    "session_id": sys.argv[2],
    "summary_mode": "work_completed",
}, ensure_ascii=False))
PY
)"
  fi

  [ -n "${payload}" ] || return 0

  local base_url="${HARNESS_MEM_BASE_URL:-http://localhost:${HARNESS_MEM_PORT:-37888}}"
  if curl -sf -X POST "${base_url}/v1/sessions/finalize" \
    -H "Content-Type: application/json" \
    -d "${payload}" \
    --connect-timeout 3 \
    --max-time 5 \
    >/dev/null 2>&1; then
    write_finalize_marker "${session_id}" "${project_name}" "${TS}"
  fi
}

# === 从 stdin 读取 JSON 载荷 ===
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null)"
fi

# 载荷为空时跳过
if [ -z "${INPUT}" ]; then
  echo '{"decision":"approve","reason":"TaskCompleted: no payload"}'
  exit 0
fi

# === 提取字段 ===
TEAMMATE_NAME=""
TASK_ID=""
TASK_SUBJECT=""
TASK_DESCRIPTION=""
AGENT_ID=""
AGENT_TYPE=""
REQUEST_CONTINUE=""
STOP_REASON=""

if command -v jq >/dev/null 2>&1; then
  TEAMMATE_NAME="$(printf '%s' "${INPUT}" | jq -r '.teammate_name // .agent_name // ""' 2>/dev/null || true)"
  TASK_ID="$(printf '%s' "${INPUT}" | jq -r '.task_id // ""' 2>/dev/null || true)"
  TASK_SUBJECT="$(printf '%s' "${INPUT}" | jq -r '.task_subject // .subject // ""' 2>/dev/null || true)"
  TASK_DESCRIPTION="$(printf '%s' "${INPUT}" | jq -r '(.task_description // .description // "" | tostring)[0:100]' 2>/dev/null || true)"
  AGENT_ID="$(printf '%s' "${INPUT}" | jq -r '.agent_id // ""' 2>/dev/null || true)"
  AGENT_TYPE="$(printf '%s' "${INPUT}" | jq -r '.agent_type // ""' 2>/dev/null || true)"
  REQUEST_CONTINUE="$(printf '%s' "${INPUT}" | jq -r '(if has("continue") then (.continue | tostring) else "" end)' 2>/dev/null || true)"
  STOP_REASON="$(printf '%s' "${INPUT}" | jq -r '.stopReason // .stop_reason // ""' 2>/dev/null || true)"
elif command -v python3 >/dev/null 2>&1; then
  _parsed="$(printf '%s' "${INPUT}" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('teammate_name', d.get('agent_name', '')))
    print(d.get('task_id', ''))
    print(d.get('task_subject', d.get('subject', '')))
    print(str(d.get('task_description', d.get('description', '')))[:100])
    print(d.get('agent_id', ''))
    print(d.get('agent_type', ''))
    cont = d.get('continue', '')
    print(str(cont).lower() if isinstance(cont, bool) else str(cont))
    print(d.get('stopReason', d.get('stop_reason', '')))
except:
    print('')
    print('')
    print('')
    print('')
    print('')
    print('')
    print('')
    print('')
" 2>/dev/null)"
  TEAMMATE_NAME="$(echo "${_parsed}" | sed -n '1p')"
  TASK_ID="$(echo "${_parsed}" | sed -n '2p')"
  TASK_SUBJECT="$(echo "${_parsed}" | sed -n '3p')"
  TASK_DESCRIPTION="$(echo "${_parsed}" | sed -n '4p')"
  AGENT_ID="$(echo "${_parsed}" | sed -n '5p')"
  AGENT_TYPE="$(echo "${_parsed}" | sed -n '6p')"
  REQUEST_CONTINUE="$(echo "${_parsed}" | sed -n '7p')"
  STOP_REASON="$(echo "${_parsed}" | sed -n '8p')"
fi

# === 记录时间线（用 jq -nc 安全构造 JSON） ===
ensure_state_dir
TS="$(get_timestamp)"

if command -v jq >/dev/null 2>&1; then
  log_entry="$(jq -nc \
    --arg event "task_completed" \
    --arg teammate "${TEAMMATE_NAME}" \
    --arg task_id "${TASK_ID}" \
    --arg subject "${TASK_SUBJECT}" \
    --arg description "${TASK_DESCRIPTION}" \
    --arg agent_id "${AGENT_ID}" \
    --arg agent_type "${AGENT_TYPE}" \
    --arg timestamp "${TS}" \
    '{event:$event, teammate:$teammate, task_id:$task_id, subject:$subject, description:$description, agent_id:$agent_id, agent_type:$agent_type, timestamp:$timestamp}')"
else
  # 回退方案：用 python3 安全转义
  log_entry="$(python3 -c "
import json, sys
print(json.dumps({
    'event': 'task_completed',
    'teammate': sys.argv[1],
    'task_id': sys.argv[2],
    'subject': sys.argv[3],
    'description': sys.argv[4],
    'agent_id': sys.argv[5],
    'agent_type': sys.argv[6],
    'timestamp': sys.argv[7]
}, ensure_ascii=False))
" "${TEAMMATE_NAME}" "${TASK_ID}" "${TASK_SUBJECT}" "${TASK_DESCRIPTION}" "${AGENT_ID}" "${AGENT_TYPE}" "${TS}" 2>/dev/null)" || log_entry=""
fi

if [ -n "${log_entry}" ]; then
  echo "${log_entry}" >> "${TIMELINE_FILE}" 2>/dev/null || true
  rotate_jsonl "${TIMELINE_FILE}"
fi

# === 生成信号（动态编排） ===
SIGNALS_FILE="${STATE_DIR}/breezing-signals.jsonl"
BREEZING_ACTIVE="${STATE_DIR}/breezing-active.json"

# 仅在 breezing 会话激活时生成信号
if [ -f "${BREEZING_ACTIVE}" ]; then
  # 获取会话 ID（用于限定信号的会话作用域）
  SESSION_ID=""
  if command -v jq >/dev/null 2>&1; then
    SESSION_ID="$(jq -r '.session_id // ""' "${BREEZING_ACTIVE}" 2>/dev/null)" || SESSION_ID=""
  elif command -v python3 >/dev/null 2>&1; then
    SESSION_ID="$(python3 -c "
import json, sys
try:
    d = json.load(open(sys.argv[1]))
    print(d.get('session_id', ''))
except:
    print('')
" "${BREEZING_ACTIVE}" 2>/dev/null)" || SESSION_ID=""
  fi

  # 从 breezing-active.json 获取当前批次的任务 ID 列表和总任务数
  TOTAL_TASKS=0
  CURRENT_BATCH_IDS=""
  if command -v jq >/dev/null 2>&1; then
    # Progressive Batching：从当前 in_progress 批次中获取
    _batch_info="$(jq -r '
      (.batching.batches // [] | map(select(.status == "in_progress")) | .[0].task_ids // []) as $ids |
      ($ids | length) as $len |
      ($ids | join(",")) as $csv |
      "\($len)\t\($csv)"
    ' "${BREEZING_ACTIVE}" 2>/dev/null)" || _batch_info=""
    if [ -n "${_batch_info}" ]; then
      TOTAL_TASKS="$(printf '%s' "${_batch_info}" | cut -f1)"
      CURRENT_BATCH_IDS="$(printf '%s' "${_batch_info}" | cut -f2)"
    fi
    # 若不是 batching 模式，则用 plans_md_mapping 的键数估算
    if [ "${TOTAL_TASKS}" = "0" ] || [ "${TOTAL_TASKS}" = "null" ] || [ -z "${TOTAL_TASKS}" ]; then
      TOTAL_TASKS="$(jq -r '.plans_md_mapping // {} | keys | length' "${BREEZING_ACTIVE}" 2>/dev/null)" || TOTAL_TASKS=0
      # 非批次模式：将 plans_md_mapping 的键作为批次 ID
      CURRENT_BATCH_IDS="$(jq -r '.plans_md_mapping // {} | keys | join(",")' "${BREEZING_ACTIVE}" 2>/dev/null)" || CURRENT_BATCH_IDS=""
    fi
    unset _batch_info
  fi

  # 只统计当前批次中的任务完成数（排除前一批次的完成记录）
  # 每个任务 ID 只要存在就 +1（避免因返工等造成重复计数）
  # grep -F：使用固定字符串匹配，规避元字符风险
  COMPLETED_COUNT=0
  if [ -f "${TIMELINE_FILE}" ] && [ -n "${CURRENT_BATCH_IDS}" ]; then
    IFS=',' read -ra _batch_id_arr <<< "${CURRENT_BATCH_IDS}"
    for _bid in "${_batch_id_arr[@]}"; do
      _bid="$(printf '%s' "${_bid}" | tr -d '[:space:]')"
      if [ -n "${_bid}" ]; then
        if grep -Fq "\"task_id\":\"${_bid}\"" "${TIMELINE_FILE}" 2>/dev/null; then
          COMPLETED_COUNT=$(( COMPLETED_COUNT + 1 ))
        fi
      fi
    done
    unset _batch_id_arr _bid
  elif [ -f "${TIMELINE_FILE}" ]; then
    # 回退：如果拿不到批次 ID，就统计整体数量
    COMPLETED_COUNT="$(grep -Fc '"event":"task_completed"' "${TIMELINE_FILE}" 2>/dev/null)" || COMPLETED_COUNT=0
  fi

  # 信号去重辅助：按会话作用域检查重复
  # 若有 SESSION_ID，则按会话维度去重；否则按全局去重
  _signal_exists() {
    local sig_type="$1"
    if [ -n "${SESSION_ID}" ] && [ -f "${SIGNALS_FILE}" ]; then
      # 检查是否存在同时包含 signal 和 session_id 的同一条记录
      grep -F "\"${sig_type}\"" "${SIGNALS_FILE}" 2>/dev/null | grep -Fq "\"session_id\":\"${SESSION_ID}\"" 2>/dev/null
    else
      grep -Fq "\"${sig_type}\"" "${SIGNALS_FILE}" 2>/dev/null
    fi
  }

  # 构造信号 JSON 的辅助函数
  _build_signal_json() {
    local sig_type="$1" completed="$2" total="$3" ts="$4"
    if command -v jq >/dev/null 2>&1; then
      jq -nc \
        --arg signal "${sig_type}" \
        --arg session_id "${SESSION_ID}" \
        --arg completed "${completed}" \
        --arg total "${total}" \
        --arg timestamp "${ts}" \
        '{signal:$signal, session_id:$session_id, completed:$completed, total:$total, timestamp:$timestamp}'
    elif command -v python3 >/dev/null 2>&1; then
      python3 -c "
import json, sys
print(json.dumps({
    'signal': sys.argv[1],
    'session_id': sys.argv[2],
    'completed': sys.argv[3],
    'total': sys.argv[4],
    'timestamp': sys.argv[5]
}, ensure_ascii=False))
" "${sig_type}" "${SESSION_ID}" "${completed}" "${total}" "${ts}" 2>/dev/null
    fi
  }

  # 50% 完成信号：建议进行部分审查
  # 用 -ge 兼容同时完成等跨阈值场景，并结合已发出检查避免重复
  # 使用向上取整避免过早触发阈值
  # HALF>1 防护：批次大小为 1-2 时无需部分审查（整体审查已足够）
  if [ "${TOTAL_TASKS}" -gt 0 ] 2>/dev/null; then
    HALF=$(( (TOTAL_TASKS + 1) / 2 ))
    if [ "${COMPLETED_COUNT}" -ge "${HALF}" ] && [ "${HALF}" -gt 1 ] 2>/dev/null; then
      if ! _signal_exists "partial_review_recommended"; then
        SIGNAL_ENTRY="$(_build_signal_json "partial_review_recommended" "${COMPLETED_COUNT}" "${TOTAL_TASKS}" "${TS}")" || SIGNAL_ENTRY=""
        if [ -n "${SIGNAL_ENTRY}" ]; then
          printf '%s\n' "${SIGNAL_ENTRY}" >> "${SIGNALS_FILE}" 2>/dev/null || true
        fi
      fi
    fi

    # 60% 完成信号：建议登记下一批任务（用于 Progressive Batch）
    # 向上取整：(n * 60 + 99) / 100，避免因截断导致过早触发
    SIXTY_PCT=$(( (TOTAL_TASKS * 60 + 99) / 100 ))
    if [ "${COMPLETED_COUNT}" -ge "${SIXTY_PCT}" ] && [ "${SIXTY_PCT}" -gt 0 ] 2>/dev/null; then
      if ! _signal_exists "next_batch_recommended"; then
        BATCH_SIGNAL="$(_build_signal_json "next_batch_recommended" "${COMPLETED_COUNT}" "${TOTAL_TASKS}" "${TS}")" || BATCH_SIGNAL=""
        if [ -n "${BATCH_SIGNAL}" ]; then
          printf '%s\n' "${BATCH_SIGNAL}" >> "${SIGNALS_FILE}" 2>/dev/null || true
        fi
      fi
    fi
  fi
fi

# === 测试结果检查逻辑 ===
# 检查 auto-test-runner 的结果文件，未执行或失败时以 exit 2 升级处理
TEST_RESULT_FILE="${STATE_DIR}/test-result.json"
QUALITY_GATE_FILE="${STATE_DIR}/task-quality-gate.json"

# 按任务 ID 更新失败计数
# $1: task_id, $2: "increment"|"reset"
update_failure_count() {
  local tid="$1"
  local action="$2"
  [ -z "${tid}" ] && return 0

  if command -v jq >/dev/null 2>&1; then
    local current_count=0
    if [ -f "${QUALITY_GATE_FILE}" ]; then
      current_count="$(jq -r --arg tid "${tid}" '.[$tid].failure_count // 0' "${QUALITY_GATE_FILE}" 2>/dev/null)" || current_count=0
    fi
    local new_count=0
    if [ "${action}" = "increment" ]; then
      new_count=$(( current_count + 1 ))
    fi
    # 更新文件（不存在时则新建）
    local existing="{}"
    if [ -f "${QUALITY_GATE_FILE}" ]; then
      existing="$(cat "${QUALITY_GATE_FILE}" 2>/dev/null)" || existing="{}"
    fi
    jq -n \
      --argjson existing "${existing}" \
      --arg tid "${tid}" \
      --argjson count "${new_count}" \
      --arg ts "${TS}" \
      --arg action "${action}" \
      '$existing * {($tid): {"failure_count": $count, "last_action": $action, "updated_at": $ts}}' \
      > "${QUALITY_GATE_FILE}.tmp" 2>/dev/null && \
      mv "${QUALITY_GATE_FILE}.tmp" "${QUALITY_GATE_FILE}" 2>/dev/null || true
    echo "${new_count}"
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c "
import json, sys
tid, action, ts = sys.argv[1], sys.argv[2], sys.argv[3]
path = sys.argv[4]
try:
    data = json.load(open(path))
except Exception:
    data = {}
entry = data.get(tid, {})
count = entry.get('failure_count', 0)
if action == 'increment':
    count += 1
else:
    count = 0
data[tid] = {'failure_count': count, 'last_action': action, 'updated_at': ts}
json.dump(data, open(path, 'w'), ensure_ascii=False, indent=2)
print(count)
" "${tid}" "${action}" "${TS}" "${QUALITY_GATE_FILE}" 2>/dev/null || echo "0"
  else
    echo "0"
  fi
}

check_test_result() {
  # 结果文件不存在：测试尚未执行
  if [ ! -f "${TEST_RESULT_FILE}" ]; then
    return 0  # 未执行时跳过（有些项目本来就不需要测试）
  fi

  # 读取结果文件
  local status=""
  if command -v jq >/dev/null 2>&1; then
    status="$(jq -r '.status // ""' "${TEST_RESULT_FILE}" 2>/dev/null)" || status=""
  elif command -v python3 >/dev/null 2>&1; then
    status="$(python3 -c "
import json, sys
try:
    d = json.load(open(sys.argv[1]))
    print(d.get('status', ''))
except:
    print('')
" "${TEST_RESULT_FILE}" 2>/dev/null)" || status=""
  fi

  # status=failed 时判定为失败
  if [ "${status}" = "failed" ]; then
    return 1
  fi

  return 0
}

if ! check_test_result; then
  # 测试失败：增加失败计数
  FAIL_COUNT="$(update_failure_count "${TASK_ID}" "increment")"

  # 同时写入时间线
  FAIL_ENTRY=""
  if command -v jq >/dev/null 2>&1; then
    FAIL_ENTRY="$(jq -nc \
      --arg event "test_result_failed" \
      --arg teammate "${TEAMMATE_NAME}" \
      --arg task_id "${TASK_ID}" \
      --arg subject "${TASK_SUBJECT}" \
      --arg timestamp "${TS}" \
      --arg failure_count "${FAIL_COUNT}" \
      '{event:$event, teammate:$teammate, task_id:$task_id, subject:$subject, timestamp:$timestamp, failure_count:$failure_count}')"
  fi
  if [ -n "${FAIL_ENTRY}" ]; then
    echo "${FAIL_ENTRY}" >> "${TIMELINE_FILE}" 2>/dev/null || true
  fi

  # 连续失败 3 次时升级处理（D21 自动化：exit 0 + stderr 输出）
  ESCALATION_THRESHOLD=3
  if [ "${FAIL_COUNT}" -ge "${ESCALATION_THRESHOLD}" ] 2>/dev/null; then
    # 从测试结果中收集原因分类、建议动作和尝试历史
    _last_cmd=""
    _last_output=""
    _failure_category="unknown"
    _recommended_action=""

    if [ -f "${TEST_RESULT_FILE}" ]; then
      if command -v jq >/dev/null 2>&1; then
        _last_cmd="$(jq -r '.command // ""' "${TEST_RESULT_FILE}" 2>/dev/null)" || _last_cmd=""
        _last_output="$(jq -r '.output // ""' "${TEST_RESULT_FILE}" 2>/dev/null | head -20)" || _last_output=""
      elif command -v python3 >/dev/null 2>&1; then
        _parsed_result="$(python3 -c "
import json, sys
try:
    d = json.load(open(sys.argv[1]))
    print(d.get('command', ''))
    print('---OUTPUT---')
    out = d.get('output', '')
    print('\n'.join(str(out).split('\n')[:20]))
except Exception as e:
    print('')
    print('---OUTPUT---')
" "${TEST_RESULT_FILE}" 2>/dev/null)"
        _last_cmd="$(echo "${_parsed_result}" | head -1)"
        _last_output="$(echo "${_parsed_result}" | tail -n +3)"
      fi
    fi

    # 原因分类（根据测试输出中的关键词推断）
    if echo "${_last_output}" | grep -qi "syntax\|SyntaxError\|parse error\|unexpected token"; then
      _failure_category="syntax_error"
      _recommended_action="请修复语法错误，并检查代码语法。"
    elif echo "${_last_output}" | grep -qi "cannot find module\|module not found\|import.*error\|ModuleNotFoundError"; then
      _failure_category="import_error"
      _recommended_action="请修复模块/导入错误，并检查依赖关系（npm install / pip install）。"
    elif echo "${_last_output}" | grep -qi "type.*error\|TypeError\|is not assignable\|Property.*does not exist"; then
      _failure_category="type_error"
      _recommended_action="请修复类型错误，并检查类型定义与实现是否不一致。"
    elif echo "${_last_output}" | grep -qi "assertion\|AssertionError\|expect.*received\|toBe\|toEqual\|FAIL\|FAILED"; then
      _failure_category="assertion_error"
      _recommended_action="测试断言失败，请检查期望值与实际值之间的差异。"
    elif echo "${_last_output}" | grep -qi "timeout\|Timeout\|ETIMEDOUT\|timed out"; then
      _failure_category="timeout"
      _recommended_action="发生超时，请检查异步处理或网络依赖。"
    elif echo "${_last_output}" | grep -qi "permission\|EACCES\|EPERM\|access denied"; then
      _failure_category="permission_error"
      _recommended_action="发生权限错误，请检查文件权限。"
    else
      _failure_category="runtime_error"
      _recommended_action="发生运行时错误，请详细检查测试输出。"
    fi

    # 从 quality-gate 文件读取尝试历史
    _history_summary=""
    if [ -f "${QUALITY_GATE_FILE}" ]; then
      if command -v jq >/dev/null 2>&1; then
        _history_summary="$(jq -r --arg tid "${TASK_ID}" '
          .[$tid] |
          "  失败次数: \(.failure_count // 0)\n  最后更新: \(.updated_at // "未知")"
        ' "${QUALITY_GATE_FILE}" 2>/dev/null)" || _history_summary=""
      fi
    fi

    # 将升级报告输出到 stderr
    {
      echo ""
      echo "=========================================="
      echo "[ESCALATION] 检测到连续 3 次失败，停止自动修复循环"
      echo "=========================================="
      echo "  任务 ID    : ${TASK_ID}"
      echo "  任务名     : ${TASK_SUBJECT}"
      echo "  负责人     : ${TEAMMATE_NAME}"
      echo "  连续失败数 : ${FAIL_COUNT}"
      echo "  检测时间   : ${TS}"
      echo "------------------------------------------"
      echo "  [原因分类]"
      echo "  类别       : ${_failure_category}"
      echo ""
      echo "  [建议动作]"
      echo "  ${_recommended_action}"
      echo ""
      if [ -n "${_last_cmd}" ]; then
        echo "  [最后执行的命令]"
        echo "  ${_last_cmd}"
        echo ""
      fi
      if [ -n "${_last_output}" ]; then
        echo "  [测试输出（最多 20 行）]"
        echo "${_last_output}" | while IFS= read -r _line; do
          echo "    ${_line}"
        done
        echo ""
      fi
      if [ -n "${_history_summary}" ]; then
        echo "  [尝试历史]"
        echo "${_history_summary}"
        echo ""
      fi
      echo "  详情文件: ${QUALITY_GATE_FILE}"
      echo "  需要人工处理。记录升级信息后将结束循环。"
      echo "=========================================="
      echo ""
    } >&2 2>/dev/null || true

    # 将升级记录追加到时间线
    ESC_ENTRY=""
    if command -v jq >/dev/null 2>&1; then
      ESC_ENTRY="$(jq -nc \
        --arg event "escalation_triggered" \
        --arg teammate "${TEAMMATE_NAME}" \
        --arg task_id "${TASK_ID}" \
        --arg subject "${TASK_SUBJECT}" \
        --arg timestamp "${TS}" \
        --arg failure_count "${FAIL_COUNT}" \
        '{event:$event, teammate:$teammate, task_id:$task_id, subject:$subject, timestamp:$timestamp, failure_count:$failure_count}')"
    fi
    if [ -n "${ESC_ENTRY}" ]; then
      echo "${ESC_ENTRY}" >> "${TIMELINE_FILE}" 2>/dev/null || true
    fi

    _fix_task_id="$(build_fix_task_id "${TASK_ID}")"
    _fix_subject="$(sanitize_inline_text "fix: ${TASK_SUBJECT} - ${_failure_category}")"
    _fix_dod="$(sanitize_inline_text "解决失败类别（${_failure_category}），并确保最近一次测试/CI 通过")"
    _proposal_json=""
    if command -v jq >/dev/null 2>&1; then
      _proposal_json="$(jq -nc \
        --arg source_task_id "${TASK_ID}" \
        --arg fix_task_id "${_fix_task_id}" \
        --arg task_subject "${TASK_SUBJECT}" \
        --arg proposal_subject "${_fix_subject}" \
        --arg failure_category "${_failure_category}" \
        --arg recommended_action "${_recommended_action}" \
        --arg dod "${_fix_dod}" \
        --arg depends "${TASK_ID}" \
        --arg created_at "${TS}" \
        '{source_task_id:$source_task_id, fix_task_id:$fix_task_id, task_subject:$task_subject, proposal_subject:$proposal_subject, failure_category:$failure_category, recommended_action:$recommended_action, dod:$dod, depends:$depends, created_at:$created_at, status:"pending"}')"
    elif command -v python3 >/dev/null 2>&1; then
      _proposal_json="$(python3 - "${TASK_ID}" "${_fix_task_id}" "${TASK_SUBJECT}" "${_fix_subject}" "${_failure_category}" "${_recommended_action}" "${_fix_dod}" "${TS}" <<'PY'
import json
import sys

print(json.dumps({
    "source_task_id": sys.argv[1],
    "fix_task_id": sys.argv[2],
    "task_subject": sys.argv[3],
    "proposal_subject": sys.argv[4],
    "failure_category": sys.argv[5],
    "recommended_action": sys.argv[6],
    "dod": sys.argv[7],
    "depends": sys.argv[1],
    "created_at": sys.argv[8],
    "status": "pending",
}, ensure_ascii=False))
PY
)"
    fi

    _proposal_saved="false"
    if [ -n "${_proposal_json}" ] && upsert_fix_proposal "${_proposal_json}"; then
      _proposal_saved="true"
    fi

    _fix_message="[FIX PROPOSAL] 任务 ${TASK_ID} 已连续失败 3 次。
提案：${_fix_task_id} — ${_fix_subject}
DoD：${_fix_dod}
批准：approve fix ${TASK_ID}
拒绝：reject fix ${TASK_ID}"
    if [ "${_proposal_saved}" != "true" ]; then
      _fix_message="${_fix_message}
警告：proposal 保存失败，请手动添加到 Plans.md。"
    fi

    # 用 exit 0 批准 hook，同时提示下一轮可批准的 proposal
    if command -v jq >/dev/null 2>&1; then
      jq -nc \
        --arg reason "TaskCompleted: 3-strike escalation triggered - fix proposal queued" \
        --arg msg "${_fix_message}" \
        '{"decision":"approve","reason":$reason,"systemMessage":$msg}'
    else
      _escaped_fix_message="${_fix_message//\\/\\\\}"
      _escaped_fix_message="${_escaped_fix_message//\"/\\\"}"
      printf '{"decision":"approve","reason":"TaskCompleted: 3-strike escalation triggered - fix proposal queued","systemMessage":"%s"}\n' "${_escaped_fix_message}"
    fi
    exit 0
  fi

  echo '{"decision":"block","reason":"TaskCompleted: test result shows failure - escalation required"}'
  exit 2
else
  # 测试成功或未执行测试：重置失败计数
  if [ -n "${TASK_ID}" ]; then
    update_failure_count "${TASK_ID}" "reset" >/dev/null 2>&1 || true
  fi
fi

# === Webhook 通知辅助函数（封装后可在所有 exit 路径调用） ===
_fire_webhook() {
  if [ -n "${HARNESS_WEBHOOK_URL:-}" ]; then
    local _wh_script="${SCRIPT_DIR}/webhook-notify.sh"
    if [ -x "${_wh_script}" ]; then
      echo "${INPUT:-"{}"}" | bash "${_wh_script}" task-completed >/dev/null 2>&1 &
    fi
  fi
}

# === 响应 ===
if [ "${REQUEST_CONTINUE}" = "false" ] || [ -n "${STOP_REASON}" ]; then
  FINAL_STOP_REASON="${STOP_REASON:-TaskCompleted requested stop}"
  _fire_webhook
  if command -v jq >/dev/null 2>&1; then
    jq -nc --arg reason "${FINAL_STOP_REASON}" '{"continue": false, "stopReason": $reason}'
  else
    printf '{"continue": false, "stopReason": "%s"}\n' "${FINAL_STOP_REASON//\"/\\\"}"
  fi
  exit 0
fi

if [ "${TOTAL_TASKS}" -gt 0 ] 2>/dev/null && [ "${COMPLETED_COUNT}" -ge "${TOTAL_TASKS}" ] 2>/dev/null; then
  maybe_finalize_harness_mem_on_completion
  _fire_webhook
  if command -v jq >/dev/null 2>&1; then
    jq -nc --arg reason "all_tasks_completed" '{"continue": false, "stopReason": $reason}'
  else
    echo '{"continue": false, "stopReason": "all_tasks_completed"}'
  fi
  exit 0
fi

# 带进度摘要的响应
_fire_webhook
if [ "${TOTAL_TASKS}" -gt 0 ] 2>/dev/null && [ -n "${TASK_SUBJECT:-}" ]; then
  PROGRESS_MSG="📊 进度：任务 ${COMPLETED_COUNT}/${TOTAL_TASKS} 已完成 — \"${TASK_SUBJECT}\""
  if command -v jq >/dev/null 2>&1; then
    jq -nc \
      --arg reason "TaskCompleted tracked" \
      --arg msg "${PROGRESS_MSG}" \
      '{"decision":"approve","reason":$reason,"systemMessage":$msg}'
  else
    # jq 不可用时的回退方案（转义特殊字符）
    _escaped_msg="${PROGRESS_MSG//\"/\\\"}"
    printf '{"decision":"approve","reason":"TaskCompleted tracked","systemMessage":"%s"}\n' "${_escaped_msg}"
  fi
else
  echo '{"decision":"approve","reason":"TaskCompleted tracked"}'
fi
exit 0
