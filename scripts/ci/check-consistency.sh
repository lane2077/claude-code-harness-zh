#!/bin/bash
# check-consistency.sh
# 检查插件整体一致性
#
# Usage: ./scripts/ci/check-consistency.sh
# Exit codes:
#   0 - All checks passed
#   1 - Inconsistencies found

set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ERRORS=0

echo "🔍 claude-code-harness 一致性检查"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ================================
# 1. 检查模板文件是否存在
# ================================
echo ""
echo "📁 [1/12] 检查模板文件是否存在..."

REQUIRED_TEMPLATES=(
  "templates/AGENTS.md.template"
  "templates/CLAUDE.md.template"
  "templates/Plans.md.template"
  "templates/.claude-code-harness-version.template"
  "templates/.claude-code-harness.config.yaml.template"
  "templates/cursor/commands/start-session.md"
  "templates/cursor/commands/project-overview.md"
  "templates/cursor/commands/plan-with-cc.md"
  "templates/cursor/commands/handoff-to-claude.md"
  "templates/cursor/commands/review-cc-work.md"
  "templates/claude/settings.security.json.template"
  "templates/claude/settings.local.json.template"
  "templates/rules/workflow.md.template"
  "templates/rules/coding-standards.md.template"
  "templates/rules/plans-management.md.template"
  "templates/rules/testing.md.template"
  "templates/rules/ui-debugging-agent-browser.md.template"
)

for template in "${REQUIRED_TEMPLATES[@]}"; do
  if [ ! -f "$PLUGIN_ROOT/$template" ]; then
    echo "  ❌ 缺失: $template"
    ERRORS=$((ERRORS + 1))
  else
    echo "  ✅ $template"
  fi
done

# ================================
# 2. 命令 ↔ 技能 的一致性
# ================================
echo ""
echo "🔗 [2/12] 检查命令 ↔ 技能 的引用一致性..."

# 检查命令引用的模板是否存在
check_command_references() {
  local cmd_file="$1"
  local cmd_name=$(basename "$cmd_file" .md)

  # 提取对模板的引用
  local refs=$(grep -oE 'templates/[a-zA-Z0-9/_.-]+' "$cmd_file" 2>/dev/null || true)

  for ref in $refs; do
    if [ ! -e "$PLUGIN_ROOT/$ref" ] && [ ! -e "$PLUGIN_ROOT/${ref}.template" ]; then
      echo "  ❌ $cmd_name: 引用目标不存在: $ref"
      ERRORS=$((ERRORS + 1))
    fi
  done
}

for cmd in "$PLUGIN_ROOT/commands"/*.md; do
  check_command_references "$cmd"
done
echo "  ✅ 命令引用检查完成"

# ================================
# 3. 版本号一致性
# ================================
echo ""
echo "🏷️ [3/12] 检查版本号一致性..."

VERSION_FILE="$PLUGIN_ROOT/VERSION"
PLUGIN_JSON="$PLUGIN_ROOT/.claude-plugin/plugin.json"

if [ -f "$VERSION_FILE" ] && [ -f "$PLUGIN_JSON" ]; then
  FILE_VERSION=$(cat "$VERSION_FILE" | tr -d '[:space:]')
  JSON_VERSION=$(grep '"version"' "$PLUGIN_JSON" | head -1 | sed 's/.*: *"\([^"]*\)".*/\1/')

  if [ "$FILE_VERSION" != "$JSON_VERSION" ]; then
    echo "  ❌ 版本不一致: VERSION=$FILE_VERSION, plugin.json=$JSON_VERSION"
    ERRORS=$((ERRORS + 1))
  else
    echo "  ✅ VERSION 与 plugin.json 一致: $FILE_VERSION"
  fi
fi

LATEST_RELEASE_URL="https://github.com/lane2077/claude-code-harness-zh/releases/latest"
LATEST_RELEASE_BADGE="https://img.shields.io/github/v/release/lane2077/claude-code-harness-zh?display_name=tag&sort=semver"

# ================================
# 4. 技能的预期文件结构
# ================================
echo ""
echo "📋 [4/12] 检查技能定义的预期文件结构..."

