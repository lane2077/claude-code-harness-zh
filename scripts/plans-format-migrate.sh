#!/bin/bash
# plans-format-migrate.sh
# 将 Plans.md 的旧格式迁移到新格式

set -uo pipefail

PLANS_FILE="${1:-Plans.md}"
DRY_RUN="${2:-false}"

# 彩色输出
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${YELLOW}Plans.md 格式迁移${NC}"
echo "=========================================="
echo ""

# 如果 Plans.md 不存在
if [ ! -f "$PLANS_FILE" ]; then
  echo -e "${RED}错误: 未找到 $PLANS_FILE${NC}"
  exit 1
fi

# 创建备份
BACKUP_DIR=".claude-code-harness/backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
cp "$PLANS_FILE" "$BACKUP_DIR/Plans.md.backup"
echo -e "${GREEN}✓${NC} 已创建备份: $BACKUP_DIR/Plans.md.backup"

# 变更计数
CHANGES=0

# 1. cursor:WIP → pm:依頼中（按“等待 PM 评审”状态解释）
# Note: cursor:WIP 通常表示“PM（Cursor）正在评审”
# 在新格式里，它对应 pm:依頼中（实现已完成 → 等待 PM 评审）
if grep -qE 'cursor:WIP' "$PLANS_FILE" 2>/dev/null; then
  echo -e "${YELLOW}→${NC} 检测到 cursor:WIP"
  if [ "$DRY_RUN" = "false" ]; then
    sed -i '' 's/cursor:WIP/pm:依頼中/g' "$PLANS_FILE" 2>/dev/null || \
    sed -i 's/cursor:WIP/pm:依頼中/g' "$PLANS_FILE"
    echo -e "  ${GREEN}✓${NC} 已转换 cursor:WIP → pm:依頼中"
  else
    echo -e "  [DRY RUN] 将转换 cursor:WIP → pm:依頼中"
  fi
  ((CHANGES++))
fi

# 2. cursor:完了 → pm:確認済
if grep -qE 'cursor:完了' "$PLANS_FILE" 2>/dev/null; then
  echo -e "${YELLOW}→${NC} 检测到 cursor:完了"
  if [ "$DRY_RUN" = "false" ]; then
    sed -i '' 's/cursor:完了/pm:確認済/g' "$PLANS_FILE" 2>/dev/null || \
    sed -i 's/cursor:完了/pm:確認済/g' "$PLANS_FILE"
    echo -e "  ${GREEN}✓${NC} 已转换 cursor:完了 → pm:確認済"
  else
    echo -e "  [DRY RUN] 将转换 cursor:完了 → pm:確認済"
  fi
  ((CHANGES++))
fi

# 3. 检查 marker 图例章节是否需要更新
if ! grep -qE '## Marker 图例|## Marker Legend' "$PLANS_FILE" 2>/dev/null; then
  echo -e "${YELLOW}→${NC} 缺少 marker 图例章节"
  echo -e "  ${YELLOW}!${NC} 建议手动补充"
fi

# 显示结果
echo ""
echo "=========================================="
if [ $CHANGES -gt 0 ]; then
  if [ "$DRY_RUN" = "false" ]; then
    echo -e "${GREEN}✓ 迁移完成: $CHANGES 处变更${NC}"
    echo ""
    echo "请检查变更内容:"
    echo "  git diff $PLANS_FILE"
  else
    echo -e "${YELLOW}DRY RUN: 预计会有 $CHANGES 处变更${NC}"
    echo ""
    echo "如果要实际转换，请执行:"
    echo "  ./scripts/plans-format-migrate.sh $PLANS_FILE false"
  fi
else
  echo -e "${GREEN}✓ 无需变更，格式已经是最新的。${NC}"
fi
