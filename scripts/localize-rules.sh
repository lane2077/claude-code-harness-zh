#!/bin/bash
# localize-rules.sh
# 根据项目结构对规则进行本地化
#
# Usage: ./scripts/localize-rules.sh [--dry-run]
#
# 功能:
# - 根据项目分析结果调整 paths:
# - 增加语言特有规则
# - 保留现有自定义内容

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_PLUGIN_PATH="$(cd "${SCRIPT_DIR}/.." && pwd)"
PLUGIN_PATH="${CLAUDE_PLUGIN_ROOT:-${PLUGIN_PATH:-$DEFAULT_PLUGIN_PATH}}"
DRY_RUN=false

# 参数解析
while [[ $# -gt 0 ]]; do
  case $1 in
    --dry-run) DRY_RUN=true; shift ;;
    *) shift ;;
  esac
done

# ================================
# 项目分析
# ================================
echo "🔍 正在分析项目结构..."

# 执行 analyze-project.sh
ANALYSIS=$("$PLUGIN_PATH/scripts/analyze-project.sh" 2>/dev/null || echo '{"languages":["unknown"],"source_dirs":["."],"test_info":[],"extensions":[]}')

# 从 JSON 中提取值
LANGUAGES=$(echo "$ANALYSIS" | jq -r '.languages[]' 2>/dev/null | tr '\n' ' ')
SOURCE_DIRS=$(echo "$ANALYSIS" | jq -r '.source_dirs[]' 2>/dev/null | tr '\n' ' ')
TEST_DIRS=$(echo "$ANALYSIS" | jq -r '.test_info.dirs[]' 2>/dev/null | tr '\n' ' ')
HAS_COLOCATED_TESTS=$(echo "$ANALYSIS" | jq -r '.test_info.has_colocated_tests // false' 2>/dev/null)

echo "  语言: $LANGUAGES"
echo "  源代码目录: $SOURCE_DIRS"

# ================================
# 生成 paths 模式
# ================================
generate_code_paths() {
  local -a paths=()
  local src_dirs=($SOURCE_DIRS)

  # 按语言确定扩展名
  local extensions=""
  if [[ "$LANGUAGES" == *"typescript"* ]] || [[ "$LANGUAGES" == *"react"* ]]; then
    extensions="ts,tsx,js,jsx"
  elif [[ "$LANGUAGES" == *"javascript"* ]]; then
    extensions="js,jsx"
  elif [[ "$LANGUAGES" == *"python"* ]]; then
    extensions="py"
  elif [[ "$LANGUAGES" == *"go"* ]]; then
    extensions="go"
  elif [[ "$LANGUAGES" == *"rust"* ]]; then
    extensions="rs"
  elif [[ "$LANGUAGES" == *"ruby"* ]]; then
    extensions="rb"
  elif [[ "$LANGUAGES" == *"java"* ]] || [[ "$LANGUAGES" == *"kotlin"* ]]; then
    extensions="java,kt"
  else
    extensions="ts,tsx,js,jsx,py,rb,go,rs,java,kt"
  fi

  # 为每个源码目录生成模式
  for dir in "${src_dirs[@]}"; do
    if [ "$dir" = "." ]; then
      paths+=("**/*.{$extensions}")
    else
      paths+=("$dir/**/*.{$extensions}")
    fi
  done

  printf '%s\n' "${paths[@]}"
}

