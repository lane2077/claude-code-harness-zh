#!/bin/bash
# test-update-notification.sh
# 面向现有用户的更新通知功能验证测试
#
# 测试对象:
# - session-init.sh 的新规则检测
# - session-init.sh 的旧 hooks 配置检测
# - template-tracker.sh 的 needsInstall 报告
# - harness-update.md 的 hooks 检测逻辑

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# 计数器
PASSED=0
FAILED=0
TOTAL=0

# 彩色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# 测试函数
assert_file_contains() {
  local file="$1"
  local pattern="$2"
  local description="$3"
  TOTAL=$((TOTAL + 1))

  if [ ! -f "$PLUGIN_ROOT/$file" ]; then
    echo -e "${RED}✗${NC} $description (file not found)"
    FAILED=$((FAILED + 1))
    return 1
  fi

  if grep -qE "$pattern" "$PLUGIN_ROOT/$file"; then
    echo -e "${GREEN}✓${NC} $description"
    PASSED=$((PASSED + 1))
    return 0
  else
    echo -e "${RED}✗${NC} $description"
    echo "  Expected pattern: $pattern"
    echo "  File: $file"
    FAILED=$((FAILED + 1))
    return 1
  fi
}

assert_script_runs() {
  local script="$1"
  local description="$2"
  TOTAL=$((TOTAL + 1))

  if [ ! -f "$PLUGIN_ROOT/$script" ]; then
    echo -e "${RED}✗${NC} $description (script not found)"
    FAILED=$((FAILED + 1))
    return 1
  fi

  if bash -n "$PLUGIN_ROOT/$script" 2>/dev/null; then
    echo -e "${GREEN}✓${NC} $description"
    PASSED=$((PASSED + 1))
    return 0
  else
    echo -e "${RED}✗${NC} $description (syntax error)"
    FAILED=$((FAILED + 1))
    return 1
  fi
}

echo "=================================================="
echo "面向现有用户的更新通知功能验证"
echo "=================================================="
echo ""

# ============================================
# session-init.sh 验证
# ============================================
echo "## session-init.sh"
echo ""

assert_script_runs \
  "scripts/session-init.sh" \
  "session-init.sh 语法正确"

assert_file_contains \
  "scripts/session-init.sh" \
  "QUALITY_RULES.*test-quality.md.*implementation-quality.md" \
  "包含质量保护规则检查逻辑"

assert_file_contains \
  "scripts/session-init.sh" \
  "MISSING_RULES_INFO" \
  "包含未安装规则的通知变量"

assert_file_contains \
  "scripts/session-init.sh" \
  "OLD_HOOKS_INFO" \
  "包含旧 hooks 配置的检测变量"

assert_file_contains \
  "scripts/session-init.sh" \
  "jq.*\.hooks" \
  "包含 hooks 区块检测逻辑"

assert_file_contains \
  "scripts/session-init.sh" \
  "INSTALLS_COUNT" \
  "包含新安装数量处理逻辑"

echo ""

# ============================================
# template-tracker.sh 验证
# ============================================
echo "## template-tracker.sh"
echo ""

assert_script_runs \
  "scripts/template-tracker.sh" \
  "template-tracker.sh 语法正确"

assert_file_contains \
  "scripts/template-tracker.sh" \
  "installs_details" \
  "包含安装详情追踪变量"

assert_file_contains \
  "scripts/template-tracker.sh" \
  "installsCount" \
  "包含 installsCount 输出"

assert_file_contains \
  "scripts/template-tracker.sh" \
  "installs_count" \
  "包含安装数量计数逻辑"

echo ""

# ============================================
# harness-update.md 验证
# ============================================
echo "## harness-update.md"
echo ""

# harness-update 技能验证（v2.17.0+ 技能迁移后）
assert_file_contains \
  "skills/harness-update/SKILL.md" \
  "hook|Hook|plugin" \
  "harness-update 中包含 hooks 相关说明"

assert_file_contains \
  "skills/harness-update/SKILL.md" \
  "Breaking Changes|breaking-changes|deprecated" \
  "harness-update 中包含破坏性变更检测"

assert_file_contains \
  "skills/harness-update/SKILL.md" \
  "backup|Backup" \
  "harness-update 中包含备份功能"

assert_file_contains \
  "skills/harness-update/SKILL.md" \
  "verification|Verification|検証" \
  "harness-update 中包含验证功能"

echo ""

# ============================================
# 结果汇总
# ============================================
echo "=================================================="
echo "测试结果"
echo "=================================================="
echo ""
echo "合計: $TOTAL"
echo -e "成功: ${GREEN}$PASSED${NC}"
echo -e "失敗: ${RED}$FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
  echo -e "${GREEN}✓ 所有测试均已成功${NC}"
  exit 0
else
  echo -e "${RED}✗ 有 $FAILED 项测试失败${NC}"
  exit 1
fi