# 2agent 配置已整合进 harness-setup (v3)
# 检查 skills-v3/harness-setup/SKILL.md 是否存在
SETUP_V3="$PLUGIN_ROOT/skills-v3/harness-setup/SKILL.md"
if [ -f "$SETUP_V3" ]; then
  echo "  ✅ skills-v3/harness-setup/SKILL.md 存在（包含 2agent 配置）"
else
  echo "  ❌ 未找到 skills-v3/harness-setup/SKILL.md"
  ERRORS=$((ERRORS + 1))
fi

# ================================
# 5. Hooks 配置一致性
# ================================
echo ""
echo "🪝 [5/12] 检查 Hooks 配置一致性..."

HOOKS_JSON="$PLUGIN_ROOT/hooks/hooks.json"
if [ -f "$HOOKS_JSON" ]; then
  # 检查 hooks.json 中引用的脚本是否存在
  SCRIPT_REFS=$(grep -oE '\$\{CLAUDE_PLUGIN_ROOT\}/scripts/[a-zA-Z0-9_./-]+' "$HOOKS_JSON" 2>/dev/null || true)

  for ref in $SCRIPT_REFS; do
    script_name=$(echo "$ref" | sed 's|\${CLAUDE_PLUGIN_ROOT}/scripts/||')
    if [ ! -f "$PLUGIN_ROOT/scripts/$script_name" ]; then
      echo "  ❌ hooks.json: 脚本不存在: scripts/$script_name"
      ERRORS=$((ERRORS + 1))
    else
      echo "  ✅ scripts/$script_name"
    fi
  done
fi

# ================================
# 6. /start-task 废弃后的回归检查
# ================================
echo ""
echo "🚫 [6/12] 检查 /start-task 废弃后的回归情况..."

# 面向实际使用流程的文件（排除 CHANGELOG 等历史文件）
START_TASK_TARGETS=(
  "commands/"
  "skills/"
  "workflows/"
  "profiles/"
  "templates/"
  "scripts/"
  "DEVELOPMENT_FLOW_GUIDE.md"
  "IMPLEMENTATION_GUIDE.md"
  "README.md"
)

START_TASK_FOUND=0
START_TASK_EXCLUDE_DELETED=$'\u524a\u9664'
START_TASK_EXCLUDE_REMOVED=$'\u5ec3\u6b62'
START_TASK_EXCLUDE_EQUIVALENT=$'\u76f8\u5f53'
START_TASK_EXCLUDE_MERGED=$'\u7d71\u5408'
START_TASK_EXCLUDE_LEGACY=$'\u5f93\u6765'
START_TASK_EXCLUDE_ABSORBED=$'\u5438\u53ce'
START_TASK_EXCLUDE_IMPROVEMENT=$'\u6539\u5584'
START_TASK_EXCLUDE_DIFF_USAGE=$'\u4f7f\u3044\u5206\u3051'
for target in "${START_TASK_TARGETS[@]}"; do
  if [ -e "$PLUGIN_ROOT/$target" ]; then
    # 搜索对 /start-task 的引用（排除历史和说明性语境）
    # 排除模式：删除/废弃/Removed（历史）、等价/合并/旧版/吸收（迁移说明）、改进/区别使用（CHANGELOG）
    REFS=$(grep -rn "/start-task" "$PLUGIN_ROOT/$target" 2>/dev/null \
      | grep -v "$START_TASK_EXCLUDE_DELETED" | grep -v "$START_TASK_EXCLUDE_REMOVED" | grep -v "Removed" \
      | grep -v "$START_TASK_EXCLUDE_EQUIVALENT" | grep -v "$START_TASK_EXCLUDE_MERGED" | grep -v "$START_TASK_EXCLUDE_LEGACY" | grep -v "$START_TASK_EXCLUDE_ABSORBED" \
      | grep -v "$START_TASK_EXCLUDE_IMPROVEMENT" | grep -v "$START_TASK_EXCLUDE_DIFF_USAGE" | grep -v "CHANGELOG" \
      | grep -v "check-consistency.sh" \
      || true)
    if [ -n "$REFS" ]; then
      echo "  ❌ 仍残留 /start-task 引用: $target"
      echo "$REFS" | head -3 | sed 's/^/      /'
      START_TASK_FOUND=$((START_TASK_FOUND + 1))
    fi
  fi
