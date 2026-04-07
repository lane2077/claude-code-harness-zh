#!/usr/bin/env bash
#
# codex-worker-engine.sh
# Codex Worker 执行引擎
#
# Usage: ./scripts/codex-worker-engine.sh --task "任务内容" [--worktree PATH] [--dry-run]
#

set -euo pipefail

# 脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 加载公共库
# shellcheck source=lib/codex-worker-common.sh
source "$SCRIPT_DIR/lib/codex-worker-common.sh"

# ============================================
# 本地配置（在 main 中初始化）
# ============================================
MAX_RETRIES=""
APPROVAL_POLICY=""
SANDBOX=""

# 初始化配置（在 check_dependencies 之后调用）
init_config() {
    validate_config || {
        log_error "配置文件无效"
        exit 1
    }
    MAX_RETRIES=$(get_config "max_retries")
    APPROVAL_POLICY=$(get_config "approval_policy")
    SANDBOX=$(get_config "sandbox")
}

# 全局变量
TASK=""
WORKTREE_PATH=""
DRY_RUN=false
PROJECT_ROOT=""
AGENTS_HASH=""
CONTRACT_TEMPLATE="$SCRIPT_DIR/lib/codex-hardening-contract.txt"

# 用法
usage() {
    cat << EOF
Usage: $0 --task "任务内容" [OPTIONS]

Options:
  --task TEXT       要执行的任务内容（必填）
  --worktree PATH   Worktree 路径（省略时为当前目录）
  --dry-run         Dry run（仅显示内容，不实际执行）
  -h, --help        显示帮助

Examples:
  $0 --task "实现登录功能"
  $0 --task "新增 API 端点" --worktree ../worktree-task-1
  $0 --task "修复测试" --dry-run
EOF
}

# 解析参数
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --task)
                if [[ -z "${2:-}" ]]; then
                    log_error "--task 需要提供值"
                    exit 1
                fi
                TASK="$2"
                shift 2
                ;;
            --worktree)
                if [[ -z "${2:-}" ]]; then
                    log_error "--worktree 需要提供值"
                    exit 1
                fi
                WORKTREE_PATH="$2"
                shift 2
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done

    if [[ -z "$TASK" ]]; then
        log_error "--task 为必填项"
        usage
        exit 1
    fi
}

# 检测项目根目录
detect_project_root() {
    if [[ -n "$WORKTREE_PATH" ]]; then
        # Security: 校验 worktree 路径（允许在 repo 外，但必须确认属于同一仓库的 worktree）
        if ! validate_worktree_path "$WORKTREE_PATH"; then
            log_error "无效的 worktree 路径: $WORKTREE_PATH"
            exit 1
        fi
        PROJECT_ROOT="$WORKTREE_PATH"
    else
        PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
    fi
    log_info "项目根目录: $PROJECT_ROOT"
}

# 计算 AGENTS.md 哈希
compute_agents_hash() {
    local agents_file="$PROJECT_ROOT/AGENTS.md"

    if [[ ! -f "$agents_file" ]]; then
        log_error "找不到 AGENTS.md: $agents_file"
        log_error "AGENTS.md 是必需文件，已中止 Worker 执行。"
        exit 1
    fi

    # 去除 BOM、统一 LF、取 SHA256 前 8 位（兼容跨平台）
    AGENTS_HASH=$(calculate_file_hash "$agents_file" 8)
    log_info "AGENTS.md 哈希: $AGENTS_HASH"
}

# 拼接 Rules（为保证确定性，按文件名排序）
collect_rules() {
    local rules_dir="$PROJECT_ROOT/.claude/rules"
    local rules_content=""
    local rules_hash=""

    if [[ -d "$rules_dir" ]]; then
        # Quality: 为保证确定性，按文件名排序后再拼接
        local rule_files
        rule_files=$(find "$rules_dir" -name "*.md" -type f 2>/dev/null | sort)

        if [[ -n "$rule_files" ]]; then
            while IFS= read -r rule_file; do
                if [[ -f "$rule_file" ]]; then
                    rules_content+="# $(basename "$rule_file")"$'\n'
                    rules_content+="$(cat "$rule_file")"$'\n\n'
                fi
            done <<< "$rule_files"

            # 输出拼接结果的哈希（便于调试）
            rules_hash=$(calculate_sha256 "$rules_content" 8 2>/dev/null || echo "unknown")
            log_info "已收集 Rules 文件: $(echo "$rule_files" | wc -l | tr -d ' ') 个 (hash: $rules_hash)"
        fi
    else
        log_warn "找不到 Rules 目录: $rules_dir"
    fi

    echo "$rules_content"
}

generate_hardening_contract() {
    if [[ ! -f "$CONTRACT_TEMPLATE" ]]; then
        log_error "找不到 hardening contract 模板: $CONTRACT_TEMPLATE"
        exit 1
    fi
    cat "$CONTRACT_TEMPLATE"
}

prepend_hardening_contract() {
    local body="$1"
    printf '%s\n\n---\n\n%s\n' "$(generate_hardening_contract)" "$body"
}

