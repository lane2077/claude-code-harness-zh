#!/bin/bash
# calculate-effort.sh
# 从 Plans.md 读取任务信息，计算 effort 级别并输出到 stdout。
#
# Usage:
#   bash scripts/calculate-effort.sh "任务描述或任务 ID"
#   echo "任务描述" | bash scripts/calculate-effort.sh
#
# Output: low / medium / high（stdout）
#
# 评分基准:
#   候选修改文件达到 4+ → +2
#   依赖任务达到 2+ → +1
#   关键词（refactor, migration, security, cross-cutting）→ +1
#   DoD 含多个条件（2+ 项）→ +1
#
# 分数: 0-2 → low, 3-4 → medium, 5+ → high

set -euo pipefail

# 从参数或 stdin 获取任务描述
TASK_INPUT=""
if [ $# -gt 0 ]; then
  TASK_INPUT="$*"
elif [ ! -t 0 ]; then
  # 来自 stdin 的输入（管道）
  TASK_INPUT="$(cat)"
fi

if [ -z "$TASK_INPUT" ]; then
  # 无输入 → 回退
  echo "medium"
  exit 0
fi

# 初始化分数
SCORE=0

# 解析 Plans.md 路径（按 git root → PROJECT_ROOT → cwd 顺序回退）
_GIT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
PLANS_MD="${PROJECT_ROOT:-${_GIT_ROOT:-$(pwd)}}/Plans.md"

# 从 Plans.md 提取任务信息
# 假设采用 v2 格式: | Task | 内容 | DoD | Depends | Status |
TASK_CONTENT=""
TASK_DOD=""
TASK_DEPENDS=""

if [ -f "$PLANS_MD" ]; then
  # 按任务 ID 模式搜索（#123、34.2.2、#34.2.2 形式）
  TASK_ID_PATTERN=""
  if echo "$TASK_INPUT" | grep -qE '^#?[0-9]+(\.[0-9]+)*$'; then
    TASK_ID_PATTERN=$(echo "$TASK_INPUT" | tr -d '#')
    # 解析表格行: | 编号 | 内容 | DoD | Depends | Status |
    TASK_ROW=$(grep -E "^\|[[:space:]]*${TASK_ID_PATTERN}[[:space:]]*\|" "$PLANS_MD" 2>/dev/null || true)
    if [ -n "$TASK_ROW" ]; then
      # 按管道符拆分列
      TASK_CONTENT=$(echo "$TASK_ROW" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $3); print $3}')
      TASK_DOD=$(echo "$TASK_ROW" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $4); print $4}')
      TASK_DEPENDS=$(echo "$TASK_ROW" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $5); print $5}')
    fi
  fi

  # 如果按任务 ID 没找到，则按描述做关键词搜索
  if [ -z "$TASK_CONTENT" ]; then
    # 在 Plans.md 中提取与任务描述接近的行（表格行）
    TASK_ROW=$(grep -iF "$(echo "$TASK_INPUT" | cut -c1-50)" "$PLANS_MD" 2>/dev/null | grep "^|" | head -1 || true)
    if [ -n "$TASK_ROW" ]; then
      TASK_CONTENT=$(echo "$TASK_ROW" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $3); print $3}')
      TASK_DOD=$(echo "$TASK_ROW" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $4); print $4}')
      TASK_DEPENDS=$(echo "$TASK_ROW" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $5); print $5}')
    fi
  fi
fi

# 如果无法从 Plans.md 中取到内容，就直接分析输入本身
if [ -z "$TASK_CONTENT" ]; then
  TASK_CONTENT="$TASK_INPUT"
fi

# 分析文本（任务内容 + DoD + 输入文本）
ANALYSIS_TEXT="${TASK_CONTENT} ${TASK_DOD} ${TASK_INPUT}"

# ---- 评分 ----

# 1. 候选修改文件达到 4+ → +2
# 统计任务描述中的文件引用（.ts .js .sh .json .md .go .py .rb .tsx .jsx）
FILE_REFS=$(echo "$ANALYSIS_TEXT" | { grep -oE '[a-zA-Z0-9_/-]+\.(ts|tsx|js|jsx|sh|json|md|go|py|rb|css|scss|yaml|yml)' || true; } | wc -l | tr -d '[:space:]')
if [ "${FILE_REFS:-0}" -ge 4 ]; then
  SCORE=$((SCORE + 2))
fi

# 2. 依赖任务达到 2+ → +1
if [ -n "$TASK_DEPENDS" ]; then
  # 统计 Depends 列中的依赖任务数（dotted ID: 34.1.1，简单 ID: #123，逗号分隔等）
  # 先统计 dotted ID，再把其余部分按简单数字 ID 统计
  DEP_COUNT=$(echo "$TASK_DEPENDS" | { grep -oE '#?[0-9]+(\.[0-9]+)+' || true; } | wc -l | tr -d '[:space:]')
  SIMPLE_COUNT=$(echo "$TASK_DEPENDS" | sed -E 's/#?[0-9]+(\.[0-9]+)+//g' | { grep -oE '#?[0-9]+' || true; } | wc -l | tr -d '[:space:]')
  DEP_COUNT=$((DEP_COUNT + SIMPLE_COUNT))
  if [ "${DEP_COUNT:-0}" -ge 2 ]; then
    SCORE=$((SCORE + 1))
  fi
fi

# 3. 关键词检查 → +1（命中任一项即加分，不重复累计）
KEYWORDS="refactor migration security cross-cutting 重构 迁移 认证 安全 横向"
KEYWORD_MATCH=0
for kw in $KEYWORDS; do
  if echo "$ANALYSIS_TEXT" | grep -qi "$kw" 2>/dev/null; then
    KEYWORD_MATCH=1
    break
  fi
done
SCORE=$((SCORE + KEYWORD_MATCH))

# 4. DoD 含多个条件（2+ 项）→ +1
if [ -n "$TASK_DOD" ]; then
  # 统计由分号、顿号、逗号分隔的条件数（分隔符数量 + 1）
  DOD_DELIMITERS=$(echo "$TASK_DOD" | { grep -oE '[;、,]' || true; } | wc -l | tr -d '[:space:]')
  DOD_TOTAL=$(( DOD_DELIMITERS + 1 ))
  if [ "${DOD_TOTAL:-1}" -ge 2 ]; then
    SCORE=$((SCORE + 1))
  fi
fi

# ---- effort 判定 ----
if [ "$SCORE" -ge 5 ]; then
  echo "high"
elif [ "$SCORE" -ge 3 ]; then
  echo "medium"
else
  echo "low"
fi