done

if [ $START_TASK_FOUND -eq 0 ]; then
  echo "  ✅ 使用流程文件中已无 /start-task 引用"
else
  ERRORS=$((ERRORS + START_TASK_FOUND))
fi

# ================================
# 7. docs/ 规范化回归检查
# ================================
echo ""
echo "📁 [7/12] 检查 docs/ 规范化是否回退..."

# 检查 proposal.md / priority_matrix.md 是否仍被当作根路径引用
DOCS_TARGETS=(
  "commands/"
  "skills/"
)

DOCS_ISSUES=0
for target in "${DOCS_TARGETS[@]}"; do
  if [ -d "$PLUGIN_ROOT/$target" ]; then
    # 搜索对根目录下 proposal.md / technical-spec.md / priority_matrix.md 的引用
    # 检出没有 docs/ 前缀的写法
    REFS=$(grep -rn "proposal.md\|technical-spec.md\|priority_matrix.md" "$PLUGIN_ROOT/$target" 2>/dev/null | grep -v "docs/" | grep -v "\.template" || true)
    if [ -n "$REFS" ]; then
      echo "  ❌ 存在未带 docs/ 前缀的引用: $target"
      echo "$REFS" | head -3 | sed 's/^/      /'
      DOCS_ISSUES=$((DOCS_ISSUES + 1))
    fi
  fi
done

if [ $DOCS_ISSUES -eq 0 ]; then
  echo "  ✅ docs/ 规范化正常"
else
  ERRORS=$((ERRORS + DOCS_ISSUES))
fi

# ================================
# 8. bypassPermissions 默认前提的回归检查
# ================================
echo ""
echo "🔓 [8/12] 检查 bypassPermissions 默认前提是否回退..."

BYPASS_ISSUES=0

# Check 1: 确认 templates 中没有把 disableBypassPermissionsMode 加回来
SECURITY_TEMPLATE="$PLUGIN_ROOT/templates/claude/settings.security.json.template"
if [ -f "$SECURITY_TEMPLATE" ]; then
  if grep -q "disableBypassPermissionsMode" "$SECURITY_TEMPLATE"; then
    echo "  ❌ settings.security.json.template 里仍然存在 disableBypassPermissionsMode"
    echo "      当前默认依赖 bypassPermissions，请删除这个设置"
    BYPASS_ISSUES=$((BYPASS_ISSUES + 1))
  else
    echo "  ✅ 未发现 disableBypassPermissionsMode"
  fi
fi

# Check 2: 确认 permissions.ask 中没有 Edit / Write
if [ -f "$SECURITY_TEMPLATE" ]; then
  if grep -q '"Edit' "$SECURITY_TEMPLATE" || grep -q '"Write' "$SECURITY_TEMPLATE"; then
    echo "  ❌ settings.security.json.template 的 ask 中包含 Edit/Write"
    echo "      当前默认依赖 bypassPermissions，请不要把 Edit/Write 放进 ask"
    BYPASS_ISSUES=$((BYPASS_ISSUES + 1))
  else
    echo "  ✅ ask 中不包含 Edit/Write"
  fi
fi

# Check 2.5: Bash 权限语法回归检查（prefix 必须是 :*）
if [ -f "$SECURITY_TEMPLATE" ]; then
  # Portable regex: use [(] / [*] instead of escaping to avoid BSD grep issues.
  if grep -nEq 'Bash[(][^)]*[^:][*]' "$SECURITY_TEMPLATE"; then
    echo "  ❌ settings.security.json.template 中存在不合法的 Bash 权限语法"
    echo "      prefix 匹配必须使用 :*（例如：Bash(git status:*)）"
    grep -nE 'Bash[(][^)]*[^:][*]' "$SECURITY_TEMPLATE" | head -3 | sed 's/^/      /'
    BYPASS_ISSUES=$((BYPASS_ISSUES + 1))
  else
    echo "  ✅ Bash 权限语法正常 (:*)"
  fi