# 生成 base-instructions
generate_base_instructions() {
    local rules_content
    rules_content=$(collect_rules)

    local body
    body=$(cat << EOF
# Codex Worker Instructions

## Rules（项目专用规则）

$rules_content

## AGENTS.md 强制读取要求

请先读取 AGENTS.md，并按以下格式输出证据:

\`\`\`
AGENTS_SUMMARY: <1行要約> | HASH:<SHA256先頭8文字>
\`\`\`

在输出证据之前，不要开始工作。
证据中的哈希必须根据 AGENTS.md 的实际内容计算。

EOF
)
    prepend_hardening_contract "$body"
}

# 生成 prompt
generate_prompt() {
    local body
    body=$(cat << EOF
$TASK

---

重要：开始工作前，请先按以下格式输出 AGENTS.md 的证据:

AGENTS_SUMMARY: <AGENTS.md 的一行摘要> | HASH:<SHA256前8位>

如果没有这条证据，本次工作将被视为无效。
EOF
)
    prepend_hardening_contract "$body"
}

# 证据校验（设计为从 Claude Code 内调用，本脚本内不直接使用）
# 实际校验由 codex-worker-quality-gate.sh 的 gate_evidence() 负责
verify_agents_summary() {
    local output="$1"

    # 用正则匹配（大小写都可）
    if [[ "$output" =~ AGENTS_SUMMARY:[[:space:]]*(.+)[[:space:]]*\|[[:space:]]*HASH:([A-Fa-f0-9]{8}) ]]; then
        local summary="${BASH_REMATCH[1]}"
        local hash="${BASH_REMATCH[2]}"

        if [[ "${hash,,}" == "${AGENTS_HASH,,}" ]]; then
            log_info "证据校验：通过（哈希一致，summary: ${summary:0:50}...）"
            return 0
        else
            log_error "证据校验：失败（哈希不一致：期望=$AGENTS_HASH，实际=$hash）"
            return 1
        fi
    else
        log_error "证据校验：失败（未找到 AGENTS_SUMMARY）"
        return 1
    fi
}

# 调用 Codex Worker（经由 CLI）
invoke_codex_worker() {
    local base_instructions
    local prompt
    local cwd="$PROJECT_ROOT"

    base_instructions=$(generate_base_instructions)
    prompt=$(generate_prompt)

    if [[ "$DRY_RUN" == true ]]; then
        echo ""
        echo "========================================"
        echo "Dry run：将按以下内容调用 Codex"
        echo "========================================"
        echo ""
        echo "--- prompt ---"
        echo "$prompt"
        echo ""
        echo "--- base-instructions（前 500 个字符）---"
        echo "${base_instructions:0:500}..."
        echo ""
        echo "--- 参数 ---"
        echo "cwd: $cwd"
        echo "approval-policy: $APPROVAL_POLICY"
        echo "sandbox: $SANDBOX"
        echo ""
        return 0
    fi

    log_step "正在调用 Codex Worker..."

    # 注：真正的 codex exec 调用由 Claude Code 发起
    # 这个脚本只负责生成 base-instructions 和 prompt
    # 并将输出保存到文件，供 Claude Code 读取

    local output_dir="$PROJECT_ROOT/.claude/state/codex-worker"
    mkdir -p "$output_dir"

    echo "$base_instructions" > "$output_dir/base-instructions.txt"
    echo "$prompt" > "$output_dir/prompt.txt"

    jq -n \
        --arg prompt "$prompt" \
        --arg base_instructions "$base_instructions" \
        --arg cwd "$cwd" \
        --arg approval_policy "$APPROVAL_POLICY" \
        --arg sandbox "$SANDBOX" \
        '{
            "prompt": $prompt,
            "base-instructions": $base_instructions,
            "cwd": $cwd,
            "approval-policy": $approval_policy,
            "sandbox": $sandbox
        }' > "$output_dir/codex-exec-params.json"

    # 保存校验信息（注意：出于安全原因，不包含 agents_hash）
    # 这样可以强制 Worker 真正读取 AGENTS.md 并输出证据
    cat > "$output_dir/verify-info.json" << EOF
{
  "max_retries": $MAX_RETRIES,
  "verify_pattern": "AGENTS_SUMMARY:\\\\s*(.+?)\\\\s*\\\\|\\\\s*HASH:([A-Fa-f0-9]{8})",
  "note": "agents_hash 由 quality-gate 在校验时计算（防止泄露给 Worker）"
}
EOF

    log_info "已保存 Codex CLI 参数: $output_dir/codex-exec-params.json"
    log_info "已保存校验信息: $output_dir/verify-info.json"
    echo ""
    log_info "下一步："
    log_info "  1. 从 Claude Code 调用 codex exec"
    log_info "  2. 确认输出中包含 AGENTS_SUMMARY 证据"
    log_info "  3. 确认证据哈希与 $AGENTS_HASH 一致"
    log_info "  4. 若失败，最多重试 $MAX_RETRIES 次"
}

# 主流程
main() {
    parse_args "$@"

    echo "========================================"
    echo "Codex Worker Engine"
    echo "========================================"
    echo ""

    log_step "1. 检测项目根目录"
    detect_project_root

    log_step "2. 检查依赖命令"
    check_dependencies

    log_step "2.5. 初始化配置"
    init_config

    log_step "3. 计算 AGENTS.md 哈希"
    compute_agents_hash

    log_step "4. 准备调用 Codex Worker"
    invoke_codex_worker

    echo ""
    log_info "完成"
}

main "$@"
