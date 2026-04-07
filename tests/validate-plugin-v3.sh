#!/bin/bash
# validate-plugin-v3.sh
# Harness v3 插件结构验证器
#
# Usage: ./tests/validate-plugin-v3.sh
# Exit codes:
#   0 - All checks passed
#   1 - Failures found

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "Claude Harness v3 — 插件验证测试"
echo "=========================================="
echo ""

# 颜色输出
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

pass_test() { echo -e "${GREEN}✓${NC} $1"; PASS_COUNT=$((PASS_COUNT + 1)); }
fail_test() { echo -e "${RED}✗${NC} $1"; FAIL_COUNT=$((FAIL_COUNT + 1)); }
warn_test() { echo -e "${YELLOW}⚠${NC} $1"; WARN_COUNT=$((WARN_COUNT + 1)); }

# ============================================================
# [1] v3 核心结构检查
# ============================================================
echo "📁 [1/6] v3 核心结构检查..."

V3_REQUIRED_FILES=(
  "core/package.json"
  "core/tsconfig.json"
  "core/src/index.ts"
  "core/src/types.ts"
  "core/src/guardrails/rules.ts"
  "core/src/guardrails/pre-tool.ts"
  "core/src/guardrails/post-tool.ts"
  "core/src/guardrails/permission.ts"
  "core/src/guardrails/tampering.ts"
  "core/src/engine/lifecycle.ts"
)

for f in "${V3_REQUIRED_FILES[@]}"; do
  if [ -f "$PLUGIN_ROOT/$f" ]; then
    pass_test "$f"
  else
    fail_test "$f (不存在)"
  fi
done

# ============================================================
# [2] 5 动词技能检查
# ============================================================
echo ""
echo "🎯 [2/6] 5 动词技能检查..."

V3_SKILLS=(harness-plan harness-work harness-review harness-release harness-setup)
AUX_V3_SKILLS=(harness-sync)

for skill in "${V3_SKILLS[@]}"; do
  skill_dir="$PLUGIN_ROOT/skills-v3/$skill"
  skill_md="$skill_dir/SKILL.md"

  if [ ! -d "$skill_dir" ]; then
    fail_test "skills-v3/$skill/ (目录不存在)"
    continue
  fi

  if [ ! -f "$skill_md" ]; then
    fail_test "skills-v3/$skill/SKILL.md (不存在)"
    continue
  fi

  # 检查 frontmatter 中的 name:
  if grep -q "^name: $skill$" "$skill_md"; then
    pass_test "skills-v3/$skill/SKILL.md (name: $skill)"
  else
    fail_test "skills-v3/$skill/SKILL.md (name: 字段不是 '$skill')"
  fi
done

echo ""
echo "🧭 [2.5/6] 辅助 workflow surface 检查..."

for skill in "${AUX_V3_SKILLS[@]}"; do
  skill_dir="$PLUGIN_ROOT/skills-v3/$skill"
  skill_md="$skill_dir/SKILL.md"

  if [ ! -d "$skill_dir" ]; then
    fail_test "skills-v3/$skill/ (目录不存在)"
    continue
  fi

  if [ ! -f "$skill_md" ]; then
    fail_test "skills-v3/$skill/SKILL.md (不存在)"
    continue
  fi

  if grep -q "^name: $skill$" "$skill_md"; then
    pass_test "skills-v3/$skill/SKILL.md (name: $skill)"
  else
    fail_test "skills-v3/$skill/SKILL.md (name: 字段不是 '$skill')"
  fi
done

# ============================================================
# [3] Public mirror bundle 检查
# ============================================================
echo ""
echo "📦 [3/6] Public mirror bundle 检查..."

MIRRORS=(
  "skills"
  "codex/.codex/skills"
  "opencode/skills"
)

for mirror_dir in "${MIRRORS[@]}"; do
  if [ ! -d "$PLUGIN_ROOT/$mirror_dir" ]; then
    warn_test "$mirror_dir (不存在，已跳过)"
    continue
  fi

  for skill in "${V3_SKILLS[@]}"; do
    source_dir="$PLUGIN_ROOT/skills-v3/$skill"
    mirror_path="$PLUGIN_ROOT/$mirror_dir/$skill"

    if [ ! -d "$mirror_path" ]; then
      fail_test "$mirror_dir/$skill (目录不存在)"
      continue
    fi

    if [ -L "$mirror_path" ]; then
      fail_test "$mirror_dir/$skill (仍是 symlink)"
      continue
    fi

    if diff -qr "$source_dir" "$mirror_path" >/dev/null 2>&1; then
      pass_test "$mirror_dir/$skill (与 skills-v3/$skill 同步)"
    else
      fail_test "$mirror_dir/$skill (与 skills-v3/$skill 存在差异)"
    fi
  done

  for skill in "${AUX_V3_SKILLS[@]}"; do
    source_dir="$PLUGIN_ROOT/skills-v3/$skill"
    mirror_path="$PLUGIN_ROOT/$mirror_dir/$skill"

    if [ ! -d "$mirror_path" ]; then
      fail_test "$mirror_dir/$skill (目录不存在)"
      continue
    fi

    if [ -L "$mirror_path" ]; then
      fail_test "$mirror_dir/$skill (仍是 symlink)"
      continue
    fi

    if diff -qr "$source_dir" "$mirror_path" >/dev/null 2>&1; then
      pass_test "$mirror_dir/$skill (与 skills-v3/$skill 同步)"
    else
      fail_test "$mirror_dir/$skill (与 skills-v3/$skill 存在差异)"
    fi
  done
done

# ============================================================
# [4] 3 个 agent 检查
# ============================================================
echo ""
echo "🤖 [4/6] 3 个 agent 检查..."

