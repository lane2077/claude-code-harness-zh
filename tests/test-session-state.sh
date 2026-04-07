#!/bin/bash
# test-session-state.sh
# session-state.sh 单元测试
#
# Usage: ./tests/test-session-state.sh

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"
SESSION_STATE_SCRIPT="$PLUGIN_ROOT/scripts/session-state.sh"

# 测试用临时目录
TEST_DIR=$(mktemp -d)
trap "rm -rf $TEST_DIR" EXIT

cd "$TEST_DIR"

# 彩色输出
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

PASS_COUNT=0
FAIL_COUNT=0

pass_test() {
  echo -e "${GREEN}✓${NC} $1"
  PASS_COUNT=$((PASS_COUNT + 1))
}

fail_test() {
  echo -e "${RED}✗${NC} $1"
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

echo "=========================================="
echo "session-state.sh 单元测试"
echo "=========================================="
echo ""

# 确认脚本是否存在
if [ ! -f "$SESSION_STATE_SCRIPT" ]; then
  fail_test "找不到 session-state.sh: $SESSION_STATE_SCRIPT"
  exit 1
fi

if [ ! -x "$SESSION_STATE_SCRIPT" ]; then
  fail_test "session-state.sh 没有执行权限"
  exit 1
fi

pass_test "session-state.sh 存在且具有执行权限"

echo ""
echo "1. 从初始状态开始的迁移测试"
echo "----------------------------------------"

# idle → initialized (session.start)
if "$SESSION_STATE_SCRIPT" --state initialized --event session.start >/dev/null 2>&1; then
  pass_test "idle → initialized (session.start)"
else
  fail_test "idle → initialized (session.start)"
fi

# 检查 session.json
if [ -f ".claude/state/session.json" ]; then
  pass_test "session.json 已创建"

  # 检查 state 字段
  if command -v jq >/dev/null 2>&1; then
    state=$(jq -r '.state' .claude/state/session.json 2>/dev/null)
    if [ "$state" = "initialized" ]; then
      pass_test "state = initialized"
    else
      fail_test "state 不是 'initialized': $state"
    fi
  fi
else
  fail_test "session.json 未被创建"
fi

echo ""
echo "2. 正常状态迁移测试"
echo "----------------------------------------"

# initialized → planning (plan.ready)
if "$SESSION_STATE_SCRIPT" --state planning --event plan.ready >/dev/null 2>&1; then
  pass_test "initialized → planning (plan.ready)"
else
  fail_test "initialized → planning (plan.ready)"
fi

# planning → executing (work.start)
if "$SESSION_STATE_SCRIPT" --state executing --event work.start >/dev/null 2>&1; then
  pass_test "planning → executing (work.start)"
else
  fail_test "planning → executing (work.start)"
fi

# executing → reviewing (work.task_complete)
if "$SESSION_STATE_SCRIPT" --state reviewing --event work.task_complete >/dev/null 2>&1; then
  pass_test "executing → reviewing (work.task_complete)"
else
  fail_test "executing → reviewing (work.task_complete)"
fi

# reviewing → verifying (verify.start)
if "$SESSION_STATE_SCRIPT" --state verifying --event verify.start >/dev/null 2>&1; then
  pass_test "reviewing → verifying (verify.start)"
else
  fail_test "reviewing → verifying (verify.start)"
fi

# verifying → completed (verify.passed)
if "$SESSION_STATE_SCRIPT" --state completed --event verify.passed >/dev/null 2>&1; then
  pass_test "verifying → completed (verify.passed)"
else
  fail_test "verifying → completed (verify.passed)"
fi

echo ""
echo "3. 通配迁移测试（任意状态 → stopped）"
echo "----------------------------------------"

# completed → stopped (session.stop)
if "$SESSION_STATE_SCRIPT" --state stopped --event session.stop >/dev/null 2>&1; then
  pass_test "completed → stopped (session.stop)"
else
  fail_test "completed → stopped (session.stop)"
fi

echo ""
echo "4. 非法迁移测试"
echo "----------------------------------------"

# stopped → completed 不应被允许
if "$SESSION_STATE_SCRIPT" --state completed --event verify.passed 2>/dev/null; then
  fail_test "stopped → completed (verify.passed) 被错误允许了（预期应拒绝）"
else
  pass_test "stopped → completed (verify.passed) 已被正确拒绝"
fi

echo ""
echo "5. 事件日志测试"
echo "----------------------------------------"

if [ -f ".claude/state/session.events.jsonl" ]; then
  pass_test "session.events.jsonl 已创建"

  EVENT_COUNT=$(wc -l < .claude/state/session.events.jsonl | tr -d ' ')
  if [ "$EVENT_COUNT" -gt 0 ]; then
    pass_test "事件日志中有 $EVENT_COUNT 条记录"
  else
    fail_test "事件日志为空"
  fi

  # 检查最后一个事件
  if command -v jq >/dev/null 2>&1; then
    LAST_EVENT=$(tail -n 1 .claude/state/session.events.jsonl)
    LAST_STATE=$(echo "$LAST_EVENT" | jq -r '.state' 2>/dev/null)
    if [ "$LAST_STATE" = "stopped" ]; then
      pass_test "最后一个事件的 state = stopped"
    else
      fail_test "最后一个事件的 state 不是 'stopped': $LAST_STATE"
    fi
  fi
else
  fail_test "session.events.jsonl 未被创建"
fi

echo ""
echo "=========================================="
echo "测试结果汇总"
echo "=========================================="
echo -e "${GREEN}合格:${NC} $PASS_COUNT"
echo -e "${RED}失敗:${NC} $FAIL_COUNT"
echo ""

if [ $FAIL_COUNT -eq 0 ]; then
  echo -e "${GREEN}✓ 所有测试均已通过！${NC}"
  exit 0
else
  echo -e "${RED}✗ 有 $FAIL_COUNT 项测试失败${NC}"
  exit 1
fi
