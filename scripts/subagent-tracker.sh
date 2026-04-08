#!/usr/bin/env bash
# subagent-tracker.sh
# 用于 Claude Code 2.1.0 SubagentStart/SubagentStop hook 的跟踪器
#
# 用法:
#   ./subagent-tracker.sh start   # 子代理启动时
#   ./subagent-tracker.sh stop    # 子代理结束时
#
# 环境变量（在 SubagentStop 时可用）:
#   AGENT_ID              - 子代理标识符
#   AGENT_TRANSCRIPT_PATH - transcript 文件路径

set -euo pipefail

# === 设置 ===
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/path-utils.sh" 2>/dev/null || true

# 检测项目根目录
PROJECT_ROOT="${PROJECT_ROOT:-$(detect_project_root 2>/dev/null || pwd)}"

# 日志目录
LOG_DIR="${PROJECT_ROOT}/.claude/logs"
SUBAGENT_LOG="${LOG_DIR}/subagent-history.jsonl"

# === 工具函数 ===

ensure_log_dir() {
  mkdir -p "${LOG_DIR}" 2>/dev/null || true
}

get_timestamp() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

# === 主处理流程 ===

action="${1:-}"

case "${action}" in
  start)
    ensure_log_dir

    # 从环境变量获取信息（如果可用）
    agent_id="${AGENT_ID:-unknown}"

    # 构造日志条目
    log_entry=$(cat <<EOF
{"event":"subagent_start","timestamp":"$(get_timestamp)","agent_id":"${agent_id}"}
EOF
)

    # 以 JSONL 形式追加
    echo "${log_entry}" >> "${SUBAGENT_LOG}" 2>/dev/null || true

    # 成功响应（hook 期望的 JSON 格式）
    echo '{"decision":"approve","reason":"Subagent start tracked"}'
    ;;

  stop)
    ensure_log_dir

    # 从环境变量获取信息
    agent_id="${AGENT_ID:-unknown}"
    transcript_path="${AGENT_TRANSCRIPT_PATH:-}"

    # 获取 transcript 摘要（如果存在）
    transcript_summary=""
    if [[ -n "${transcript_path}" && -f "${transcript_path}" ]]; then
      # 取最后 50 行并生成摘要
      transcript_summary=$(tail -50 "${transcript_path}" 2>/dev/null | head -c 500 || echo "")
      transcript_summary="${transcript_summary//\"/\\\"}"  # 转义双引号
      transcript_summary="${transcript_summary//$'\n'/\\n}"  # 转义换行
    fi

    # 构造日志条目
    log_entry=$(cat <<EOF
{"event":"subagent_stop","timestamp":"$(get_timestamp)","agent_id":"${agent_id}","transcript_path":"${transcript_path}","transcript_preview":"${transcript_summary:0:200}"}
EOF
)

    # 以 JSONL 形式追加
    echo "${log_entry}" >> "${SUBAGENT_LOG}" 2>/dev/null || true

    # 成功响应
    echo '{"decision":"approve","reason":"Subagent stop tracked"}'
    ;;

  *)
    echo '{"decision":"approve","reason":"Unknown action, skipping"}'
    ;;
esac

exit 0