fi

# Check 3: 确认 settings.local.json.template 存在，且 defaultMode 为已记录的 permission mode
# NOTE: 默认仍保持 bypassPermissions，Auto Mode 仍视为 teammate 执行路径上的后续 rollout
LOCAL_TEMPLATE="$PLUGIN_ROOT/templates/claude/settings.local.json.template"
if [ -f "$LOCAL_TEMPLATE" ]; then
  if grep -q '"defaultMode"[[:space:]]*:[[:space:]]*"bypassPermissions"' "$LOCAL_TEMPLATE"; then
    mode_val=$(grep '"defaultMode"' "$LOCAL_TEMPLATE" | head -1 | sed 's/.*: *"\([^"]*\)".*/\1/')
    echo "  ✅ settings.local.json.template: defaultMode=${mode_val}"
  else
    echo "  ❌ settings.local.json.template 中不存在 defaultMode=bypassPermissions"
    BYPASS_ISSUES=$((BYPASS_ISSUES + 1))
  fi
else
  echo "  ❌ settings.local.json.template 不存在"
  BYPASS_ISSUES=$((BYPASS_ISSUES + 1))
fi

if [ $BYPASS_ISSUES -eq 0 ]; then
  echo "  ✅ bypassPermissions 默认前提正常"
else
  ERRORS=$((ERRORS + BYPASS_ISSUES))
fi

# ================================
# 9. ccp-* 技能废弃后的回归检查
# ================================
echo ""
echo "🚫 [9/12] 检查 ccp-* 技能废弃后的回归情况..."

CCP_ISSUES=0

# Check 1: 确认 skills 的 name: 中不再含有 ccp-
CCP_NAMES=$(grep -rn "^name: ccp-" "$PLUGIN_ROOT/skills/" 2>/dev/null || true)
if [ -n "$CCP_NAMES" ]; then
  echo "  ❌ skills 中仍残留 name: ccp-*"
  echo "$CCP_NAMES" | head -3 | sed 's/^/      /'
  CCP_ISSUES=$((CCP_ISSUES + 1))
else
  echo "  ✅ skills 中没有 name: ccp-*"
fi

# Check 2: 确认 workflows 的 skill: 中不再含有 ccp-
CCP_WORKFLOWS=$(grep -rn "skill: ccp-" "$PLUGIN_ROOT/workflows/" 2>/dev/null || true)
if [ -n "$CCP_WORKFLOWS" ]; then
  echo "  ❌ workflows 中仍残留 skill: ccp-*"
  echo "$CCP_WORKFLOWS" | head -3 | sed 's/^/      /'
  CCP_ISSUES=$((CCP_ISSUES + 1))
else
  echo "  ✅ workflows 中没有 skill: ccp-*"
fi

# Check 3: 确认不存在残留的 ccp-* 目录
CCP_DIRS=$(find "$PLUGIN_ROOT/skills" -type d -name "ccp-*" 2>/dev/null || true)
if [ -n "$CCP_DIRS" ]; then
  echo "  ❌ 仍残留 ccp-* 目录"
  echo "$CCP_DIRS" | head -3 | sed 's/^/      /'
  CCP_ISSUES=$((CCP_ISSUES + 1))
else
  echo "  ✅ 没有 ccp-* 目录"
fi

if [ $CCP_ISSUES -eq 0 ]; then
  echo "  ✅ ccp-* 技能废弃状态正常"
else
  ERRORS=$((ERRORS + CCP_ISSUES))
fi

# ================================
# 10. v3 技能镜像检查
# ================================
echo ""
echo "📦 [10/12] 检查 v3 技能镜像..."

V3_SKILLS_DIR="$PLUGIN_ROOT/skills-v3"
CLAUDE_MIRROR="$PLUGIN_ROOT/skills"
CODEX_MIRROR="$PLUGIN_ROOT/codex/.codex/skills"
OPENCODE_MIRROR="$PLUGIN_ROOT/opencode/skills"
MIRROR_ISSUES=0

