#!/bin/bash
# 面向 VibeCoder 的插件验证测试
# 这个脚本用于验证 claude-code-harness 的结构是否正确

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo "Claude harness - 插件验证测试"
echo "=========================================="
echo ""

# 颜色输出
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

# 记录测试结果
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

json_is_valid() {
    local file="$1"
    python3 - <<'PY' "$file" >/dev/null 2>&1
import json, sys
path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    json.load(f)
PY
}

json_has_key() {
    local file="$1"
    local key="$2"
    python3 - <<'PY' "$file" "$key" >/dev/null 2>&1
import json, sys
path, key = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8") as f:
    data = json.load(f)
if key not in data:
    raise SystemExit(1)
PY
}

has_frontmatter_description() {
    local file="$1"
    # 检查是否存在 frontmatter，且其中包含 description:
    awk '
      NR==1 { if ($0 != "---") exit 1 }
      NR>1 && $0=="---" { exit 2 }  # end of frontmatter without description
      NR>1 && $0 ~ /^description:/ { exit 0 }
      NR>50 { exit 1 }              # safety
    ' "$file"
}

echo "1. 插件结构验证"
echo "----------------------------------------"

# 检查 plugin.json 是否存在
if [ -f "$PLUGIN_ROOT/.claude-plugin/plugin.json" ]; then
    pass_test "plugin.json 存在"
else
    fail_test "未找到 plugin.json"
    exit 1
fi

# 检查 plugin.json 是否合法
if json_is_valid "$PLUGIN_ROOT/.claude-plugin/plugin.json"; then
    pass_test "plugin.json 是合法 JSON"
else
    fail_test "plugin.json 不是合法 JSON"
    exit 1
fi

# 检查必需字段
REQUIRED_FIELDS=("name" "version" "description" "author")
for field in "${REQUIRED_FIELDS[@]}"; do
    if json_has_key "$PLUGIN_ROOT/.claude-plugin/plugin.json" "$field"; then
        pass_test "plugin.json 包含 $field 字段"
    else
        fail_test "plugin.json 缺少 $field 字段"
    fi
done

echo ""
echo "2. 命令验证（兼容旧结构）"
echo "----------------------------------------"

