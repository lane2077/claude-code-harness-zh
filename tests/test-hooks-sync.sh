#!/bin/bash
# test-hooks-sync.sh
# 验证 hooks/hooks.json 与 .claude-plugin/hooks.json 是否保持同步
#
# TDD: Phase 7 测试用例

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# 测试结果计数器
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

# 测试辅助函数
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
# Test 1: 两个文件是否都存在
# ==================================================
test_both_files_exist() {
  local hooks_file="$PROJECT_ROOT/hooks/hooks.json"
  local plugin_hooks_file="$PROJECT_ROOT/.claude-plugin/hooks.json"

  if [ ! -f "$hooks_file" ]; then
    echo "    Error: hooks/hooks.json not found"
    return 1
  fi

  if [ ! -f "$plugin_hooks_file" ]; then
    echo "    Error: .claude-plugin/hooks.json not found"
    return 1
  fi

  return 0
}

# ==================================================
# Test 2: 两个文件的内容是否一致
# ==================================================
test_files_identical() {
  local hooks_file="$PROJECT_ROOT/hooks/hooks.json"
  local plugin_hooks_file="$PROJECT_ROOT/.claude-plugin/hooks.json"

  if diff -q "$hooks_file" "$plugin_hooks_file" > /dev/null 2>&1; then
    return 0
  else
    echo "    Error: Files are not identical"
    echo "    Run: ./scripts/sync-plugin-cache.sh to sync"
    return 1
  fi
}

# ==================================================
# Test 3: JSON 是否有效
# ==================================================
test_valid_json() {
  local hooks_file="$PROJECT_ROOT/hooks/hooks.json"
  local plugin_hooks_file="$PROJECT_ROOT/.claude-plugin/hooks.json"

  if ! jq empty "$hooks_file" 2>/dev/null; then
    echo "    Error: hooks/hooks.json is not valid JSON"
    return 1
  fi

  if ! jq empty "$plugin_hooks_file" 2>/dev/null; then
    echo "    Error: .claude-plugin/hooks.json is not valid JSON"
    return 1
  fi

  return 0
}

# ==================================================
# Test 4: 是否包含必需的 hook 事件
# ==================================================
test_required_hook_events() {
  local hooks_file="$PROJECT_ROOT/hooks/hooks.json"

  local required_events=("PreToolUse" "SessionStart" "Stop" "PostToolUse")
  local missing=""

  for event in "${required_events[@]}"; do
    if ! jq -e ".hooks.$event" "$hooks_file" > /dev/null 2>&1; then
      missing="${missing}$event, "
    fi
  done

  if [ -n "$missing" ]; then
    echo "    Error: Missing required events: ${missing%, }"
    return 1
  fi

  return 0
}

# ==================================================
# Test 5: 是否不存在被禁止的模式（非法使用 type: "prompt"）
# ==================================================
test_no_forbidden_prompt_usage() {
  local hooks_file="$PROJECT_ROOT/hooks/hooks.json"

  # 禁止在 PreToolUse、PostToolUse、UserPromptSubmit 中使用 prompt 类型
  # （出于安全原因 - D13）
  local forbidden_events=("PreToolUse" "PostToolUse" "UserPromptSubmit")
  local violations=""

  for event in "${forbidden_events[@]}"; do
    if jq -e ".hooks.$event[]?.hooks[]? | select(.type == \"prompt\")" "$hooks_file" > /dev/null 2>&1; then
      violations="${violations}$event, "
    fi
  done

  if [ -n "$violations" ]; then
    echo "    Error: type: prompt should not be used in: ${violations%, }"
    echo "    (Stop and SubagentStop are the only valid events for prompt type)"
    return 1
  fi

  return 0
}

# ==================================================
# 主执行流程
# ==================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " Hooks 同步测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 检查 jq 是否可用
if ! command -v jq &> /dev/null; then
  echo -e "${RED}Error: jq is required but not installed${NC}"
  exit 1
fi

run_test "两个 hooks.json 都存在" test_both_files_exist
run_test "hooks.json 内容一致" test_files_identical
run_test "JSON 有效" test_valid_json
run_test "存在必需 hook 事件" test_required_hook_events
run_test "不存在被禁止的 prompt 用法" test_no_forbidden_prompt_usage

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " 测试结果: $TESTS_PASSED/$TESTS_RUN passed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if [ "$TESTS_FAILED" -gt 0 ]; then
  exit 1
fi

exit 0