# 检查 v3 核心技能（5 个 harness- 前缀动词技能）的镜像
V3_CORE_SKILLS="harness-plan harness-work harness-review harness-release harness-setup"
V3_AUX_SKILLS="harness-sync"

if [ -d "$V3_SKILLS_DIR" ]; then
  for skill in $V3_CORE_SKILLS; do
    src="$V3_SKILLS_DIR/$skill"
    for mirror_name in claude codex opencode; do
      case "$mirror_name" in
        claude) mirror_root="$CLAUDE_MIRROR" ;;
        codex) mirror_root="$CODEX_MIRROR" ;;
        opencode) mirror_root="$OPENCODE_MIRROR" ;;
      esac

      if [ ! -d "$mirror_root" ]; then
        continue
      fi

      mirror_path="$mirror_root/$skill"
      if [ ! -d "$mirror_path" ]; then
        echo "  ❌ $mirror_name: $skill 不存在对应目录"
        MIRROR_ISSUES=$((MIRROR_ISSUES + 1))
        continue
      fi

      if [ -L "$mirror_path" ]; then
        echo "  ❌ $mirror_name: $skill 仍然是 symlink"
        MIRROR_ISSUES=$((MIRROR_ISSUES + 1))
        continue
      fi

      if diff -qr "$src" "$mirror_path" >/dev/null 2>&1; then
        echo "  ✅ $mirror_name: $skill mirror is in sync"
      else
        echo "  ❌ $mirror_name: $skill 镜像与 skills-v3 不一致"
        MIRROR_ISSUES=$((MIRROR_ISSUES + 1))
      fi
    done
  done

  for skill in $V3_AUX_SKILLS; do
    src="$V3_SKILLS_DIR/$skill"
    for mirror_name in claude codex opencode; do
      case "$mirror_name" in
        claude) mirror_root="$CLAUDE_MIRROR" ;;
        codex) mirror_root="$CODEX_MIRROR" ;;
        opencode) mirror_root="$OPENCODE_MIRROR" ;;
      esac

      if [ ! -d "$mirror_root" ]; then
        continue
      fi

      mirror_path="$mirror_root/$skill"
      if [ ! -d "$mirror_path" ]; then
        echo "  ❌ $mirror_name: $skill 不存在对应目录"
        MIRROR_ISSUES=$((MIRROR_ISSUES + 1))
        continue
      fi

      if [ -L "$mirror_path" ]; then
        echo "  ❌ $mirror_name: $skill 仍然是 symlink"
        MIRROR_ISSUES=$((MIRROR_ISSUES + 1))
        continue
      fi

      if diff -qr "$src" "$mirror_path" >/dev/null 2>&1; then
        echo "  ✅ $mirror_name: $skill mirror is in sync"
      else
        echo "  ❌ $mirror_name: $skill mirror drifted from skills-v3/$skill"
        MIRROR_ISSUES=$((MIRROR_ISSUES + 1))
      fi
    done
  done
else
  echo "  ⚠️ skills-v3/ 不存在（跳过）"
fi

if [ $MIRROR_ISSUES -gt 0 ]; then
  ERRORS=$((ERRORS + MIRROR_ISSUES))
fi

# breezing alias 必须在 public mirror 和 codex mirror 中都与 skills-v3 保持一致
for mirror_entry in "claude:$CLAUDE_MIRROR/breezing" "codex:$CODEX_MIRROR/breezing"; do
  mirror_name="${mirror_entry%%:*}"
  mirror_path="${mirror_entry#*:}"
  if [ ! -d "$mirror_path" ]; then
    echo "  ❌ $mirror_name: breezing 不存在对应目录"
    ERRORS=$((ERRORS + 1))
    continue
  fi

  if [ -L "$mirror_path" ]; then
    echo "  ❌ $mirror_name: breezing 仍然是 symlink"
    ERRORS=$((ERRORS + 1))
    continue
  fi

  if diff -qr "$V3_SKILLS_DIR/breezing" "$mirror_path" >/dev/null 2>&1; then
    echo "  ✅ $mirror_name: breezing mirror is in sync"
  else
    echo "  ❌ $mirror_name: breezing 镜像与 skills-v3 不一致"
    ERRORS=$((ERRORS + 1))
  fi
