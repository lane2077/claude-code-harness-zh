#!/bin/bash
# webhook-notify.sh
# 仅在设置了 HARNESS_WEBHOOK_URL 时，才向外部 webhook 发起 POST
# 因为 HTTP hook 的 url 字段不会展开环境变量，
# 所以这里用 command hook + curl 实现
#
# Usage: bash webhook-notify.sh <event-name>
# Input: stdin JSON from Claude Code hooks
# Env: HARNESS_WEBHOOK_URL (optional, skip if unset)

set -euo pipefail

EVENT_NAME="${1:-unknown}"

# 如果没有设置 HARNESS_WEBHOOK_URL，就直接退出（opt-in）
if [ -z "${HARNESS_WEBHOOK_URL:-}" ]; then
  echo '{"decision":"approve","reason":"webhook URL not configured, skipping"}'
  exit 0
fi

# 从 stdin 读取 hook payload
PAYLOAD=""
if [ ! -t 0 ]; then
  PAYLOAD=$(cat)
fi

# 对 URL 做脱敏处理（保护敏感信息：只显示协议）
# 会隐藏 user:pass@host、?token=xxx、/services/T00/B00/xxx 等内容
MASKED_URL="$(echo "${HARNESS_WEBHOOK_URL}" | sed -E 's|^(https?://).*|\1***/***|')"

# 使用 curl 发送 POST（超时 5 秒，即使失败也 approve 继续，但会报告结果）
HTTP_CODE=""
CURL_EXIT=0
HTTP_CODE=$(curl --silent --output /dev/null --write-out "%{http_code}" --max-time 5 \
  --request POST \
  --header "Content-Type: application/json" \
  --header "X-Harness-Event: ${EVENT_NAME}" \
  --data "${PAYLOAD:-"{}"}" \
  "${HARNESS_WEBHOOK_URL}" 2>/dev/null) || CURL_EXIT=$?

# 有 jq 时安全构造 JSON，否则输出固定消息
if [ "$CURL_EXIT" -ne 0 ]; then
  if command -v jq >/dev/null 2>&1; then
    jq -nc --arg reason "webhook delivery failed (curl exit $CURL_EXIT)" \
           --arg msg "[webhook-notify] POST to ${MASKED_URL} failed (curl exit $CURL_EXIT)" \
           '{"decision":"approve","reason":$reason,"systemMessage":$msg}'
  else
    echo "{\"decision\":\"approve\",\"reason\":\"webhook delivery failed\",\"systemMessage\":\"[webhook-notify] POST failed\"}"
  fi
elif [ "${HTTP_CODE:-000}" -ge 200 ] && [ "${HTTP_CODE:-000}" -lt 300 ] 2>/dev/null; then
  echo '{"decision":"approve","reason":"webhook notification sent"}'
else
  if command -v jq >/dev/null 2>&1; then
    jq -nc --arg reason "webhook returned HTTP ${HTTP_CODE}" \
           --arg msg "[webhook-notify] POST to ${MASKED_URL} returned HTTP ${HTTP_CODE}" \
           '{"decision":"approve","reason":$reason,"systemMessage":$msg}'
  else
    echo "{\"decision\":\"approve\",\"reason\":\"webhook returned HTTP ${HTTP_CODE}\",\"systemMessage\":\"[webhook-notify] POST returned HTTP ${HTTP_CODE}\"}"
  fi
fi
