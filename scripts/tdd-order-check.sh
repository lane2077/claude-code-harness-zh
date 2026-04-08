#!/bin/bash
# tdd-order-check.sh
# TDD 默认启用。该脚本会发出“优先写测试”的提醒（不阻断）
#
# 用途: 在 PostToolUse 的 Write|Edit 之后执行
# 行为:
#   - 当 Plans.md 中存在 cc:WIP 任务时（TDD 默认启用）
#   - 但若对应 WIP 任务带有 [skip:tdd] marker，则跳过
#   - 且修改的是源文件（*.ts, *.tsx, *.js, *.jsx）
#   - 同时对应测试文件（*.test.*, *.spec.*）尚未被编辑
#   → 输出警告消息（不阻断）

set -euo pipefail

# 获取被编辑的文件信息
TOOL_INPUT="${TOOL_INPUT:-}"
FILE_PATH=""

# 从 TOOL_INPUT 中提取 file_path（兼容 macOS/Linux）
if [[ -n "$TOOL_INPUT" ]]; then
    # 如果可用，就优先使用 jq（最安全）
    if command -v jq &>/dev/null; then
        FILE_PATH=$(echo "$TOOL_INPUT" | jq -r '.file_path // empty' 2>/dev/null || true)
    else
        # 回退：用 sed 提取（兼容 POSIX）
        FILE_PATH=$(echo "$TOOL_INPUT" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' 2>/dev/null || true)
    fi
fi

# 如果没有文件路径则退出
if [[ -z "$FILE_PATH" ]]; then
    exit 0
fi

# 检查是否为测试文件
is_test_file() {
    local file="$1"
    [[ "$file" =~ \.(test|spec)\.(ts|tsx|js|jsx)$ ]] || \
    [[ "$file" =~ __tests__/ ]] || \
    [[ "$file" =~ /tests?/ ]]
}

# 检查是否为源文件（排除测试文件）
is_source_file() {
    local file="$1"
    [[ "$file" =~ \.(ts|tsx|js|jsx)$ ]] && ! is_test_file "$file"
}

# 检查是否存在活跃的 WIP 任务
has_active_wip_task() {
    if [[ -f "Plans.md" ]]; then
        grep -q 'cc:WIP' Plans.md 2>/dev/null
        return $?
    fi
    return 1
}

# 检查 WIP 任务上是否有 [skip:tdd] marker
is_tdd_skipped() {
    if [[ -f "Plans.md" ]]; then
        grep -q '\[skip:tdd\].*cc:WIP\|cc:WIP.*\[skip:tdd\]' Plans.md 2>/dev/null
        return $?
    fi
    return 1
}

# 检查本会话中是否已经编辑过测试文件（简化版）
test_edited_this_session() {
    # 若存在 .claude/state/session-changes.json，则读取检查
    local state_file=".claude/state/session-changes.json"
    if [[ -f "$state_file" ]]; then
        grep -q '\.test\.\|\.spec\.\|__tests__' "$state_file" 2>/dev/null
        return $?
    fi
    return 1
}

# 主流程
main() {
    # 不是源文件就跳过
    if ! is_source_file "$FILE_PATH"; then
        exit 0
    fi

    # 如果本身就是测试文件，则跳过
    if is_test_file "$FILE_PATH"; then
        exit 0
    fi

    # 如果没有 WIP 任务，则跳过
    if ! has_active_wip_task; then
        exit 0
    fi

    # 如果有 [skip:tdd] marker，则跳过
    if is_tdd_skipped; then
        exit 0
    fi

    # 如果测试文件已经被编辑过，则跳过
    if test_edited_this_session; then
        exit 0
    fi

    # 输出警告（不阻断）
    cat << 'EOF'
{
  "decision": "approve",
  "reason": "TDD reminder",
  "systemMessage": "💡 TDD 默认启用。建议先写测试，再实现功能。\n\n当前你已经修改了源文件，但对应的测试文件还没有编辑。\n\n建议：先创建测试文件（*.test.ts, *.spec.ts），再实现本体逻辑。\n\n如果要跳过，请在 Plans.md 对应任务上加 [skip:tdd] marker。\n\n这只是警告，不会阻断。"
}
EOF
}

main
