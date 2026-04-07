#!/bin/bash
# validate-skills.sh
# 技能一致性与治理规则校验测试
#
# Usage: ./tests/validate-skills.sh [--verbose]
#
# 検証項目:
#   1. 检查 SKILL.md frontmatter 必填字段（description, allowed-tools）
#   2. 检查 references/ 目录内是否存在 *.md 文件
#   3. 检查 allowed-tools 是否为有效的 Claude Code 工具名
#   4. 检查 dependencies 是否引用了存在的技能

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"
SKILLS_DIR="$PLUGIN_ROOT/skills"

VERBOSE=0
if [[ "${1:-}" == "--verbose" ]]; then
  VERBOSE=1
fi

# 彩色输出
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

pass_test() {
  echo -e "${GREEN}✓${NC} $1"
  PASS_COUNT=$((PASS_COUNT + 1))
}

fail_test() {
  echo -e "${RED}✗${NC} $1"
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

warn_test() {
  echo -e "${YELLOW}⚠${NC} $1"
  WARN_COUNT=$((WARN_COUNT + 1))
}

debug_log() {
  if [ "$VERBOSE" -eq 1 ]; then
    echo "  [DEBUG] $1"
  fi
}

# 有效的 Claude Code 工具名列表
VALID_TOOLS=(
  "Read" "Write" "Edit" "Glob" "Grep" "Bash"
  "Task" "WebFetch" "WebSearch" "TodoWrite"
  "AskUserQuestion" "Skill" "EnterPlanMode" "ExitPlanMode"
  "NotebookEdit" "LSP" "MCPSearch" "Append"
)

is_valid_tool() {
  local tool="$1"
  for valid in "${VALID_TOOLS[@]}"; do
    if [[ "$valid" == "$tool" ]]; then
      return 0
    fi
  done
  return 1
}

# 从 frontmatter 提取字段值
extract_frontmatter_field() {
  local file="$1"
  local field="$2"

  awk -v field="$field" '
    NR==1 && $0!="---" { exit 1 }
    NR>1 && $0=="---" { exit 0 }
    $0 ~ "^"field":" {
      sub("^"field": *", "")
      gsub(/^["'\'']|["'\'']$/, "")
      print
      exit 0
    }
  ' "$file"
}

echo "=========================================="
echo "Claude harness - 技能校验测试"
echo "=========================================="
echo ""

if [ ! -d "$SKILLS_DIR" ]; then
  fail_test "找不到 skills 目录: $SKILLS_DIR"
  exit 1
fi

# 收集技能目录
SKILL_DIRS=()
while IFS= read -r skill_md; do
  SKILL_DIRS+=("$(dirname "$skill_md")")
done < <(find "$SKILLS_DIR" -name "SKILL.md" -type f 2>/dev/null | sort)

if [ ${#SKILL_DIRS[@]} -eq 0 ]; then
  warn_test "找不到 SKILL.md"
  exit 0
fi

echo "1. SKILL.md frontmatter 検証"
echo "----------------------------------------"

for skill_dir in "${SKILL_DIRS[@]}"; do
  skill_name=$(basename "$skill_dir")
  skill_file="$skill_dir/SKILL.md"

  debug_log "Checking: $skill_name"

  # description 必須
  description=$(extract_frontmatter_field "$skill_file" "description")
  if [ -n "$description" ]; then
    pass_test "[$skill_name] description: ${description:0:50}..."
  else
    fail_test "[$skill_name] 找不到 description"
  fi

  # allowed-tools 必須
  allowed_tools=$(extract_frontmatter_field "$skill_file" "allowed-tools")
  if [ -n "$allowed_tools" ]; then
    pass_test "[$skill_name] allowed-tools: $allowed_tools"
  else
    fail_test "[$skill_name] 找不到 allowed-tools"
  fi
done

echo ""
echo "2. allowed-tools 有効性検証"
echo "----------------------------------------"

for skill_dir in "${SKILL_DIRS[@]}"; do
  skill_name=$(basename "$skill_dir")
  skill_file="$skill_dir/SKILL.md"

  allowed_tools=$(extract_frontmatter_field "$skill_file" "allowed-tools")
  if [ -z "$allowed_tools" ]; then
    continue
  fi

  # 解析 [Tool1, Tool2] 或 ["Tool1", "Tool2"] 格式
  # 去掉引号、方括号和空格
  tools_str=$(echo "$allowed_tools" | sed 's/^\[//' | sed 's/\]$//' | tr ',' '\n' | sed 's/^[ "]*//;s/[ "]*$//')

  invalid_found=0
  while IFS= read -r tool; do
    # 去掉多余空格和引号
    tool=$(echo "$tool" | tr -d ' "'\''')
    if [ -z "$tool" ]; then
      continue
    fi

    # 跳过通配模式（mcp__*）
    if [[ "$tool" == *"*"* ]]; then
      debug_log "[$skill_name] Wildcard pattern skipped: $tool"
      continue
    fi

    if is_valid_tool "$tool"; then
      debug_log "[$skill_name] Valid tool: $tool"
    else
      fail_test "[$skill_name] 无效工具名: $tool"
      invalid_found=1
    fi
  done <<< "$tools_str"

  if [ "$invalid_found" -eq 0 ]; then
    pass_test "[$skill_name] 所有工具名都有效"
  fi
done

echo ""
echo "3. references/ 目录校验"
echo "----------------------------------------"

for skill_dir in "${SKILL_DIRS[@]}"; do
  skill_name=$(basename "$skill_dir")
  ref_dir="$skill_dir/references"

  if [ -d "$ref_dir" ]; then
    ref_count=$(find "$ref_dir" -name "*.md" -type f | wc -l | tr -d ' ')
    if [ "$ref_count" -gt 0 ]; then
      pass_test "[$skill_name] references/: $ref_count 个文档"
    else
      warn_test "[$skill_name] references/ 为空"
    fi
  else
    debug_log "[$skill_name] 无 references/（可选）"
  fi
done

echo ""
echo "4. dependencies 検証"
echo "----------------------------------------"

# 收集所有技能名
ALL_SKILL_NAMES=()
for skill_dir in "${SKILL_DIRS[@]}"; do
  ALL_SKILL_NAMES+=("$(basename "$skill_dir")")
done

for skill_dir in "${SKILL_DIRS[@]}"; do
  skill_name=$(basename "$skill_dir")
  skill_file="$skill_dir/SKILL.md"

  dependencies=$(extract_frontmatter_field "$skill_file" "dependencies")
  if [ -z "$dependencies" ] || [ "$dependencies" == "[]" ]; then
    debug_log "[$skill_name] 无依赖"
    continue
  fi

  # 解析 [dep1, dep2] 格式
  deps_str=$(echo "$dependencies" | sed 's/^\[//' | sed 's/\]$//' | tr ',' '\n')

  invalid_dep=0
  while IFS= read -r dep; do
    dep=$(echo "$dep" | tr -d ' ')
    if [ -z "$dep" ]; then
      continue
    fi

    found=0
    for existing in "${ALL_SKILL_NAMES[@]}"; do
      if [ "$existing" == "$dep" ]; then
        found=1
        break
      fi
    done

    if [ "$found" -eq 1 ]; then
      pass_test "[$skill_name] 依赖 '$dep' 存在"
    else
      fail_test "[$skill_name] 找不到依赖 '$dep'"
      invalid_dep=1
    fi
  done <<< "$deps_str"
done

echo ""
echo "=========================================="
echo "技能校验结果汇总"
echo "=========================================="
echo -e "${GREEN}合格:${NC} $PASS_COUNT"
echo -e "${YELLOW}警告:${NC} $WARN_COUNT"
echo -e "${RED}失敗:${NC} $FAIL_COUNT"
echo ""

if [ $FAIL_COUNT -eq 0 ]; then
  echo -e "${GREEN}✓ 所有技能校验均已通过！${NC}"
  exit 0
else
  echo -e "${RED}✗ 有 $FAIL_COUNT 项校验失败${NC}"
  exit 1
fi
