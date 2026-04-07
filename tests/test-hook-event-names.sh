#!/bin/bash
# test-hook-event-names.sh
# 检查 hookEventName 是否与 hook 事件类型一致
#
# PostToolUse hook → hookEventName: "PostToolUse"
# PreToolUse hook  → hookEventName: "PreToolUse"
# etc.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# 测试结果计数器
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# 彩色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

# POSIX 兼容的提取函数（避免使用 grep -P）
extract_hook_event_names() {
  local file="$1"
  sed -n 's/.*"hookEventName"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$file"
}

# 测试函数
run_test() {
  local test_name="$1"
  local test_func="$2"

  TESTS_RUN=$((TESTS_RUN + 1))
  echo -n "  Testing: $test_name... "

  if $test_func; then
    echo -e "${GREEN}PASSED${NC}"
    TESTS_PASSED=$((TESTS_PASSED + 1))
  else
    echo -e "${RED}FAILED${NC}"
    TESTS_FAILED=$((TESTS_FAILED + 1))
  fi
}

# ==================================================
# Test 1: session-auto-broadcast.sh 返回 PostToolUse
# ==================================================
test_auto_broadcast_event_name() {
  local script="$PROJECT_ROOT/scripts/session-auto-broadcast.sh"

  if [ ! -f "$script" ]; then
    echo "    Error: session-auto-broadcast.sh not found"
    return 1
  fi

  # 检查是否包含除 PostToolUse 之外的 hookEventName
  local bad_names
  bad_names=$(extract_hook_event_names "$script" | grep -v '^PostToolUse$' || true)

  if [ -n "$bad_names" ]; then
    echo "    Error: Invalid hookEventName found: $bad_names (expected PostToolUse)"
    return 1
  fi

  # 检查至少存在一个 hookEventName
  local count
  count=$(grep -c '"hookEventName"' "$script" || echo "0")
  if [ "$count" -eq 0 ]; then
    echo "    Error: No hookEventName found in script"
    return 1
  fi

  return 0
}

# ==================================================
# Test 2: 注册到 PostToolUse 的脚本，其 hookEventName 保持一致
# ==================================================
test_posttooluse_scripts_consistency() {
  local hooks_file="$PROJECT_ROOT/hooks/hooks.json"
  local violations=""

  if [ ! -f "$hooks_file" ]; then
    echo "    Error: hooks/hooks.json not found"
    return 1
  fi

  if ! command -v jq >/dev/null 2>&1; then
    echo "    Skipped: jq not available"
    return 0
  fi

  # 提取注册到 PostToolUse 的脚本名
  local scripts
  scripts=$(jq -r '
    .hooks.PostToolUse[]?.hooks[]?.command // empty
    | try (capture("run-script\\.js\"\\s+(?<name>\\S+)").name) catch empty
  ' "$hooks_file")

  for script_name in $scripts; do
    local script_path="$PROJECT_ROOT/scripts/${script_name}.sh"
    if [ ! -f "$script_path" ]; then
      continue
    fi

    # 只检查包含 hookEventName 的脚本
    if grep -q '"hookEventName"' "$script_path" 2>/dev/null; then
      local bad
      bad=$(extract_hook_event_names "$script_path" | grep -v '^PostToolUse$' || true)
      if [ -n "$bad" ]; then
        violations="${violations}  ${script_name}: uses '$bad' instead of 'PostToolUse'\n"
      fi
    fi
  done

  if [ -n "$violations" ]; then
    echo -e "    Error: hookEventName mismatch:\n$violations"
    return 1
  fi

  return 0
}

# ==================================================
# Test 3: session-auto-broadcast 的 stdout 只输出干净 JSON
# ==================================================
test_auto_broadcast_clean_output() {
  local script="$PROJECT_ROOT/scripts/session-auto-broadcast.sh"

  if [ ! -f "$script" ]; then
    echo "    Error: session-auto-broadcast.sh not found"
    return 1
  fi

  # 检查子进程 stdout 是否重定向到了 /dev/null
  if grep -q 'session-broadcast\.sh' "$script"; then
    if ! grep 'session-broadcast\.sh' "$script" | grep -q '>/dev/null'; then
      echo "    Error: session-broadcast.sh stdout not redirected to /dev/null"
      return 1
    fi
  fi

  return 0
}

# ==================================================
# Test 4: 验证空输入时不会产生校验错误
# ==================================================
test_auto_broadcast_empty_input() {
  local script="$PROJECT_ROOT/scripts/session-auto-broadcast.sh"

  if [ ! -f "$script" ]; then
    echo "    Error: session-auto-broadcast.sh not found"
    return 1
  fi

  # 用空输入执行
  local output
  output=$(echo '' | bash "$script" 2>/dev/null || true)

  # 检查输出是否为正确 JSON，且包含 PostToolUse
  if ! echo "$output" | grep -q '"hookEventName":"PostToolUse"'; then
    echo "    Error: Empty input should return PostToolUse hookEventName"
    echo "    Got: $output"
    return 1
  fi

  return 0
}

# ==================================================
# Test 5: 验证路径不匹配时不会产生校验错误
# ==================================================
test_auto_broadcast_no_match() {
  local script="$PROJECT_ROOT/scripts/session-auto-broadcast.sh"

  if [ ! -f "$script" ]; then
    echo "    Error: session-auto-broadcast.sh not found"
    return 1
  fi

  if ! command -v jq >/dev/null 2>&1; then
    echo "    Skipped: jq not available"
    return 0
  fi

  # 用不匹配模式的文件路径执行
  local output
  output=$(echo '{"tool_input":{"file_path":"src/components/Button.tsx"}}' | bash "$script" 2>/dev/null || true)

  # 检查输出是否为正确 JSON，且包含 PostToolUse
  if ! echo "$output" | grep -q '"hookEventName":"PostToolUse"'; then
    echo "    Error: Non-matching path should return PostToolUse hookEventName"
    echo "    Got: $output"
    return 1
  fi

  return 0
}

# ==================================================
# 主执行流程
# ==================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " hookEventName 一致性测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

run_test "session-auto-broadcast.sh 返回 PostToolUse" test_auto_broadcast_event_name
run_test "PostToolUse 脚本的 hookEventName 保持一致" test_posttooluse_scripts_consistency
run_test "session-auto-broadcast 的 stdout 保持 clean" test_auto_broadcast_clean_output
run_test "空输入时返回 PostToolUse" test_auto_broadcast_empty_input
run_test "路径不匹配时仍返回 PostToolUse" test_auto_broadcast_no_match

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " 测试结果: $TESTS_PASSED/$TESTS_RUN passed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ "$TESTS_FAILED" -gt 0 ]; then
  exit 1
fi

exit 0
