#!/bin/bash
# setup-existing-project.sh
# 将 claude-code-harness 应用到现有项目的安装脚本
#
# Usage: ./scripts/setup-existing-project.sh [project_path]
#
# Cross-platform: Supports Windows (Git Bash/MSYS2/Cygwin/WSL), macOS, Linux

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS_ROOT="$(dirname "$SCRIPT_DIR")"

# Load cross-platform path utilities
if [ -f "$SCRIPT_DIR/path-utils.sh" ]; then
  # shellcheck source=./path-utils.sh
  source "$SCRIPT_DIR/path-utils.sh"
fi

PROJECT_PATH="${1:-.}"
# Normalize project path for cross-platform compatibility
if type normalize_path &>/dev/null; then
  PROJECT_PATH="$(normalize_path "$PROJECT_PATH")"
fi

# 彩色输出
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Claude harness - 现有项目接入${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# ================================
# Step 1: 前置条件检查
# ================================

echo -e "${BLUE}[1/6] 前置条件检查${NC}"
echo "----------------------------------------"

# 检查项目目录是否存在
if [ ! -d "$PROJECT_PATH" ]; then
    echo -e "${RED}✗ 未找到项目目录: $PROJECT_PATH${NC}"
    exit 1
fi

cd "$PROJECT_PATH" || {
    echo -e "${RED}✗ 无法进入目录: $PROJECT_PATH${NC}"
    exit 1
}
PROJECT_PATH=$(pwd)
echo -e "${GREEN}✓${NC} 项目目录: $PROJECT_PATH"

# 安装元信息
PROJECT_NAME="$(basename "$PROJECT_PATH")"
SETUP_DATE_ISO="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
SETUP_DATE_SHORT="$(date +"%Y-%m-%d")"
HARNESS_VERSION="unknown"
if [ -f "$HARNESS_ROOT/VERSION" ]; then
    HARNESS_VERSION="$(cat "$HARNESS_ROOT/VERSION" | tr -d ' \n\r')"
fi

# 供模板填充使用（稍后可能会被 analyze-project 的结果覆盖）
LANGUAGE="unknown"

# 检查是否为 Git 仓库
if [ ! -d ".git" ]; then
    echo -e "${YELLOW}⚠${NC}  当前不是 Git 仓库"
    read -p "要初始化为 Git 仓库吗？ (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        git init
        echo -e "${GREEN}✓${NC} 已初始化 Git 仓库"
    fi
else
    echo -e "${GREEN}✓${NC} 当前是 Git 仓库"
fi

# 检查是否存在未提交改动
if [ -d ".git" ]; then
    if ! git diff-index --quiet HEAD -- 2>/dev/null; then
        echo -e "${YELLOW}⚠${NC}  存在未提交改动"
        echo ""
        echo -e "${YELLOW}建议：在执行安装前先提交这些改动${NC}"
        echo ""
        read -p "还要继续吗？ (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "已中止安装"
            exit 0
        fi
    else
        echo -e "${GREEN}✓${NC} 工作树是干净的"
    fi
fi

echo ""

# ================================
# Step 2: 查找现有规格与文档
# ================================

echo -e "${BLUE}[2/6] 查找现有文档${NC}"
echo "----------------------------------------"

FOUND_DOCS=()
DOC_PATTERNS=(
    "README.md"
    "SPEC.md"
    "SPECIFICATION.md"
    "仕様書.md"
    "要件定義.md"
    "docs/spec.md"
    "docs/specification.md"
    "docs/requirements.md"
    "docs/proposal.md"
    "docs/提案書.md"
    "Plans.md"
    "PLAN.md"
    "計画.md"
)

for pattern in "${DOC_PATTERNS[@]}"; do
    if [ -f "$pattern" ]; then
        FOUND_DOCS+=("$pattern")
        echo -e "${GREEN}✓${NC} 已发现: $pattern"
    fi
done

if [ ${#FOUND_DOCS[@]} -eq 0 ]; then
    echo -e "${YELLOW}⚠${NC}  没找到现有规格文档"
else
    echo ""
    echo -e "${GREEN}共发现 ${#FOUND_DOCS[@]} 份文档${NC}"
fi

echo ""

# ================================
# Step 3: 项目分析
# ================================

echo -e "${BLUE}[3/6] 项目分析${NC}"
echo "----------------------------------------"

# 执行 analyze-project.sh
if [ -f "$HARNESS_ROOT/scripts/analyze-project.sh" ]; then
    ANALYSIS_RESULT=$("$HARNESS_ROOT/scripts/analyze-project.sh" "$PROJECT_PATH" 2>/dev/null || echo "{}")
    
    # 显示技术栈（analyze-project.sh 输出: technologies/frameworks/testing）
    if command -v jq &> /dev/null; then
        TECHNOLOGIES=$(echo "$ANALYSIS_RESULT" | jq -r '.technologies[]?' 2>/dev/null || true)
        FRAMEWORKS=$(echo "$ANALYSIS_RESULT" | jq -r '.frameworks[]?' 2>/dev/null || true)
        TESTING=$(echo "$ANALYSIS_RESULT" | jq -r '.testing[]?' 2>/dev/null || true)

        # 简单推断 LANGUAGE（用于填充模板中的 {{LANGUAGE}}）
        LANGUAGE=$(echo "$ANALYSIS_RESULT" | jq -r '.technologies[0] // "unknown"' 2>/dev/null || echo "unknown")

        if [ -n "${TECHNOLOGIES}${FRAMEWORKS}${TESTING}" ]; then
            echo "检测结果:"
            if [ -n "$TECHNOLOGIES" ]; then
                echo "  technologies:"
                echo "$TECHNOLOGIES" | while read -r tech; do
                    [ -n "$tech" ] && echo -e "    ${GREEN}•${NC} $tech"
                done
            fi
            if [ -n "$FRAMEWORKS" ]; then
                echo "  frameworks:"
                echo "$FRAMEWORKS" | while read -r fw; do
                    [ -n "$fw" ] && echo -e "    ${GREEN}•${NC} $fw"
                done
            fi
            if [ -n "$TESTING" ]; then
                echo "  testing:"
                echo "$TESTING" | while read -r t; do
                    [ -n "$t" ] && echo -e "    ${GREEN}•${NC} $t"
                done
            fi
        fi
    fi
else
    echo -e "${YELLOW}⚠${NC}  未找到项目分析脚本"
fi

echo ""

# ================================
# Step 4: 创建 Harness 配置文件
# ================================

echo -e "${BLUE}[4/6] 创建 Harness 配置文件${NC}"
echo "----------------------------------------"

# 创建 .claude-code-harness 目录
mkdir -p .claude-code-harness

# 创建包含现有文档引用的配置文件（若已存在则不覆盖）
CONFIG_PATH=".claude-code-harness/config.json"
if [ -f "$CONFIG_PATH" ]; then
    echo -e "${YELLOW}⚠${NC}  配置文件已存在（不会覆盖）: $CONFIG_PATH"
else
    cat > "$CONFIG_PATH" << EOF
{
  "version": "$HARNESS_VERSION",
  "setup_date": "$SETUP_DATE_ISO",
  "project_type": "existing",
  "existing_documents": [
$(
    for doc in "${FOUND_DOCS[@]}"; do
        echo "    \"$doc\","
    done | sed '$ s/,$//'
)
  ],
  "harness_path": "$HARNESS_ROOT"
}
EOF

    echo -e "${GREEN}✓${NC} 已创建配置文件: $CONFIG_PATH"
fi

# 创建现有文档摘要（若已存在则不覆盖）
if [ ${#FOUND_DOCS[@]} -gt 0 ]; then
    SUMMARY_PATH=".claude-code-harness/existing-docs-summary.md"
    if [ -f "$SUMMARY_PATH" ]; then
        echo -e "${YELLOW}⚠${NC}  现有文档摘要已存在（不会覆盖）: $SUMMARY_PATH"
    else
        cat > "$SUMMARY_PATH" << EOF
# 现有文档列表

这个项目中存在以下现有文档：

EOF

        for doc in "${FOUND_DOCS[@]}"; do
            echo "## $doc" >> "$SUMMARY_PATH"
            echo "" >> "$SUMMARY_PATH"
            echo '```' >> "$SUMMARY_PATH"
            head -20 "$doc" >> "$SUMMARY_PATH"
            echo '```' >> "$SUMMARY_PATH"
            echo "" >> "$SUMMARY_PATH"
        done

        echo -e "${GREEN}✓${NC} 已创建现有文档摘要: $SUMMARY_PATH"
    fi
fi

echo ""

# ================================
# Step 5: 创建 Project Rules
# ================================

echo -e "${BLUE}[5/6] 创建 Project Rules / 工作流文件${NC}"
echo "----------------------------------------"

# 创建 .claude/rules 目录
mkdir -p .claude/rules

# 简单渲染模板（{{PROJECT_NAME}}/{{DATE}}/{{LANGUAGE}}）
escape_sed_repl() {
    # 让它在 sed 替换字符串里安全可用（转义 \ / & |）
    # 先转义反斜杠，再转义其他字符
    printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/[\/&|]/\\&/g'
}

render_template_if_missing() {
    local template_path="$1"
    local dest_path="$2"
    local label="$3"

    if [ -f "$dest_path" ]; then
        echo -e "${GREEN}✓${NC} ${label}: 已存在（跳过）"
        return 0
    fi
    if [ ! -f "$template_path" ]; then
        echo -e "${YELLOW}⚠${NC} ${label}: 未找到模板: $template_path"
        return 0
    fi
    # 支持嵌套路径
    mkdir -p "$(dirname "$dest_path")" 2>/dev/null || true

    local project_esc date_esc lang_esc
    project_esc=$(escape_sed_repl "$PROJECT_NAME")
    date_esc=$(escape_sed_repl "$SETUP_DATE_SHORT")
    lang_esc=$(escape_sed_repl "$LANGUAGE")

    sed \
        -e "s|{{PROJECT_NAME}}|$project_esc|g" \
        -e "s|{{DATE}}|$date_esc|g" \
        -e "s|{{LANGUAGE}}|$lang_esc|g" \
        "$template_path" > "$dest_path"

    echo -e "${GREEN}✓${NC} 已创建 ${label}: $dest_path"
}

# 为现有项目创建 Project Rules（若已存在则不覆盖）
RULES_PATH=".claude/rules/harness.md"
if [ -f "$RULES_PATH" ]; then
    echo -e "${YELLOW}⚠${NC}  Project Rules 已存在（不会覆盖）: $RULES_PATH"
else
    cat > "$RULES_PATH" << EOF
# Claude harness - Project Rules

这个项目使用 **claude-code-harness**。

## 在现有项目中的应用

这个项目是在既有代码库上接入 claude-code-harness 的。

### 尊重现有资产

1. **优先现有文档**
   - 如果已经有规格书、README、计划书，要优先参考它们
   - `.claude-code-harness/existing-docs-summary.md` 中列出了现有文档

2. **保持现有代码风格**
   - 尊重已有的编码规范和格式配置
   - 新增代码应与现有代码风格保持一致

3. **渐进式改进**
   - 不要一次性重写全部内容
   - 注意不要破坏现有行为

## 可用命令

### 核心命令（Plan → Work → Review）
- `/plan-with-agent` - 创建 / 更新项目计划（考虑现有文档）
- `/work` - 实现功能（支持并行，并保持与现有代码一致）
- `/harness-review` - 代码评审

### 质量 / 运维
- `/validate` - 交付前验证
- `/cleanup` - 自动整理 Plans.md 等文件
- `/sync-status` - 查看进度并给出下一步建议
- `/refactor` - 安全重构

### 实现辅助
- `/crud` - 生成 CRUD 功能
- `/ci-setup` - 配置 CI/CD

### 技能（在对话中自动触发）
- `component` - “做个 hero 区块” → 实现 UI 组件
- `auth` - “加个登录功能” → 实现认证
- `payments` - “用 Stripe 做支付” → 集成支付
- `deploy-setup` - “我想部署到 Vercel” → 配置部署
- `analytics` - “加一下访问分析” → 集成分析
- `auto-fix` - “把这些问题修一下” → 自动修复

## 现有项目中的注意事项

1. **务必查看现有规格文档**
   - 在执行命令前先阅读现有文档
   - 如果存在矛盾，要先确认清楚

2. **逐步应用**
   - 从小功能开始
   - 频繁进行行为验证

3. **版本管理**
   - 勤提交
   - 大改动前先切分支

## 配置信息

- 配置日期: $SETUP_DATE_SHORT
- Harness 版本: $HARNESS_VERSION
- 配置文件: `.claude-code-harness/config.json`
EOF

    echo -e "${GREEN}✓${NC} 已创建 Project Rules: $RULES_PATH"
fi

echo ""

# 按需创建工作流文件（AGENTS / CLAUDE / Plans；若已存在则不覆盖）
TEMPLATE_DIR="$HARNESS_ROOT/templates"
render_template_if_missing "$TEMPLATE_DIR/AGENTS.md.template" "AGENTS.md" "AGENTS.md"
render_template_if_missing "$TEMPLATE_DIR/CLAUDE.md.template" "CLAUDE.md" "CLAUDE.md"
render_template_if_missing "$TEMPLATE_DIR/Plans.md.template" "Plans.md" "Plans.md"

echo ""

# ================================
# Step 5.5: 初始化项目记忆（SSOT）
# ================================
echo -e "${BLUE}[5.5/6] 初始化项目记忆（SSOT）${NC}"
echo "----------------------------------------"

# decisions / patterns 建议作为 SSOT 共享；session-log 更适合本地使用。
mkdir -p .claude/memory
render_template_if_missing "$TEMPLATE_DIR/memory/decisions.md.template" ".claude/memory/decisions.md" "decisions.md (SSOT)"
render_template_if_missing "$TEMPLATE_DIR/memory/patterns.md.template" ".claude/memory/patterns.md" "patterns.md (SSOT)"
render_template_if_missing "$TEMPLATE_DIR/memory/session-log.md.template" ".claude/memory/session-log.md" "session-log.md"

echo ""

# ================================
# Step 6: 配置完成
# ================================

echo -e "${BLUE}[6/6] 配置完成${NC}"
echo "----------------------------------------"

echo ""
echo -e "${GREEN}✅ 配置已完成！${NC}"
echo ""
echo "下一步："
echo ""
echo "1. 查看现有文档："
echo -e "   ${BLUE}cat .claude-code-harness/existing-docs-summary.md${NC}"
echo ""
echo "2. 用 Claude Code 打开项目："
echo -e "   ${BLUE}cd $PROJECT_PATH${NC}"
echo -e "   ${BLUE}claude${NC}"
echo -e "   ${YELLOW}（如果还没安装插件，而是要直接从本地加载这个 harness）${NC}"
echo -e "   ${BLUE}claude --plugin-dir \"$HARNESS_ROOT\"${NC}"
echo ""
echo "3. 先确认现有规格，再更新计划："
echo -e "   ${BLUE}/plan${NC}"
echo ""
echo "4. 从小功能开始实现："
echo -e "   ${BLUE}/work${NC}"
echo ""
echo "5. 及时进行评审："
echo -e "   ${BLUE}/harness-review${NC}"
echo ""
echo "6. （可选）启用 Cursor 集成："
echo -e "   ${BLUE}/setup-cursor${NC}"
echo ""

# 追加到 .gitignore
if [ -f ".gitignore" ]; then
    if ! grep -q ".claude-code-harness" .gitignore; then
        echo "" >> .gitignore
        echo "# Claude harness" >> .gitignore
        echo ".claude-code-harness/" >> .gitignore
        echo -e "${GREEN}✓${NC} 已添加到 .gitignore"
    fi

    # 记忆文件的推荐策略（避免重复追加）
    if ! grep -q "Claude Memory Policy" .gitignore; then
        echo "" >> .gitignore
        echo "# Claude Memory Policy (recommended)" >> .gitignore
        echo "# - Keep (shared SSOT): .claude/memory/decisions.md, .claude/memory/patterns.md" >> .gitignore
        echo "# - Ignore (local): .claude/state/, session-log.md, context.json, archives" >> .gitignore
        echo ".claude/state/" >> .gitignore
        echo ".claude/memory/session-log.md" >> .gitignore
        echo ".claude/memory/context.json" >> .gitignore
        echo ".claude/memory/archive/" >> .gitignore
        echo -e "${GREEN}✓${NC} 已把记忆文件策略追加到 .gitignore（可按需调整）"
    fi
fi

echo ""
echo -e "${YELLOW}⚠${NC}  重要：建议把这些变更提交到版本控制中"
echo ""