V3_AGENTS=(worker reviewer scaffolder)

for agent in "${V3_AGENTS[@]}"; do
  agent_file="$PLUGIN_ROOT/agents-v3/$agent.md"
  if [ -f "$agent_file" ]; then
    # 检查 name: 字段
    if grep -q "^name: $agent$" "$agent_file"; then
      pass_test "agents-v3/$agent.md (name: $agent)"
    else
      fail_test "agents-v3/$agent.md (name: 字段不是 '$agent')"
    fi
  else
    fail_test "agents-v3/$agent.md (不存在)"
  fi
done

# team-composition.md
if [ -f "$PLUGIN_ROOT/agents-v3/team-composition.md" ]; then
  pass_test "agents-v3/team-composition.md"
else
  warn_test "agents-v3/team-composition.md (不存在)"
fi

# ============================================================
# [5] TypeScript 类型检查
# ============================================================
echo ""
echo "🔷 [5/6] TypeScript 类型检查..."

CORE_DIR="$PLUGIN_ROOT/core"

if [ ! -d "$CORE_DIR/node_modules" ]; then
  warn_test "core/node_modules 不存在，需要先执行 npm ci（已跳过）"
else
  if cd "$CORE_DIR" && npm run typecheck --silent 2>/dev/null; then
    pass_test "core/ TypeScript 类型检查通过"
  else
    fail_test "core/ TypeScript 类型检查失败"
  fi
  cd "$PLUGIN_ROOT"
fi

# ============================================================
# [6] hooks shim 检查
# ============================================================
echo ""
echo "🪝 [6/6] hooks shim 检查..."

HOOK_FILES=(
  "hooks/pre-tool.sh"
  "hooks/post-tool.sh"
  "hooks/session.sh"
  "hooks/hooks.json"
)

for f in "${HOOK_FILES[@]}"; do
  if [ -f "$PLUGIN_ROOT/$f" ]; then
    pass_test "$f"
  else
    fail_test "$f (不存在)"
  fi
done

for f in \
  "scripts/lib/harness-mem-bridge.sh" \
  "scripts/hook-handlers/memory-bridge.sh" \
  "scripts/hook-handlers/memory-session-start.sh" \
  "scripts/hook-handlers/memory-user-prompt.sh" \
  "scripts/hook-handlers/memory-post-tool-use.sh" \
  "scripts/hook-handlers/memory-stop.sh" \
  "scripts/hook-handlers/memory-codex-notify.sh"
do
  if [ -f "$PLUGIN_ROOT/$f" ]; then
    pass_test "$f"
  else
    fail_test "$f (不存在)"
  fi
done

# ============================================================
# [7] Hardening parity 检查
# ============================================================
echo ""
echo "🛡️ [7/7] Hardening parity 检查..."

if [ -f "$PLUGIN_ROOT/docs/hardening-parity.md" ]; then
  pass_test "docs/hardening-parity.md"
else
  fail_test "docs/hardening-parity.md (不存在)"
fi

if [ -f "$PLUGIN_ROOT/scripts/lib/codex-hardening-contract.txt" ] && grep -q 'HARNESS_HARDENING_CONTRACT_V1' "$PLUGIN_ROOT/scripts/lib/codex-hardening-contract.txt"; then
  pass_test "scripts/lib/codex-hardening-contract.txt"
else
  fail_test "scripts/lib/codex-hardening-contract.txt (不存在)"
fi

if grep -q 'docs/hardening-parity.md' "$PLUGIN_ROOT/README.md"; then
  pass_test "README.md → hardening parity 链接"
else
  fail_test "README.md 中缺少 hardening parity 链接"
fi

for rule_id in \
  "R10:no-git-bypass-flags" \
  "R11:no-reset-hard-protected-branch" \
  "R12:warn-direct-push-protected-branch" \
  "R13:warn-protected-review-paths"
do
  if grep -q "$rule_id" "$PLUGIN_ROOT/core/src/guardrails/rules.ts"; then
    pass_test "core/src/guardrails/rules.ts ($rule_id)"
  else
    fail_test "core/src/guardrails/rules.ts (缺少 $rule_id)"
  fi
done

if grep -q 'codex-hardening-contract.txt' "$PLUGIN_ROOT/scripts/codex/codex-exec-wrapper.sh"; then
  pass_test "codex-exec-wrapper.sh hardening contract template"
else
  fail_test "codex-exec-wrapper.sh 未引用 hardening contract 模板"
fi

if grep -q 'codex-hardening-contract.txt' "$PLUGIN_ROOT/scripts/codex-worker-engine.sh"; then
  pass_test "codex-worker-engine.sh hardening contract template"
else
  fail_test "codex-worker-engine.sh 未引用 hardening contract 模板"
fi

if grep -q 'gate_hardening()' "$PLUGIN_ROOT/scripts/codex-worker-quality-gate.sh"; then
  pass_test "codex-worker-quality-gate.sh hardening gate"
else
  fail_test "codex-worker-quality-gate.sh 中缺少 hardening gate"
fi

# ============================================================
# 汇总
# ============================================================
echo ""
echo "=========================================="
echo "结果汇总"
echo "=========================================="
echo -e "${GREEN}✓ 通過${NC}: $PASS_COUNT"
echo -e "${RED}✗ 失敗${NC}: $FAIL_COUNT"
echo -e "${YELLOW}⚠ 警告${NC}: $WARN_COUNT"
echo ""

if [ "$FAIL_COUNT" -gt 0 ]; then
  echo -e "${RED}❌ 验证失败：存在 $FAIL_COUNT 个错误${NC}"
  exit 1
else
  echo -e "${GREEN}✅ 验证通过${NC}"
  exit 0
fi
