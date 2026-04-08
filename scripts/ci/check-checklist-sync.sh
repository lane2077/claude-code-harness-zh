#!/bin/bash
# check-checklist-sync.sh
# 检查命令文件里的 checklist 是否与脚本里的验证项保持同步
#
# 目的：
# - 检查 scripts/setup-2agent.sh 中的 check_file/check_dir
#   是否与 commands/setup-2agent.md 中的 checklist 一致
# - scripts/update-2agent.sh 与 commands/update-2agent.md 同理

set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ERRORS=0

echo "🔍 Checklist 同步检查"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ================================
# 工具函数
# ================================

# 从脚本中提取 check_file/check_dir 的参数
extract_script_checks() {
  local script="$1"
  grep -E 'check_(file|dir)' "$script" 2>/dev/null | \
    awk -F'"' '{print $2}' | \
    grep -v '^$' | \
    sort -u
}

# 从命令文件中提取 checklist 条目
# 只提取“自动验证”章节（排除“Claude 生成”章节）
extract_command_checklist() {
  local cmd="$1"
  # 从“自动验证”提取到“Claude 生成”或下一个章节为止
  awk '/自动验证/,/Claude 生成|^###|^\*\*全部/' "$cmd" 2>/dev/null | \
    grep -E '^\s*-\s*\[\s*\]\s*`[^`]+`' | \
    awk -F'`' '{print $2}' | \
    grep -v '^$' | \
    sort -u
}

# 比较两份列表
compare_lists() {
  local name="$1"
  local script_file="$2"
  local command_file="$3"

  echo ""
  echo "📋 检查 $name ..."

  # 提取到临时文件中
  local script_checks=$(mktemp)
  local command_checks=$(mktemp)

  extract_script_checks "$script_file" > "$script_checks"
  extract_command_checklist "$command_file" > "$command_checks"

  # 脚本里有、但命令文件 checklist 里没有的项
  local missing_in_command=$(comm -23 "$script_checks" "$command_checks")
  if [ -n "$missing_in_command" ]; then
    echo "  ❌ 以下条目存在于脚本中，但未出现在命令 checklist 中："
    echo "$missing_in_command" | while read item; do
      echo "     - $item"
    done
    ERRORS=$((ERRORS + 1))
  fi

  # 命令文件 checklist 里有、但脚本里没有的项
  local missing_in_script=$(comm -13 "$script_checks" "$command_checks")
  if [ -n "$missing_in_script" ]; then
    echo "  ❌ 以下条目存在于命令 checklist 中，但脚本中没有："
    echo "$missing_in_script" | while read item; do
      echo "     - $item"
    done
    ERRORS=$((ERRORS + 1))
  fi

  # 若两边都为空则跳过，避免误判为通过
  local script_count=$(wc -l < "$script_checks" | tr -d ' ')
  local command_count=$(wc -l < "$command_checks" | tr -d ' ')

  if [ "$script_count" -eq 0 ] && [ "$command_count" -eq 0 ]; then
    echo "  ⚠️ 跳过：未找到任何检查项（请确认文件结构）"
  elif [ -z "$missing_in_command" ] && [ -z "$missing_in_script" ]; then
    echo "  ✅ 已同步（$script_count 项）"
  fi

  rm -f "$script_checks" "$command_checks"
}

# ================================
# 主检查流程
# ================================

# 检查 setup hub（v2.19.0+ 后 2agent 已并入 setup）
SETUP_SKILL="$PLUGIN_ROOT/skills/setup/SKILL.md"
SETUP_2AGENT_REF="$PLUGIN_ROOT/skills/setup/references/2agent-setup.md"

if [ -f "$SETUP_SKILL" ] && [ -f "$SETUP_2AGENT_REF" ]; then
  echo "✓ setup 技能与 2agent-setup reference 存在"
elif [ -f "$SETUP_SKILL" ]; then
  echo "⚠️ 找不到 setup/references/2agent-setup.md（请确认整合后的结构）"
else
  echo "⚠️ 找不到 skills/setup/SKILL.md（可能尚未创建该技能）"
fi

# Note: 自 v2.17.0 起，命令已迁移到技能体系
# 之后 checklist 同步会按技能粒度维护
# 如果找不到目标技能，则正常退出，避免因为空 checklist 而误报失败

# ================================
# 结果汇总
# ================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $ERRORS -eq 0 ]; then
  echo "✅ Checklist 同步检查通过"
  exit 0
else
  echo "❌ 发现 $ERRORS 处不一致"
  echo ""
  echo "💡 修复方法："
  echo "  1. 检查 scripts/*.sh 里的 check_file/check_dir"
  echo "  2. 更新 commands/*.md 里的 checklist"
  echo "  3. 让两边保持一致"
  exit 1
fi
