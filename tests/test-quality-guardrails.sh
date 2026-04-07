#!/bin/bash
# test-quality-guardrails.sh
# 测试篡改防护功能（3 层防御策略）验证测试
#
# 测试对象：
# - 第 1 层：Rules 模板的存在性与结构
# - 第 2 层：Skills 的质量 guardrail 集成
# - harness-init 中的展开配置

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
assert_file_exists() {
  local file="$1"
  local description="$2"
  TOTAL=$((TOTAL + 1))

  if [ -f "$PLUGIN_ROOT/$file" ]; then
    echo -e "${GREEN}✓${NC} $description"
    PASSED=$((PASSED + 1))
    return 0
  else
    echo -e "${RED}✗${NC} $description"
    echo "  Expected file: $file"
    FAILED=$((FAILED + 1))
    return 1
  fi
}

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

assert_json_key_exists() {
  local file="$1"
  local key="$2"
  local description="$3"
  TOTAL=$((TOTAL + 1))

  if ! command -v jq >/dev/null 2>&1; then
    echo -e "${YELLOW}⚠${NC} $description (jq not available, skipped)"
    return 0
  fi

  if [ ! -f "$PLUGIN_ROOT/$file" ]; then
    echo -e "${RED}✗${NC} $description (file not found)"
    FAILED=$((FAILED + 1))
    return 1
  fi

  if jq -e "$key" "$PLUGIN_ROOT/$file" >/dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} $description"
    PASSED=$((PASSED + 1))
    return 0
  else
    echo -e "${RED}✗${NC} $description"
    echo "  Expected key: $key"
    echo "  File: $file"
    FAILED=$((FAILED + 1))
    return 1
  fi
}

echo "=================================================="
echo "测试篡改防护功能（3 层防御策略）验证"
echo "=================================================="
echo ""

# ============================================
# 第 1 层：Rules 模板验证
# ============================================
echo "## 第 1 层：Rules 模板"
echo ""

# 测试质量规则模板是否存在
assert_file_exists \
  "templates/rules/test-quality.md.template" \
  "test-quality.md.template 存在"

# 实现质量规则模板是否存在
assert_file_exists \
  "templates/rules/implementation-quality.md.template" \
  "implementation-quality.md.template 存在"

# test-quality.md 的必需内容
assert_file_contains \
  "templates/rules/test-quality.md.template" \
  "it.skip|test.skip" \
  "test-quality.md 包含 skip 禁止模式"

assert_file_contains \
  "templates/rules/test-quality.md.template" \
  "eslint|lint|disable" \
  "test-quality.md 包含禁止篡改 lint 设置的规则"

assert_file_contains \
  "templates/rules/test-quality.md.template" \
  "_harness_template" \
  "test-quality.md 包含 frontmatter 元数据"

# implementation-quality.md 的必需内容
assert_file_contains \
  "templates/rules/implementation-quality.md.template" \
  "硬编码|hardcode" \
  "implementation-quality.md 包含禁止硬编码的规则"

assert_file_contains \
  "templates/rules/implementation-quality.md.template" \
  "桩|stub" \
  "implementation-quality.md 包含禁止桩代码的规则"

assert_file_contains \
  "templates/rules/implementation-quality.md.template" \
  "_harness_template" \
  "implementation-quality.md 包含 frontmatter 元数据"

# template-registry.json 注册项
assert_json_key_exists \
  "templates/template-registry.json" \
  '.templates["rules/test-quality.md.template"]' \
  "template-registry.json 已注册 test-quality.md"

assert_json_key_exists \
  "templates/template-registry.json" \
  '.templates["rules/implementation-quality.md.template"]' \
  "template-registry.json 已注册 implementation-quality.md"

echo ""

# ============================================
# 第 2 层：Skills 质量 guardrail 验证
# ============================================
echo "## 第 2 层：Skills 质量 guardrail"
echo ""

# impl 技能的质量 guardrail
assert_file_contains \
  "skills/impl/SKILL.md" \
  "质量护栏|Quality Guardrails" \
  "impl/SKILL.md 含有质量 guardrail 章节"

assert_file_contains \
  "skills/impl/SKILL.md" \
  "禁止模式|Prohibited|禁止" \
  "impl/SKILL.md 定义了禁止模式"

assert_file_contains \
  "skills/impl/SKILL.md" \
  "purpose-driven|Purpose-Driven|目的駆動" \
  "impl/SKILL.md 含有 Purpose-Driven Implementation 原则"

# verify 技能的质量 guardrail
assert_file_contains \
  "skills/verify/SKILL.md" \
  "质量护栏|Quality Guardrails" \
  "verify/SKILL.md 含有质量 guardrail 章节"

assert_file_contains \
  "skills/verify/SKILL.md" \
  "禁止篡改|Tampering Prohibited|禁止" \
  "verify/SKILL.md 定义了禁止篡改模式"

assert_file_contains \
  "skills/verify/SKILL.md" \
  "审批请求|Approval Request" \
  "verify/SKILL.md 含有审批请求格式"

echo ""

# ============================================
# harness-init 集成验证
# ============================================
echo "## harness-init 集成"
echo ""

# harness-init 中的质量规则展开设置（技能迁移后）
assert_file_contains \
  "skills/harness-init/SKILL.md" \
  "setup|Setup|Environment" \
  "harness-init 包含 setup 功能"

# 检查质量规则文件是否存在
assert_file_contains \
  ".claude/rules/test-quality.md" \
  "测试篡改|Test Tampering|禁止" \
  "test-quality.md 包含测试篡改防护规则"

assert_file_contains \
  ".claude/rules/implementation-quality.md" \
  "形骸化|stub|placeholder" \
  "implementation-quality.md 包含禁止空壳实现的规则"

echo ""

# ============================================
# 文档验证
# ============================================
echo "## 文档"
echo ""

# CLAUDE.md 中的测试篡改防护章节
assert_file_contains \
  "CLAUDE.md" \
  "测试篡改防护|Test Tampering Prevention" \
  "CLAUDE.md 含有测试篡改防护章节"

assert_file_contains \
  "CLAUDE.md" \
  "3层防御|3-layer|第1层|第2层|第3层" \
  "CLAUDE.md 含有 3 层防御策略说明"

# README.md 中有关质量保证的提及
assert_file_contains \
  "README.md" \
  "Test tampering|Quality|品質" \
  "README.md 含有质量保证相关说明"

# 设计文档
assert_file_exists \
  "docs/QUALITY_GUARD_DESIGN.md" \
  "第 3 层 Hooks 设计文档存在"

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
  echo -e "${GREEN}✓ 所有测试均已通过${NC}"
  exit 0
else
  echo -e "${RED}✗ 有 $FAILED 项测试失败${NC}"
  exit 1
fi
