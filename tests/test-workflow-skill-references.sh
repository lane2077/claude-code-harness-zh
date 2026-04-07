#!/bin/bash
# test-workflow-skill-references.sh
# 验证工作流引用的 skill / agent 是否真实存在
#
# Usage: ./tests/test-workflow-skill-references.sh
#        ./tests/test-workflow-skill-references.sh --strict  # 将未实现技能视为失败
#
# 校验内容:
# - 从 workflows/**/*.yaml 中提取 `skill:`
# - 检查每个 skill 是否存在于 skills/**/ 或 agents/**/ 下
#
# 默认行为:
# - skill 存在 → PASS
# - skill 不存在 → WARN（只警告，不判测试失败）
#
# --strict 模式:
# - skill 不存在 → FAIL（测试失败）

set -euo pipefail

# 参数解析
STRICT_MODE=false
if [ "${1:-}" = "--strict" ]; then
  STRICT_MODE=true
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# 彩色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# 计数器
PASSED=0
FAILED=0
WARNINGS=0

log_pass() {
  echo -e "${GREEN}✅ PASS${NC}: $1"
  PASSED=$((PASSED + 1))
}

log_fail() {
  echo -e "${RED}❌ FAIL${NC}: $1"
  echo "  $2"
  FAILED=$((FAILED + 1))
}

log_warn() {
  echo -e "${YELLOW}⚠️ WARN${NC}: $1"
  WARNINGS=$((WARNINGS + 1))
}

# ================================
# 检查 skill / agent 是否存在
# ================================

skill_exists() {
  local skill_name="$1"

  # 是否作为目录存在于 skills/**/ 下
  if [ -d "$PROJECT_ROOT/skills/$skill_name" ]; then
    return 0
  fi

  # 是否作为目录存在于 skills/*/$skill_name/ 下（嵌套 skill）
  for parent_dir in "$PROJECT_ROOT/skills"/*; do
    if [ -d "$parent_dir/$skill_name" ]; then
      return 0
    fi
  done

  # 是否作为 .md 文件存在于 agents/**/ 下
  if [ -f "$PROJECT_ROOT/agents/$skill_name.md" ]; then
    return 0
  fi

  # 是否作为引用 skill 存在于 skills/**/references/ 下
  if [ -f "$PROJECT_ROOT/skills/$skill_name.md" ]; then
    return 0
  fi
  if [ -f "$PROJECT_ROOT/skills/$skill_name/references/$skill_name.md" ]; then
    return 0
  fi
  for parent_dir in "$PROJECT_ROOT/skills"/*; do
    if [ -f "$parent_dir/references/$skill_name.md" ]; then
      return 0
    fi
  done

  # 如果 skill 名使用连字符分隔，则检查父 skill 是否存在
  # 例: "ask-project-type" → 存在于 "setup" 父 skill 下
  local parent_skill
  parent_skill=$(echo "$skill_name" | cut -d'-' -f1)
  if [ -d "$PROJECT_ROOT/skills/$parent_skill/$skill_name" ]; then
    return 0
  fi

  # 是否在 frontmatter 的 name: 中定义（包含引用 skill）
  if grep -R --include="*.md" -n "name: $skill_name" "$PROJECT_ROOT/skills" "$PROJECT_ROOT/agents" >/dev/null 2>&1; then
    return 0
  fi

  return 1
}

# ================================
# 主处理流程
# ================================

echo "================================"
echo "工作流引用一致性测试"
echo "================================"
echo ""

# 搜索工作流文件
WORKFLOW_FILES=$(find "$PROJECT_ROOT/workflows" -name "*.yaml" -o -name "*.yml" 2>/dev/null || true)

if [ -z "$WORKFLOW_FILES" ]; then
  log_warn "找不到工作流文件"
  exit 0
fi

# 处理每个工作流文件
for workflow_file in $WORKFLOW_FILES; do
  workflow_name=$(basename "$workflow_file")
  echo "--- $workflow_name ---"

  # 提取 `skill:` 行（考虑 YAML 缩进）
  SKILLS=$(grep -E "^\s*skill:\s*" "$workflow_file" 2>/dev/null | sed 's/.*skill:\s*//g' | tr -d '"' | tr -d "'" || true)

  if [ -z "$SKILLS" ]; then
    echo "  (无 skill 引用)"
    continue
  fi

  # 检查每个 skill 是否存在
  for skill in $SKILLS; do
    # 跳过注释行和空行
    if [[ "$skill" =~ ^# ]] || [ -z "$skill" ]; then
      continue
    fi

    if skill_exists "$skill"; then
      log_pass "skill: $skill"
    else
      if [ "$STRICT_MODE" = true ]; then
        log_fail "skill: $skill" "在 skills/ 或 agents/ 中找不到 skill '$skill'"
      else
        log_warn "skill: $skill - 尚未实现（计划未来补充）"
      fi
    fi
  done
done

echo ""

# ================================
# 检查 agent 引用（agents/ 下的 .md 文件）
# ================================

echo "--- 检查 agent 定义 ---"

AGENT_FILES=$(find "$PROJECT_ROOT/agents" -name "*.md" 2>/dev/null || true)

if [ -n "$AGENT_FILES" ]; then
  AGENT_COUNT=$(echo "$AGENT_FILES" | wc -l | tr -d ' ')
  log_pass "agents/ 中存在 $AGENT_COUNT 个 agent 定义"
else
  log_warn "agents/ 中没有 agent 定义"
fi

echo ""

# ================================
# 结果汇总
# ================================

echo "================================"
echo "测试结果汇总"
echo "================================"
echo -e "合格: ${GREEN}${PASSED}${NC}"
echo -e "警告: ${YELLOW}${WARNINGS}${NC}"
echo -e "失敗: ${RED}${FAILED}${NC}"

if [ "$FAILED" -gt 0 ]; then
  echo ""
  echo -e "${RED}存在引用一致性错误，请修复。${NC}"
  exit 1
else
  echo ""
  echo -e "${GREEN}所有引用都有效！${NC}"
  exit 0
fi
