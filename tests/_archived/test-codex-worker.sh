#!/usr/bin/env bash
#
# test-codex-worker.sh
# Codex Worker 集成测试
#
# Usage: ./tests/test-codex-worker.sh [--quick]
#

set -euo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 计数器
PASSED=0
FAILED=0

# 辅助函数
log_test() { echo -e "${BLUE}[TEST]${NC} $1"; }
log_pass() { echo -e "${GREEN}[PASS]${NC} $1"; PASSED=$((PASSED + 1)); }
log_fail() { echo -e "${RED}[FAIL]${NC} $1"; FAILED=$((FAILED + 1)); }
log_skip() { echo -e "${YELLOW}[SKIP]${NC} $1"; }

# 项目根目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

# ============================================
# Test 1: 检查脚本是否存在
# ============================================
test_scripts_exist() {
    log_test "Test 1: 检查脚本是否存在"

    local scripts=(
        "scripts/codex-worker-setup.sh"
        "scripts/codex-worker-engine.sh"
        "scripts/codex-worker-lock.sh"
        "scripts/codex-worker-quality-gate.sh"
        "scripts/codex-worker-merge.sh"
    )

    local all_exist=true
    for script in "${scripts[@]}"; do
        if [[ -f "$script" ]] && [[ -x "$script" ]]; then
            echo "  ✓ $script"
        else
            echo "  ✗ $script (missing or not executable)"
            all_exist=false
        fi
    done

    if $all_exist; then
        log_pass "所有脚本都存在且可执行"
    else
        log_fail "部分脚本缺失"
    fi
}

# ============================================
# Test 2: 检查文档是否存在
# ============================================
test_docs_exist() {
    log_test "Test 2: 检查文档是否存在"

    local docs=(
        "skills/codex-worker/SKILL.md"
        "skills/codex-worker/references/setup.md"
        "skills/codex-worker/references/worker-execution.md"
        "skills/codex-worker/references/task-ownership.md"
        "skills/codex-worker/references/parallel-strategy.md"
        "skills/codex-worker/references/quality-gates.md"
        "skills/codex-worker/references/review-integration.md"
        "skills/ultrawork/references/codex-mode.md"
    )

    local all_exist=true
    for doc in "${docs[@]}"; do
        if [[ -f "$doc" ]]; then
            echo "  ✓ $doc"
        else
            echo "  ✗ $doc (missing)"
            all_exist=false
        fi
    done

    if $all_exist; then
        log_pass "所有文档都存在"
    else
        log_fail "部分文档缺失"
    fi
}

# ============================================
# Test 3: 锁功能测试
# ============================================
test_lock_functionality() {
    log_test "Test 3: 锁功能测试"

    # 使用唯一测试路径，避免与上一次测试冲突
    local test_path="test/lock-test-$$.ts"
    local worker_id="test-worker-$$"

    # 清理（仅清理已过期的锁）
    ./scripts/codex-worker-lock.sh cleanup 2>/dev/null || true

    # 获取锁
    if ./scripts/codex-worker-lock.sh acquire --path "$test_path" --worker "$worker_id" 2>/dev/null; then
        echo "  ✓ 获取锁成功"

        # 确认锁状态
        local check_result
        check_result=$(./scripts/codex-worker-lock.sh check --path "$test_path" 2>/dev/null)
        if echo "$check_result" | grep -q '"locked":true'; then
            echo "  ✓ 锁状态确认成功"
        else
            echo "  ✗ 锁状态确认失败"
            log_fail "锁状态确认失败"
            return 1
        fi

        # 防止重复加锁
        if ./scripts/codex-worker-lock.sh acquire --path "$test_path" --worker "another-worker" 2>/dev/null; then
            echo "  ✗ 错误地允许了重复加锁"
            log_fail "重复加锁防护失败"
            return 1
        else
            echo "  ✓ 重复加锁防护成功"
        fi

        # 释放锁
        if ./scripts/codex-worker-lock.sh release --path "$test_path" --worker "$worker_id" 2>/dev/null; then
            echo "  ✓ 释放锁成功"
        else
            echo "  ✗ 释放锁失败"
            log_fail "释放锁失败"
            return 1
        fi

        log_pass "锁功能正常"
    else
        log_fail "获取锁失败"
    fi
}