generate_test_paths() {
  local -a paths=()
  local test_dirs_arr=($TEST_DIRS)

  # 检测到的测试目录
  if [ ${#test_dirs_arr[@]} -gt 0 ]; then
    for dir in "${test_dirs_arr[@]}"; do
      paths+=("$dir/**/*.*")
    done
  else
    # 检查默认测试目录
    for dir in tests test __tests__ spec e2e; do
      if [ -d "$dir" ]; then
        paths+=("$dir/**/*.*")
      fi
    done
  fi

  # colocated tests
  if [ "$HAS_COLOCATED_TESTS" = "true" ]; then
    paths+=("**/*.{test,spec}.{ts,tsx,js,jsx,py}")
  fi

  # 默认值
  if [ ${#paths[@]} -eq 0 ]; then
    paths=(
      "**/*.{test,spec}.*"
      "tests/**/*.*"
      "test/**/*.*"
    )
  fi

  printf '%s\n' "${paths[@]}"
}

render_paths_block() {
  local label="$1"
  shift

  printf '%s\n' "${label}"
  for path_pattern in "$@"; do
    printf '  - "%s"\n' "$path_pattern"
  done
}

# ================================
# 生成规则文件
# ================================
CODE_PATHS=()
while IFS= read -r line; do
  [ -n "$line" ] && CODE_PATHS+=("$line")
done < <(generate_code_paths)

TEST_PATHS=()
while IFS= read -r line; do
  [ -n "$line" ] && TEST_PATHS+=("$line")
done < <(generate_test_paths)

CODE_PATHS_BLOCK="$(render_paths_block "paths:" "${CODE_PATHS[@]}")"
TEST_PATHS_BLOCK="$(render_paths_block "paths:" "${TEST_PATHS[@]}")"

echo ""
echo "📝 将生成的 paths:"
printf '  代码:\n%s\n' "$(printf '    - %s\n' "${CODE_PATHS[@]}")"
printf '  测试:\n%s\n' "$(printf '    - %s\n' "${TEST_PATHS[@]}")"

if [ "$DRY_RUN" = true ]; then
  echo ""
  echo "🔍 [Dry Run] 不会实际修改任何文件"
  exit 0
fi

# 确保 .claude/rules 目录存在
mkdir -p .claude/rules

# ================================
# 本地化 coding-standards.md
# ================================
echo ""
echo "📁 正在本地化规则..."

# 从模板生成（如已有文件则覆盖更新）
CODING_STANDARDS=".claude/rules/coding-standards.md"

# 添加语言特有章节
LANG_SPECIFIC=""
if [[ "$LANGUAGES" == *"typescript"* ]]; then
  LANG_SPECIFIC+="
## TypeScript 固有

- 禁止使用 \`any\`（请改用 \`unknown\`）
- 显式声明返回值类型
- 启用严格的 null 检查
"
fi

if [[ "$LANGUAGES" == *"python"* ]]; then
  LANG_SPECIFIC+="
## Python 固有

- 遵循 PEP 8 风格指南
- 使用类型注解
- docstring 采用 Google 风格
"
fi

if [[ "$LANGUAGES" == *"react"* ]]; then
  LANG_SPECIFIC+="
## React 固有

- 使用函数组件
- 自定义 Hook 使用 \`use\` 前缀
- 必须定义 Props 类型
"
fi

# 生成 coding-standards.md
cat > "$CODING_STANDARDS" << EOF
---
description: 编码规范（仅在编辑代码文件时适用）
${CODE_PATHS_BLOCK}
---

# Coding Standards

## Commit Message 规范

| Prefix | 用途 | 例 |
|--------|------|-----|
| \`feat:\` | 新功能 | \`feat: 新增用户认证\` |
| \`fix:\` | Bug 修复 | \`fix: 修复登录错误\` |
| \`docs:\` | 文档 | \`docs: 更新 README\` |
| \`refactor:\` | 重构 | \`refactor: 整理认证逻辑\` |
| \`test:\` | 测试 | \`test: 增加认证测试\` |
| \`chore:\` | 其他 | \`chore: 更新依赖\` |

## 代码风格

- ✅ 遵循现有代码风格
- ✅ 只做完成需求所需的最小改动
- ❌ 不要“顺手优化”未改动的代码
- ❌ 不要进行未被要求的重构
- ❌ 不要添加过量注释
$LANG_SPECIFIC
## Pull Request

- 标题：简洁描述改动内容（50 字以内）
- 说明：明确写出“做了什么”“为什么这样做”
- 必须写明测试方法
EOF

echo "  ✅ $CODING_STANDARDS"

# ================================
# 本地化 testing.md
# ================================
TESTING_RULES=".claude/rules/testing.md"

cat > "$TESTING_RULES" << EOF
---
description: 创建或编辑测试文件时的规则
${TEST_PATHS_BLOCK}
---

# Testing Rules

## 测试编写原则

1. **边界测试**: 必须覆盖输入边界值
2. **正常 / 异常路径**: 两类情况都要覆盖
3. **独立性**: 每个测试都不依赖其他测试
4. **明确命名**: 仅看测试名就能知道在测什么

## 测试命名规范

\`\`\`
describe('機能名', () => {
  it('should 在某条件下表现为预期行为', () => {
    // ...
  });
});
\`\`\`

## 禁止事项

- ❌ 编写依赖实现内部细节的测试
- ❌ 直接连接外部服务（应使用 mock）
- ❌ 在测试之间共享状态
EOF

echo "  ✅ $TESTING_RULES"

# ================================
# 完了
# ================================
echo ""
echo "✅ 规则本地化已完成"
echo ""
echo "📋 已生成的规则:"
echo "  - .claude/rules/coding-standards.md (paths: YAML list)"
echo "  - .claude/rules/testing.md (paths: YAML list)"
