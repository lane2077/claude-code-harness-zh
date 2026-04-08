#!/bin/bash
# validate-release-notes.sh
# GitHub Release Notes 格式校验脚本
# 使用方法: ./scripts/validate-release-notes.sh [tag]
# 例: ./scripts/validate-release-notes.sh v2.10.0

set -e

TAG="${1:-}"
ERRORS=0

# 色定義
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_error() {
    echo -e "${RED}❌ $1${NC}"
    ERRORS=$((ERRORS + 1))
}

log_warn() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_ok() {
    echo -e "${GREEN}✅ $1${NC}"
}

# 如果未指定 tag，则检查最新 release
if [ -z "$TAG" ]; then
    TAG=$(gh release list --limit 1 --json tagName -q '.[0].tagName')
    echo "📋 Checking latest release: $TAG"
fi

# 获取 release notes
NOTES=$(gh release view "$TAG" --json body -q '.body' 2>/dev/null)

if [ -z "$NOTES" ]; then
    log_error "未找到 release: $TAG"
    exit 1
fi

echo ""
echo "🔍 校验 release notes: $TAG"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 1. 检查标题
if echo "$NOTES" | grep -qE "^## 🎯 (你会感受到什么变化|What's Changed for You)"; then
    # 检查是否中日英混杂
    if echo "$NOTES" | grep -qE "^## 🎯 .*\|"; then
        log_error "标题中存在日英混用（用 | 分隔）"
    else
        log_ok "标题: 格式正确"
    fi
else
    log_error "缺少标题: 🎯 你会感受到什么变化"
fi

# 2. 检查 Before → After 表格
if echo "$NOTES" | grep -q "Before → After"; then
    log_ok "Before → After 表格: 已找到"
else
    log_error "缺少 Before → After 表格"
fi

# 3. 检查页脚
if echo "$NOTES" | grep -q "Generated with \[Claude Code\]"; then
    log_ok "页脚: 已找到"
else
    log_error "缺少页脚: 🤖 Generated with [Claude Code](...)"
fi

# 4. 检查日英混杂（详细）
# 英文标题模式
if echo "$NOTES" | grep -qE "^## (What's New|What's Changed|Summary)$"; then
    log_warn "检测到英文标题（建议优先使用简体中文）"
fi

# 中日英说明混排检查
if echo "$NOTES" | grep -qE "^\*\*.+\*\*$" | grep -q "[a-zA-Z]" && echo "$NOTES" | grep -qE "^\*\*.+\*\*$" | grep -q "[一-龥]"; then
    log_warn "说明文字中可能混入日语/英语，请检查是否需要统一为简体中文"
fi

# 5. 检查章节
for section in "Added" "Changed" "Fixed" "Security"; do
    if echo "$NOTES" | grep -q "^## $section"; then
        log_ok "章节: 已找到 $section"
    fi
done

# 6. 检查粗体摘要
if echo "$NOTES" | head -10 | grep -qE "^\*\*.+\*\*$"; then
    log_ok "粗体摘要: 已找到"
else
    log_warn "未找到粗体摘要（建议用 1 行概括本次变更价值）"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $ERRORS -gt 0 ]; then
    echo -e "${RED}校验结果: $ERRORS 个错误${NC}"
    echo ""
    echo "📖 参照: .claude/rules/github-release.md"
    exit 1
else
    echo -e "${GREEN}校验结果: 已通过全部检查${NC}"
    exit 0
fi
