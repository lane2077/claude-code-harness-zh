#!/bin/bash
# set-locale.sh
# Switch skill descriptions between English, Simplified Chinese, and legacy Japanese
#
# Usage: ./scripts/i18n/set-locale.sh [zh|ja|en]
#
# When 'zh': copies description-zh value into description field
# When 'ja': copies description-ja value into description field (falls back to description-zh)
# When 'en': restores description to English default (from description-en backup)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

LOCALE="${1:-}"

if [[ -z "$LOCALE" ]] || [[ "$LOCALE" != "zh" && "$LOCALE" != "ja" && "$LOCALE" != "en" ]]; then
  echo "Usage: $0 [zh|ja|en]"
  echo ""
  echo "  zh  - Set skill descriptions to Simplified Chinese"
  echo "  ja  - Set skill descriptions to Japanese (legacy compatibility mode; falls back to zh)"
  echo "  en  - Set skill descriptions to English (default)"
  exit 1
fi

echo -e "${CYAN}🌐 Setting locale to: ${LOCALE}${NC}"
echo ""

updated=0
skipped=0
errors=0

process_skill_dir() {
  local skills_dir="$1"
  local label="$2"

  if [[ ! -d "$skills_dir" ]]; then
    return
  fi

  echo -e "${CYAN}📁 ${label}:${NC}"

  for skill_file in "$skills_dir"/*/SKILL.md; do
    if [[ ! -f "$skill_file" ]]; then
      continue
    fi

    local relative_path="${skill_file#$PROJECT_ROOT/}"
    local has_ja
    local has_zh
    has_ja=$(grep -c "^description-ja:" "$skill_file" 2>/dev/null || true)
    has_zh=$(grep -c "^description-zh:" "$skill_file" 2>/dev/null || true)

    if [[ "$has_ja" -eq 0 && "$has_zh" -eq 0 ]]; then
      echo -e "  ${YELLOW}⊘${NC} $relative_path (no description-zh/description-ja, skipping)"
      skipped=$((skipped + 1))
      continue
    fi

    if [[ "$LOCALE" == "zh" || "$LOCALE" == "ja" ]]; then
      local localized_value=""
      local source_field=""

      if [[ "$LOCALE" == "zh" && "$has_zh" -gt 0 ]]; then
        localized_value=$(grep "^description-zh:" "$skill_file" | sed 's/^description-zh: *//')
        source_field="description-zh"
      elif [[ "$LOCALE" == "ja" && "$has_ja" -gt 0 ]]; then
        localized_value=$(grep "^description-ja:" "$skill_file" | sed 's/^description-ja: *//')
        source_field="description-ja"
      elif [[ "$LOCALE" == "zh" && "$has_ja" -gt 0 ]]; then
        localized_value=$(grep "^description-ja:" "$skill_file" | sed 's/^description-ja: *//')
        source_field="description-ja"
      elif [[ "$has_zh" -gt 0 ]]; then
        localized_value=$(grep "^description-zh:" "$skill_file" | sed 's/^description-zh: *//')
        source_field="description-zh"
      fi

      if [[ -z "$localized_value" ]]; then
        echo -e "  ${RED}✗${NC} $relative_path (empty localized description)"
        errors=$((errors + 1))
        continue
      fi

      # First, backup current English description as description-en if not already present
      local has_en
      has_en=$(grep -c "^description-en:" "$skill_file" 2>/dev/null || true)
      if [[ "$has_en" -eq 0 ]]; then
        local en_value
        en_value=$(grep "^description:" "$skill_file" | sed 's/^description: *//')
        # Insert description-en after description line
        sed -i '' "/^description: /a\\
description-en: ${en_value}
" "$skill_file"
      fi

      # Replace description with localized value
      sed -i '' "s|^description: .*|description: ${localized_value}|" "$skill_file"
      echo -e "  ${GREEN}✓${NC} $relative_path → ${LOCALE} (${source_field})"
      updated=$((updated + 1))

    elif [[ "$LOCALE" == "en" ]]; then
      # Restore English description from description-en
      local has_en
      has_en=$(grep -c "^description-en:" "$skill_file" 2>/dev/null || true)

      if [[ "$has_en" -gt 0 ]]; then
        local en_value
        en_value=$(grep "^description-en:" "$skill_file" | sed 's/^description-en: *//')
        sed -i '' "s|^description: .*|description: ${en_value}|" "$skill_file"
        echo -e "  ${GREEN}✓${NC} $relative_path → en"
        updated=$((updated + 1))
      else
        echo -e "  ${YELLOW}⊘${NC} $relative_path (no description-en backup, skipping)"
        skipped=$((skipped + 1))
      fi
    fi
  done
}

# Process all skill directories
process_skill_dir "$PROJECT_ROOT/skills" "skills"
process_skill_dir "$PROJECT_ROOT/skills-v3" "skills-v3"
process_skill_dir "$PROJECT_ROOT/opencode/skills" "opencode/skills"
process_skill_dir "$PROJECT_ROOT/codex/.codex/skills" "codex/.codex/skills"
process_skill_dir "$PROJECT_ROOT/.opencode/skills" ".opencode/skills"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}Updated: $updated${NC} | ${YELLOW}Skipped: $skipped${NC} | ${RED}Errors: $errors${NC}"

if [[ $errors -gt 0 ]]; then
  exit 1
fi

echo -e "${GREEN}✓ Locale set to '${LOCALE}' successfully${NC}"
