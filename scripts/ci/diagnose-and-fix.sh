#!/bin/bash
# diagnose-and-fix.sh
# 用于诊断 CI 错误，并给出修复建议或执行自动修复的脚本
#
# Usage:
#   ./scripts/ci/diagnose-and-fix.sh          # 仅诊断
#   ./scripts/ci/diagnose-and-fix.sh --fix    # 连自动修复一起执行
#
# 这个脚本会在 CI 失败时由 Claude 调用，用于获得修复建议。

set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$PLUGIN_ROOT"

AUTO_FIX=false
if [ "$1" = "--fix" ]; then
  AUTO_FIX=true
fi

ISSUES_FOUND=0
FIXES_APPLIED=0

echo "🔧 CI 诊断与修复工具"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ================================
# 1. 检查版本同步
# ================================
check_version_sync() {
  echo "📋 [1/5] 检查版本同步..."

  local file_version=$(cat VERSION 2>/dev/null | tr -d '[:space:]')
  local json_version=$(grep '"version"' .claude-plugin/plugin.json | head -1 | sed 's/.*: *"\([^"]*\)".*/\1/')

  if [ "$file_version" != "$json_version" ]; then
    echo "  ❌ VERSION ($file_version) 与 plugin.json ($json_version) 不一致"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))

    if [ "$AUTO_FIX" = true ]; then
      echo "  🔧 修复中：把 plugin.json 更新为 $file_version ..."
      sed -i.bak "s/\"version\": \"$json_version\"/\"version\": \"$file_version\"/" .claude-plugin/plugin.json
      rm -f .claude-plugin/plugin.json.bak
      FIXES_APPLIED=$((FIXES_APPLIED + 1))
      echo "  ✅ 修复完成"
    else
      echo "  💡 修复建议：把 plugin.json 的 version 改成 \"$file_version\""
    fi
  else
    echo "  ✅ 已同步 (v$file_version)"
  fi
}

# ================================
# 2. 检查 checklist 同步
# ================================
check_checklist_sync() {
  echo ""
  echo "📋 [2/5] 检查 checklist 同步..."

  if ./scripts/ci/check-checklist-sync.sh >/dev/null 2>&1; then
    echo "  ✅ 已同步"
  else
    echo "  ❌ 脚本与命令文档中的 checklist 不一致"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))

    echo "  💡 修复建议："
    echo "     1. 检查 scripts/*.sh 中的 check_file/check_dir"
    echo "     2. 手动更新 commands/*.md 中的 checklist"
    echo "     （不支持自动修复，需要人工确认）"
  fi
}

# ================================
# 3. 检查模板是否存在
# ================================
check_templates() {
  echo ""
  echo "📋 [3/5] 检查模板是否存在..."

  local missing=()
  local templates=(
    "templates/AGENTS.md.template"
    "templates/CLAUDE.md.template"
    "templates/Plans.md.template"
    "templates/.claude-code-harness-version.template"
    "templates/cursor/commands/start-session.md"
    "templates/cursor/commands/handoff-to-claude.md"
    "templates/cursor/commands/review-cc-work.md"
    "templates/rules/workflow.md.template"
    "templates/rules/coding-standards.md.template"
  )

  for t in "${templates[@]}"; do
    if [ ! -f "$t" ]; then
      missing+=("$t")
    fi
  done

  if [ ${#missing[@]} -eq 0 ]; then
    echo "  ✅ 全部模板都存在"
  else
    echo "  ❌ 缺失的模板："
    for m in "${missing[@]}"; do
      echo "     - $m"
    done
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
    echo "  💡 修复建议：创建缺失文件"
  fi
}

# ================================
# 4. 检查 Hooks 一致性
# ================================
check_hooks() {
  echo ""
  echo "📋 [4/5] 检查 Hooks 一致性..."

  if ! jq empty hooks/hooks.json 2>/dev/null; then
    echo "  ❌ hooks.json 不是合法 JSON"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
    echo "  💡 修复建议：检查 hooks/hooks.json 的 JSON 语法"
    return
  fi

  local missing_scripts=()
  local script_refs=$(grep -oE 'scripts/[a-zA-Z0-9_.-]+' hooks/hooks.json 2>/dev/null || true)

  for ref in $script_refs; do
    if [ ! -f "$ref" ]; then
      missing_scripts+=("$ref")
    fi
  done

  if [ ${#missing_scripts[@]} -eq 0 ]; then
    echo "  ✅ Hooks 配置正常"
  else
    echo "  ❌ 缺失被引用的脚本："
    for s in "${missing_scripts[@]}"; do
      echo "     - $s"
    done
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
    echo "  💡 修复建议：补齐脚本，或从 hooks.json 中移除对应引用"
  fi
}

# ================================
# 5. 检查 release metadata
# ================================
check_version_bump() {
  echo ""
  echo "📋 [5/5] 检查 release metadata..."

  local check_log
  check_log="$(mktemp)"

  if bash ./scripts/ci/check-version-bump.sh >"$check_log" 2>&1; then
    sed 's/^/  /' "$check_log"
    rm -f "$check_log"
    return
  fi

  sed 's/^/  /' "$check_log"
  rm -f "$check_log"

  if [ "$AUTO_FIX" = true ] && ! bash ./scripts/sync-version.sh check >/dev/null 2>&1; then
    echo "  🔧 修复中：将 plugin.json 同步到 VERSION ..."
    bash ./scripts/sync-version.sh sync
    FIXES_APPLIED=$((FIXES_APPLIED + 1))

    if bash ./scripts/ci/check-version-bump.sh >/dev/null 2>&1; then
      echo "  ✅ 通过同步 plugin.json 恢复了 release metadata 一致性"
      return
    fi
  fi

  ISSUES_FOUND=$((ISSUES_FOUND + 1))
  echo "  💡 修复原则："
  echo "     - 普通 PR 不应修改 VERSION"
  echo "     - 只有在 release 时，才同步更新 VERSION / plugin.json / CHANGELOG release entry"
}

# ================================
# 主执行流程
# ================================

check_version_sync
check_checklist_sync
check_templates
check_hooks
check_version_bump

# ================================
# 结果汇总
# ================================

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $ISSUES_FOUND -eq 0 ]; then
  echo "✅ 未发现问题"
  exit 0
fi

echo "📊 结果汇总："
echo "  - 检测到的问题数：$ISSUES_FOUND"

if [ "$AUTO_FIX" = true ]; then
  echo "  - 自動修正: $FIXES_APPLIED 個"
  if [ $FIXES_APPLIED -gt 0 ]; then
    echo ""
    echo "💡 下一步："
    echo "  1. 检查修复内容：git diff"
    echo "  2. 更新 CHANGELOG.md"
    echo "  3. 提交并推送"
  fi
else
  echo ""
  echo "💡 如果要执行自动修复："
  echo "  ./scripts/ci/diagnose-and-fix.sh --fix"
fi

exit 1