# 自 v2.17.0 起：命令已迁移到 Skills
# 仅在 commands/ 目录存在时才验证（为兼容旧结构）
if [ -d "$PLUGIN_ROOT/commands" ]; then
    CMD_COUNT=$(find "$PLUGIN_ROOT/commands" -name "*.md" -type f | wc -l | tr -d ' ')
    pass_test "commands/ 中存在 ${CMD_COUNT} 个命令文件（兼容保留）"

    # 显示子目录结构
    for subdir in "$PLUGIN_ROOT/commands"/*/; do
        if [ -d "$subdir" ]; then
            subdir_name=$(basename "$subdir")
            subdir_count=$(find "$subdir" -name "*.md" -type f | wc -l | tr -d ' ')
            if [ "$subdir_count" -gt 0 ]; then
                pass_test "  └─ ${subdir_name}/ 中有 ${subdir_count} 个命令"
            else
                warn_test "  └─ ${subdir_name}/ 为空（没有命令文件）"
            fi
        fi
    done

    # 检查 frontmatter 中是否存在 description（提升 SlashCommand / /help 可发现性）
    MISSING_DESC=0
    while IFS= read -r cmd_file; do
        if has_frontmatter_description "$cmd_file"; then
            pass_test "frontmatter description: $(basename "$cmd_file")"
        else
            warn_test "未找到 frontmatter description: $(basename "$cmd_file")"
            MISSING_DESC=$((MISSING_DESC + 1))
        fi
    done < <(find "$PLUGIN_ROOT/commands" -name "*.md" -type f | sort)
else
    # 自 v2.17.0 起已迁移到 Skills，因此 commands/ 非必需
    pass_test "commands/ 已迁移到 Skills（v2.17.0+）"
fi

echo ""
echo "3. 技能验证"
echo "----------------------------------------"

# 检查技能目录是否存在
if [ -d "$PLUGIN_ROOT/skills" ]; then
    SKILL_COUNT=$(find "$PLUGIN_ROOT/skills" -name "SKILL.md" | wc -l)
    pass_test "已定义 $SKILL_COUNT 个技能"
    
    # 检查技能 frontmatter（抽样）
    SKILLS_WITH_DESCRIPTION=0
    SKILLS_WITH_ALLOWED_TOOLS=0
    
    find "$PLUGIN_ROOT/skills" -name "SKILL.md" | while read -r skill_file; do
        if grep -q "^description:" "$skill_file"; then
            ((SKILLS_WITH_DESCRIPTION++))
        fi
        if grep -q "^allowed-tools:" "$skill_file"; then
            ((SKILLS_WITH_ALLOWED_TOOLS++))
        fi
    done
    
    if [ $SKILL_COUNT -gt 0 ]; then
        pass_test "技能文件已正确放置"
    fi
else
    warn_test "未找到 skills 目录"
fi

echo ""
echo "4. Agent 验证"
echo "----------------------------------------"

if [ -d "$PLUGIN_ROOT/agents" ]; then
    AGENT_COUNT=$(find "$PLUGIN_ROOT/agents" -name "*.md" | wc -l)
    if [ $AGENT_COUNT -gt 0 ]; then
        pass_test "已定义 $AGENT_COUNT 个 agent"
    else
        warn_test "未定义任何 agent"
    fi
else
    warn_test "未找到 agents 目录"
fi

echo ""
echo "5. Hooks 验证"
echo "----------------------------------------"

if [ -f "$PLUGIN_ROOT/hooks/hooks.json" ]; then
    if json_is_valid "$PLUGIN_ROOT/hooks/hooks.json"; then
        pass_test "hooks.json 是合法 JSON"
        pass_test "hooks.json 可正常读取"
    else
        fail_test "hooks.json 不是合法 JSON"
    fi
else
    warn_test "未找到 hooks.json"
fi

POST_TOOL_FAILURE="$PLUGIN_ROOT/scripts/hook-handlers/post-tool-failure.sh"
if [ -f "$POST_TOOL_FAILURE" ]; then
    tmp_dir="$(mktemp -d)"
    target_file="$tmp_dir/target.txt"
    mkdir -p "$tmp_dir/.claude/state"
    printf 'SAFE\n' > "$target_file"
    ln -s "$target_file" "$tmp_dir/.claude/state/tool-failure-counter.txt"

    hook_output="$(printf '{"tool_name":"Bash","error":"boom"}' | PROJECT_ROOT="$tmp_dir" bash "$POST_TOOL_FAILURE" 2>/dev/null || true)"
    target_after="$(cat "$target_file" 2>/dev/null || true)"

    if [ "$hook_output" = "{}" ] && [ "$target_after" = "SAFE" ]; then
        pass_test "post-tool-failure.sh 不会覆盖 symlink state file"
    else
        fail_test "post-tool-failure.sh 的 symlink 防护不足"
    fi

    rm -rf "$tmp_dir"
fi

MEMORY_WRAPPERS=(
    "$PLUGIN_ROOT/scripts/lib/harness-mem-bridge.sh"
    "$PLUGIN_ROOT/scripts/hook-handlers/memory-bridge.sh"
    "$PLUGIN_ROOT/scripts/hook-handlers/memory-session-start.sh"
    "$PLUGIN_ROOT/scripts/hook-handlers/memory-user-prompt.sh"
    "$PLUGIN_ROOT/scripts/hook-handlers/memory-post-tool-use.sh"
    "$PLUGIN_ROOT/scripts/hook-handlers/memory-stop.sh"
    "$PLUGIN_ROOT/scripts/hook-handlers/memory-codex-notify.sh"
)
for wrapper in "${MEMORY_WRAPPERS[@]}"; do
    if [ -f "$wrapper" ]; then
        pass_test "memory wrapper 存在: $(basename "$wrapper")"
    else
        fail_test "未找到 memory wrapper: $wrapper"
    fi
done

if bash "$PLUGIN_ROOT/tests/test-memory-hook-wiring.sh" >/dev/null 2>&1; then
    pass_test "memory hook wiring 有效"
else
    fail_test "memory hook wiring 一致性已损坏"
fi

if bash "$PLUGIN_ROOT/tests/test-sync-plugin-cache.sh" >/dev/null 2>&1; then
    pass_test "sync-plugin-cache 可以把 memory wrapper 同步到分发缓存"
else
    fail_test "sync-plugin-cache 无法把 memory wrapper 同步到分发缓存"
fi

if bash "$PLUGIN_ROOT/tests/test-runtime-reactive-hooks.sh" >/dev/null 2>&1; then
    pass_test "reactive hook runtime（TaskCreated/FileChanged/CwdChanged）工作正常"
else
    fail_test "reactive hook runtime（TaskCreated/FileChanged/CwdChanged）存在问题"
fi

if bash "$PLUGIN_ROOT/tests/test-claude-upstream-integration.sh" >/dev/null 2>&1; then
    pass_test "Claude Code 2.1.80-2.1.86 的集成点已正确接线"
else
    fail_test "Claude Code 2.1.80-2.1.86 的集成点存在缺失"
fi

echo ""
echo "6. 脚本验证"
echo "----------------------------------------"

if [ -d "$PLUGIN_ROOT/scripts" ]; then
    SCRIPT_COUNT=$(find "$PLUGIN_ROOT/scripts" -name "*.sh" -type f | wc -l)
    if [ $SCRIPT_COUNT -gt 0 ]; then
        pass_test "存在 $SCRIPT_COUNT 个脚本"
        
        # 检查执行权限（GNU/BSD 通用：使用 -perm -111）
        EXECUTABLE_COUNT=$(find "$PLUGIN_ROOT/scripts" -name "*.sh" -type f -perm -111 | wc -l | tr -d ' ')
        if [ $EXECUTABLE_COUNT -eq $SCRIPT_COUNT ]; then
            pass_test "所有脚本都具有执行权限"
        else
            warn_test "部分脚本缺少执行权限 ($EXECUTABLE_COUNT/$SCRIPT_COUNT)"
        fi
    else
        warn_test "未找到脚本"
    fi
else
    warn_test "未找到 scripts 目录"
fi

echo ""
echo "7. 文档验证"
echo "----------------------------------------"

if [ -f "$PLUGIN_ROOT/README.md" ]; then
    README_SIZE=$(wc -c < "$PLUGIN_ROOT/README.md")
    if [ $README_SIZE -gt 1000 ]; then
        pass_test "README.md 存在 (${README_SIZE} bytes)"
    else
        warn_test "README.md 过于简短 (${README_SIZE} bytes)"
    fi
else
    fail_test "未找到 README.md"
fi

if [ -f "$PLUGIN_ROOT/IMPLEMENTATION_GUIDE.md" ]; then
    pass_test "IMPLEMENTATION_GUIDE.md 存在"
else
    warn_test "未找到 IMPLEMENTATION_GUIDE.md（推荐补充）"
fi

echo ""
echo "7. Claude Code 插件验证（v2.1.77+）"
echo "----------------------------------------"

# 仅在 claude 命令可用时执行
if command -v claude > /dev/null 2>&1; then
    # 检查子命令是否存在（v2.1.77 之前没有 plugin validate）
    if claude plugin validate --help > /dev/null 2>&1; then
        if claude plugin validate "$PLUGIN_ROOT/.claude-plugin/plugin.json" > /dev/null 2>&1; then
            pass_test "claude plugin validate 通过"
        else
            fail_test "claude plugin validate 检测到错误（需要 CC v2.1.77+）"
        fi
    else
        warn_test "当前不支持 claude plugin validate（建议升级到 CC v2.1.77+）"
    fi
else
    warn_test "未安装 claude 命令（已跳过 claude plugin validate）"
fi

echo ""
echo "8. Hardening parity 验证"
echo "----------------------------------------"

HARDENING_DOC="$PLUGIN_ROOT/docs/hardening-parity.md"
HARDENING_CONTRACT="$PLUGIN_ROOT/scripts/lib/codex-hardening-contract.txt"
if [ -f "$HARDENING_DOC" ]; then
    pass_test "hardening parity 文档存在"
else
    fail_test "未找到 docs/hardening-parity.md"
fi

if [ -f "$HARDENING_CONTRACT" ] && grep -q "HARNESS_HARDENING_CONTRACT_V1" "$HARDENING_CONTRACT"; then
    pass_test "Codex hardening contract 模板存在"
else
    fail_test "未找到 scripts/lib/codex-hardening-contract.txt"
fi

if grep -q "docs/hardening-parity.md" "$PLUGIN_ROOT/README.md"; then
    pass_test "README.md 已链接到 hardening parity 文档"
else
    fail_test "README.md 中缺少 hardening parity 文档链接"
fi

RULES_FILE="$PLUGIN_ROOT/core/src/guardrails/rules.ts"
RULE_IDS=(
    "R10:no-git-bypass-flags"
    "R11:no-reset-hard-protected-branch"
    "R12:warn-direct-push-protected-branch"
    "R13:warn-protected-review-paths"
)
for rule_id in "${RULE_IDS[@]}"; do
    if grep -q "$rule_id" "$RULES_FILE"; then
        pass_test "guardrail rule: $rule_id"
    else
        fail_test "未找到 guardrail rule: $rule_id"
    fi
done

CODEX_WRAPPER="$PLUGIN_ROOT/scripts/codex/codex-exec-wrapper.sh"
if grep -q "codex-hardening-contract.txt" "$CODEX_WRAPPER"; then
    pass_test "Codex wrapper 已引用 hardening contract 模板"
else
    fail_test "Codex wrapper 未引用 hardening contract 模板"
fi

CODEX_ENGINE="$PLUGIN_ROOT/scripts/codex-worker-engine.sh"
if grep -q "codex-hardening-contract.txt" "$CODEX_ENGINE"; then
    pass_test "Codex worker engine 已引用 hardening contract 模板"
else
    fail_test "Codex worker engine 未引用 hardening contract 模板"
fi

CODEX_GATE="$PLUGIN_ROOT/scripts/codex-worker-quality-gate.sh"
if grep -q "gate_hardening()" "$CODEX_GATE" && grep -q '"hardening"' "$CODEX_GATE"; then
    pass_test "Codex quality gate 包含 hardening parity 检查"
else
    fail_test "Codex quality gate 缺少 hardening parity 检查"
fi

echo ""
echo "=========================================="
echo "测试结果汇总"
echo "=========================================="
echo -e "${GREEN}通过:${NC} $PASS_COUNT"
echo -e "${YELLOW}警告:${NC} $WARN_COUNT"
echo -e "${RED}失败:${NC} $FAIL_COUNT"
echo ""

if [ $FAIL_COUNT -eq 0 ]; then
    echo -e "${GREEN}✓ 所有测试均已通过！${NC}"
    exit 0
else
    echo -e "${RED}✗ 有 $FAIL_COUNT 项测试失败${NC}"
    exit 1
fi