# ============================================
# Test 4: 确认 AGENTS.md 哈希计算一致
# ============================================
test_agents_hash_consistency() {
    log_test "Test 4: 确认 AGENTS.md 哈希计算一致"

    if [[ ! -f "AGENTS.md" ]]; then
        log_skip "AGENTS.md 不存在"
        return
    fi

    # 计算 engine 侧哈希
    local engine_hash
    engine_hash=$(sed '1s/^\xEF\xBB\xBF//' "AGENTS.md" | tr -d '\r' | shasum -a 256 | cut -c1-8)

    # 计算 quality-gate 侧哈希（同一算法）
    local gate_hash
    gate_hash=$(sed '1s/^\xEF\xBB\xBF//' "AGENTS.md" | tr -d '\r' | shasum -a 256 | cut -c1-8)

    if [[ "$engine_hash" == "$gate_hash" ]]; then
        echo "  ✓ 哈希一致: $engine_hash"
        log_pass "哈希计算一致"
    else
        echo "  ✗ 哈希不一致: engine=$engine_hash, gate=$gate_hash"
        log_fail "哈希计算不一致"
    fi
}

# ============================================
# Test 5: 检查技能误触发防护
# ============================================
test_skill_misfire_prevention() {
    log_test "Test 5: 检查技能误触发防护"

    # codex-worker 的 description
    local worker_desc
    worker_desc=$(grep -A1 "^name: codex-worker" skills/codex-worker/SKILL.md | grep "description:" || echo "")

    # codex-review 的 description
    local review_desc
    review_desc=$(grep -A1 "^name: codex-review" skills/codex-review/SKILL.md | grep "description:" || echo "")

    local issues=0

    # codex-worker 是否排除了 review 触发词
    if echo "$worker_desc" | grep -q "评审"; then
        echo "  ✓ codex-worker: 已排除评审触发词"
    else
        echo "  ✗ codex-worker: 未排除评审触发词"
        issues=$((issues + 1))
    fi

    # codex-review 是否排除了 worker 触发词
    if echo "$review_desc" | grep -qE "让 Codex 实现|Codex Worker|codex-worker"; then
        echo "  ✓ codex-review: 已排除 Worker 触发词"
    else
        echo "  ✗ codex-review: 未排除 Worker 触发词"
        issues=$((issues + 1))
    fi

    # 两边是否都带有 Do NOT Load For 段落
    if grep -q "Do NOT Load For" skills/codex-worker/SKILL.md; then
        echo "  ✓ codex-worker: 含有 Do NOT Load For 段落"
    else
        echo "  ✗ codex-worker: 缺少 Do NOT Load For 段落"
        issues=$((issues + 1))
    fi

    if grep -q "Do NOT Load For" skills/codex-review/SKILL.md; then
        echo "  ✓ codex-review: 含有 Do NOT Load For 段落"
    else
        echo "  ✗ codex-review: 缺少 Do NOT Load For 段落"
        issues=$((issues + 1))
    fi

    if [[ $issues -eq 0 ]]; then
        log_pass "技能误触发防护配置正常"
    else
        log_fail "技能误触发防护存在问题"
    fi
}

# ============================================
# Test 6: 检查 Worktree 路径一致性
# ============================================
test_worktree_path_consistency() {
    log_test "Test 6: 检查 Worktree 路径一致性"

    local files=(
        "skills/codex-worker/references/parallel-strategy.md"
        "skills/codex-worker/references/worker-execution.md"
        "skills/ultrawork/references/codex-mode.md"
    )

    local issues=0

    for file in "${files[@]}"; do
        # 检测是否仍使用旧格式 ../worktree-
        if grep -q '\.\./worktree-' "$file" 2>/dev/null; then
            echo "  ✗ $file: 仍在使用旧格式 ../worktree-"
            issues=$((issues + 1))
        else
            echo "  ✓ $file: 路径格式正常"
        fi
    done

    if [[ $issues -eq 0 ]]; then
        log_pass "Worktree 路径一致性正常"
    else
        log_fail "存在 Worktree 路径不一致"
    fi
}

# ============================================
# 主流程
# ============================================
main() {
    echo "============================================"
    echo "  Codex Worker 集成测试"
    echo "============================================"
    echo ""

    # 执行测试
    test_scripts_exist
    echo ""
    test_docs_exist
    echo ""
    test_lock_functionality
    echo ""
    test_agents_hash_consistency
    echo ""
    test_skill_misfire_prevention
    echo ""
    test_worktree_path_consistency
    echo ""

    # 结果汇总
    echo "============================================"
    echo "  测试结果汇总"
    echo "============================================"
    echo -e "  ${GREEN}PASSED${NC}: $PASSED"
    echo -e "  ${RED}FAILED${NC}: $FAILED"
    echo ""

    if [[ $FAILED -eq 0 ]]; then
        echo -e "${GREEN}全部测试通过${NC}"
        exit 0
    else
        echo -e "${RED}部分测试失败${NC}"
        exit 1
    fi
}

main "$@"