done

# ================================
# 11. CHANGELOG 格式校验
# ================================
echo ""
echo "📝 [11/12] 校验 CHANGELOG 格式..."

CHANGELOG_ISSUES=0

for changelog in "$PLUGIN_ROOT/CHANGELOG.md" "$PLUGIN_ROOT/CHANGELOG_ja.md"; do
  if [ ! -f "$changelog" ]; then
    continue
  fi

  cl_name=$(basename "$changelog")

  # Check 1: Keep a Changelog 标题格式（## [x.y.z] - YYYY-MM-DD）
  BAD_DATES=$(grep -nE '^\#\# \[[0-9]' "$changelog" | grep -vE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | grep -v "Unreleased" || true)
  if [ -n "$BAD_DATES" ]; then
    echo "  ❌ $cl_name: 存在不是 ISO 8601 日期格式的条目"
    echo "$BAD_DATES" | head -3 | sed 's/^/      /'
    CHANGELOG_ISSUES=$((CHANGELOG_ISSUES + 1))
  fi

  # Check 2: 非标准 section 标题（不属于 Keep a Changelog 1.1.0 的 6 种类型）
  CHANGELOG_JA_READER_HEADING=$'\u3042\u306a\u305f\u306b\u3068\u3063\u3066'
  NON_STANDARD=$(grep -nE '^\#\#\# ' "$changelog" \
    | grep -viE "(Added|Changed|Deprecated|Removed|Fixed|Security|What.*Changed|${CHANGELOG_JA_READER_HEADING})" \
    | grep -viE '(Internal|Breaking|Migration|Summary|Before)' \
    || true)
  if [ -n "$NON_STANDARD" ]; then
    echo "  ⚠️ $cl_name: 存在非标准 section 标题（建议人工确认）"
    echo "$NON_STANDARD" | head -3 | sed 's/^/      /'
    # 仅警告，不计为错误
  fi

  # Check 3: 确认存在 [Unreleased] section
  if ! grep -q '^\#\# \[Unreleased\]' "$changelog"; then
    echo "  ❌ $cl_name: 缺少 [Unreleased] section"
    CHANGELOG_ISSUES=$((CHANGELOG_ISSUES + 1))
  fi
done

if [ $CHANGELOG_ISSUES -eq 0 ]; then
  echo "  ✅ CHANGELOG 格式正常"
else
  ERRORS=$((ERRORS + CHANGELOG_ISSUES))
fi

# ================================
# 12. README claim drift 检查
# ================================
echo ""
echo "📚 [12/12] 检查 README claim drift..."

README_ISSUES=0
README_EN="$PLUGIN_ROOT/README.md"
README_ZH="$PLUGIN_ROOT/README_zh.md"
SCOPE_DOC="$PLUGIN_ROOT/docs/distribution-scope.md"
RUBRIC_DOC="$PLUGIN_ROOT/docs/benchmark-rubric.md"
POSITIONING_DOC="$PLUGIN_ROOT/docs/positioning-notes.md"
WORK_ALL_DOC="$PLUGIN_ROOT/docs/evidence/work-all.md"
README_JA_STALE_PRODUCTION="$(printf '\xe6\x9c\xac\xe7\x95\xaa\xe5\x93\x81\xe8\xb3\xaa\xe3\x81\xae\xe3\x82\xb3\xe3\x83\xbc\xe3\x83\x89\xe3\x80\x82')"

check_fixed_string() {
  local file_path="$1"
  local needle="$2"
  local label="$3"

  if [ ! -f "$file_path" ]; then
    echo "  ❌ ${label}: 文件不存在: $file_path"
    README_ISSUES=$((README_ISSUES + 1))
    return
  fi

  if grep -qF "$needle" "$file_path"; then
    echo "  ✅ ${label}"
  else
    echo "  ❌ ${label}: 未找到必需字符串"
    README_ISSUES=$((README_ISSUES + 1))
  fi
}

