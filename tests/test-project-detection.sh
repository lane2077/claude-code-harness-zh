#!/bin/bash
# test-project-detection.sh
# /harness-init 项目判定逻辑（3 值判定）验证脚本
#
# Usage: ./tests/test-project-detection.sh
#
# 测试用例：
# 1. 空目录 → "new"
# 2. 存在已有代码（10+ 文件 + src/）→ "existing"
# 3. 只有模板（有 package.json，代码 0）→ "ambiguous" (template_only)
# 4. 只有 README.md → "ambiguous" (readme_only)
# 5. 代码文件 3～9 个 → "ambiguous" (few_files)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEST_DIR=$(mktemp -d)

# 彩色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# 计数器
PASSED=0
FAILED=0

cleanup() {
  rm -rf "$TEST_DIR"
}
trap cleanup EXIT

log_pass() {
  echo -e "${GREEN}✅ PASS${NC}: $1"
  PASSED=$((PASSED + 1))
}

log_fail() {
  echo -e "${RED}❌ FAIL${NC}: $1"
  echo "  期望: $2"
  echo "  实际: $3"
  FAILED=$((FAILED + 1))
}

# ================================
# 判定逻辑模拟
# ================================

detect_project_type() {
  local dir="$1"
  cd "$dir"

  # 统计代码文件数量（排除 node_modules、.venv、dist）
  local code_count
  code_count=$(find . -type f \( -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" -o -name "*.py" -o -name "*.rs" -o -name "*.go" \) \
    ! -path "*/node_modules/*" ! -path "*/.venv/*" ! -path "*/dist/*" ! -path "*/.next/*" ! -path "*/__pycache__/*" 2>/dev/null | wc -l | tr -d ' ')

  # 全部文件数量（不含隐藏文件）
  local total_files
  total_files=$(find . -type f ! -name ".*" ! -path "*/.*" 2>/dev/null | wc -l | tr -d ' ')

  # 检查是否只有隐藏文件 / 目录
  local visible_files
  visible_files=$(ls 2>/dev/null | wc -l | tr -d ' ')

  # 检查源码目录是否存在
  local has_src_dir=false
  [ -d "src" ] || [ -d "app" ] || [ -d "lib" ] && has_src_dir=true

  # 检查包管理器文件是否存在
  local has_package_file=false
  [ -f "package.json" ] || [ -f "requirements.txt" ] || [ -f "pyproject.toml" ] || [ -f "Cargo.toml" ] || [ -f "go.mod" ] && has_package_file=true

  # 判定逻辑

  # Step 1: 检查是否为空目录
  if [ "$visible_files" -eq 0 ]; then
    echo "new"
    return
  fi

  # 检查是否只有 .gitignore/.git
  local only_git=true
  for f in $(ls -A 2>/dev/null); do
    if [ "$f" != ".git" ] && [ "$f" != ".gitignore" ]; then
      only_git=false
      break
    fi
  done
  if [ "$only_git" = true ]; then
    echo "new"
    return
  fi

  # Step 2: 检查是否存在实质代码
  if [ "$code_count" -ge 10 ] && [ "$has_src_dir" = true ]; then
    echo "existing"
    return
  fi

  if [ "$has_package_file" = true ] && [ "$code_count" -ge 3 ]; then
    echo "existing"
    return
  fi

  # Step 3: 分类模糊场景
  if [ "$has_package_file" = true ] && [ "$code_count" -eq 0 ]; then
    echo "ambiguous:template_only"
    return
  fi

  if [ "$code_count" -ge 1 ] && [ "$code_count" -lt 10 ]; then
    echo "ambiguous:few_files"
    return
  fi

  # 只有 README.md / LICENSE
  local readme_only=true
  for f in $(ls 2>/dev/null); do
    if [ "$f" != "README.md" ] && [ "$f" != "LICENSE" ] && [ "$f" != "LICENSE.md" ]; then
      readme_only=false
      break
    fi
  done
  if [ "$readme_only" = true ]; then
    echo "ambiguous:readme_only"
    return
  fi

  # 只有配置文件
  echo "ambiguous:scaffold_only"
}

# ================================
# 测试用例
# ================================

echo "================================"
echo "项目判定逻辑测试"
echo "================================"
echo ""

# 测试 1：空目录
echo "--- Test 1: 空目录 ---"
TEST1_DIR="$TEST_DIR/test1_empty"
mkdir -p "$TEST1_DIR"
RESULT=$(detect_project_type "$TEST1_DIR")
if [ "$RESULT" = "new" ]; then
  log_pass "空目录 → new"
else
  log_fail "空目录" "new" "$RESULT"
fi

# 测试 2：只有 .git
echo "--- Test 2: 只有 .git ---"
TEST2_DIR="$TEST_DIR/test2_git_only"
mkdir -p "$TEST2_DIR/.git"
RESULT=$(detect_project_type "$TEST2_DIR")
if [ "$RESULT" = "new" ]; then
  log_pass "只有 .git → new"
else
  log_fail "只有 .git" "new" "$RESULT"
fi

# 测试 3：已有项目（10+ 文件 + src/）
echo "--- Test 3: 已有项目（10+ 文件 + src/）---"
TEST3_DIR="$TEST_DIR/test3_existing"
mkdir -p "$TEST3_DIR/src"
for i in $(seq 1 15); do
  touch "$TEST3_DIR/src/file$i.ts"
done
touch "$TEST3_DIR/package.json"
RESULT=$(detect_project_type "$TEST3_DIR")
if [ "$RESULT" = "existing" ]; then
  log_pass "10+ 文件 + src/ → existing"
else
  log_fail "10+ 文件 + src/" "existing" "$RESULT"
fi

# 测试 4：只有模板（有 package.json，代码 0）
echo "--- Test 4: 只有模板 ---"
TEST4_DIR="$TEST_DIR/test4_template"
mkdir -p "$TEST4_DIR"
echo '{"name": "test"}' > "$TEST4_DIR/package.json"
touch "$TEST4_DIR/README.md"
RESULT=$(detect_project_type "$TEST4_DIR")
if [ "$RESULT" = "ambiguous:template_only" ]; then
  log_pass "package.json + 代码 0 → ambiguous:template_only"
else
  log_fail "package.json + 代码 0" "ambiguous:template_only" "$RESULT"
fi

# 测试 5：只有 README.md
echo "--- Test 5: 只有 README.md ---"
TEST5_DIR="$TEST_DIR/test5_readme"
mkdir -p "$TEST5_DIR"
touch "$TEST5_DIR/README.md"
RESULT=$(detect_project_type "$TEST5_DIR")
if [ "$RESULT" = "ambiguous:readme_only" ]; then
  log_pass "只有 README.md → ambiguous:readme_only"
else
  log_fail "只有 README.md" "ambiguous:readme_only" "$RESULT"
fi

# 测试 6：5 个代码文件（较少）
echo "--- Test 6: 5 个代码文件 ---"
TEST6_DIR="$TEST_DIR/test6_few_files"
mkdir -p "$TEST6_DIR"
for i in $(seq 1 5); do
  touch "$TEST6_DIR/file$i.ts"
done
RESULT=$(detect_project_type "$TEST6_DIR")
if [[ "$RESULT" == ambiguous:few_files ]]; then
  log_pass "5 个代码文件 → ambiguous:few_files"
else
  log_fail "5 个代码文件" "ambiguous:few_files" "$RESULT"
fi

# 测试 7：package.json + 代码 3 个以上 → existing
echo "--- Test 7: package.json + 代码 3 个 → existing ---"
TEST7_DIR="$TEST_DIR/test7_package_code"
mkdir -p "$TEST7_DIR"
echo '{"name": "test"}' > "$TEST7_DIR/package.json"
for i in $(seq 1 4); do
  touch "$TEST7_DIR/file$i.ts"
done
RESULT=$(detect_project_type "$TEST7_DIR")
if [ "$RESULT" = "existing" ]; then
  log_pass "package.json + 代码 4 个 → existing"
else
  log_fail "package.json + 代码 4 个" "existing" "$RESULT"
fi

# ================================
# 结果汇总
# ================================

echo ""
echo "================================"
echo "测试结果汇总"
echo "================================"
echo -e "合格: ${GREEN}${PASSED}${NC}"
echo -e "失败: ${RED}${FAILED}${NC}"

if [ "$FAILED" -gt 0 ]; then
  exit 1
else
  echo ""
  echo -e "${GREEN}所有测试均已通过！${NC}"
  exit 0
fi