check_absent_string() {
  local file_path="$1"
  local needle="$2"
  local label="$3"

  if [ ! -f "$file_path" ]; then
    echo "  ❌ ${label}: 文件不存在: $file_path"
    README_ISSUES=$((README_ISSUES + 1))
    return
  fi

  if grep -qF "$needle" "$file_path"; then
    echo "  ❌ ${label}: 仍残留旧 claim"
    README_ISSUES=$((README_ISSUES + 1))
  else
    echo "  ✅ ${label}"
  fi
}

check_exists() {
  local file_path="$1"
  local label="$2"

  if [ -f "$file_path" ]; then
    echo "  ✅ ${label}"
  else
    echo "  ❌ ${label}: 文件不存在"
    README_ISSUES=$((README_ISSUES + 1))
  fi
}

check_fixed_string "$README_EN" "$LATEST_RELEASE_URL" "README.md latest release link"
check_fixed_string "$README_ZH" "$LATEST_RELEASE_URL" "README_zh.md latest release link"
check_fixed_string "$README_EN" "$LATEST_RELEASE_BADGE" "README.md latest release badge"
check_fixed_string "$README_ZH" "$LATEST_RELEASE_BADGE" "README_zh.md latest release badge"

check_exists "$SCOPE_DOC" "distribution-scope.md"
check_exists "$RUBRIC_DOC" "benchmark-rubric.md"
check_exists "$POSITIONING_DOC" "positioning-notes.md"
check_exists "$WORK_ALL_DOC" "work-all evidence doc"

check_fixed_string "$README_EN" "docs/CLAUDE_CODE_COMPATIBILITY.md" "README.md compatibility doc link"
check_fixed_string "$README_EN" "docs/CURSOR_INTEGRATION.md" "README.md cursor doc link"
check_fixed_string "$README_EN" "docs/evidence/work-all.md" "README.md work-all evidence link"
check_fixed_string "$README_EN" "docs/distribution-scope.md" "README.md distribution scope link"
check_fixed_string "$README_EN" "5 verb skills" "README.md 5 verb skills message"
check_fixed_string "$README_EN" "TypeScript guardrail engine" "README.md TypeScript guardrail engine message"
check_absent_string "$README_EN" "Production-ready code." "README.md stale production-ready wording"

check_fixed_string "$README_ZH" "docs/CLAUDE_CODE_COMPATIBILITY.md" "README_zh.md compatibility doc link"
check_fixed_string "$README_ZH" "docs/CURSOR_INTEGRATION.md" "README_zh.md cursor doc link"
check_fixed_string "$README_ZH" "docs/evidence/work-all.md" "README_zh.md work-all evidence link"
check_fixed_string "$README_ZH" "docs/distribution-scope.md" "README_zh.md distribution scope link"
check_fixed_string "$README_ZH" "5 动词工作流" "README_zh.md 5 动词工作流 message"
check_fixed_string "$README_ZH" "TypeScript guardrail engine" "README_zh.md TypeScript guardrail engine message"
check_absent_string "$README_ZH" "$README_JA_STALE_PRODUCTION" "README_zh.md stale Japanese wording"

check_fixed_string "$SCOPE_DOC" '| `commands/` | Compatibility-retained |' "distribution-scope commands classification"
check_fixed_string "$SCOPE_DOC" '| `mcp-server/` | Development-only and distribution-excluded |' "distribution-scope mcp-server classification"
check_fixed_string "$RUBRIC_DOC" "| Static evidence |" "benchmark-rubric static evidence"
check_fixed_string "$RUBRIC_DOC" "| Executed evidence |" "benchmark-rubric executed evidence"
check_fixed_string "$POSITIONING_DOC" "runtime enforcement" "positioning-notes runtime enforcement"

if [ $README_ISSUES -eq 0 ]; then
  echo "  ✅ README claim drift 检查通过"
else
  ERRORS=$((ERRORS + README_ISSUES))
fi

# ================================
# 结果摘要
# ================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $ERRORS -eq 0 ]; then
  echo "✅ 所有检查均已通过"
  exit 0
else
  echo "❌ 发现 $ERRORS 个问题"
  exit 1
fi
