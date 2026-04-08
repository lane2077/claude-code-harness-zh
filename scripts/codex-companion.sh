#!/usr/bin/env bash
# codex-companion.sh — Proxy to official codex-plugin-cc companion
#
# 动态发现并调用官方插件 openai/codex-plugin-cc 的 codex-companion.mjs。
# Harness 的 skill / agent 不会直接调用原始 `codex exec`，
# 而是统一通过这个代理脚本来调用 Codex。
#
# Usage:
#   bash scripts/codex-companion.sh task --write "Fix the bug"
#   bash scripts/codex-companion.sh review --base HEAD~3
#   bash scripts/codex-companion.sh setup --json
#   bash scripts/codex-companion.sh status
#   bash scripts/codex-companion.sh result <job-id>
#   bash scripts/codex-companion.sh cancel <job-id>
#
# Subcommands: task, review, adversarial-review, setup, status, result, cancel
#
# Effort 透传:
#   当执行 task 子命令时，会用 calculate-effort.sh 计算 effort，
#   并通过 --effort 传给 companion。若不存在 calculate-effort.sh，
#   则回退到环境变量 CODEX_EFFORT（未设置时默认 medium）。

set -euo pipefail

# 搜索官方插件 companion
# 兼容 Claude / Codex 两侧的插件目录，
# 同时覆盖 cache 与 marketplace 两种位置。
PLUGIN_DIRS=()
[ -d "${HOME}/.claude/plugins" ] && PLUGIN_DIRS+=("${HOME}/.claude/plugins")
[ -d "${HOME}/.codex/plugins" ] && PLUGIN_DIRS+=("${HOME}/.codex/plugins")

COMPANION=""
if [ "${#PLUGIN_DIRS[@]}" -gt 0 ]; then
  # 从路径中提取版本号片段并按数值比较（兼容 macOS BSD sort）
  COMPANION=$(find "${PLUGIN_DIRS[@]}" -name "codex-companion.mjs" \
    \( -path "*/openai-codex/*" -o -path "*/codex-plugin-cc/*" -o -path "*/plugins/codex/*" \) \
    2>/dev/null \
    | awk -F/ '{version="0.0.0"; for(i=1;i<=NF;i++){if($i~/^[0-9]+\.[0-9]+(\.[0-9]+)?$/){version=$i}} print version,$0}' \
    | sort -t. -k1,1n -k2,2n -k3,3n \
    | tail -1 \
    | cut -d' ' -f2-)
fi

if [ -z "$COMPANION" ]; then
  echo "ERROR: 找不到 codex-plugin-cc。" >&2
  echo "安装方式: plugin marketplace add openai/codex-plugin-cc" >&2
  echo "或者执行: /codex:setup" >&2
  exit 1
fi

# ---- Effort 透传（仅 task 子命令）----
# 当执行 task 子命令时，会从任务描述中计算 effort 并通过 --effort 传递。
# 若不存在 calculate-effort.sh，则使用环境变量 CODEX_EFFORT（默认: medium）。
SUBCOMMAND="${1:-}"
if [ "$SUBCOMMAND" = "task" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  EFFORT_SCRIPT="${SCRIPT_DIR}/calculate-effort.sh"

  # 如果已经显式指定 --effort，或使用了 --resume-last，则跳过
  # --resume-last 会包含延续型提示（例如“继续做”），因此 effort 计算会不准确
  EFFORT_ALREADY_SET=0
  for arg in "$@"; do
    if [ "$arg" = "--effort" ] || echo "$arg" | grep -qE '^--effort='; then
      EFFORT_ALREADY_SET=1
      break
    fi
    if [ "$arg" = "--resume-last" ] || [ "$arg" = "--resume" ]; then
      EFFORT_ALREADY_SET=1
      break
    fi
  done

  if [ "$EFFORT_ALREADY_SET" -eq 0 ]; then
    # 从参数中提取任务描述（最后一个非 flag 参数）
    # Boolean flag（不接值）: --write, --resume-last, --json, --full-auto, --ephemeral, --oss, --skip-git-repo-check
    # 带值 flag（会消费下一个参数）: --base, --effort, --model, -m, -i, --image, -c, --config, -C, --cd, --add-dir, --output-schema, -o, --output-last-message, --color, --enable, --disable, --local-provider
    # 未知的 --* flag → 出于安全考虑按“带值”处理（消费下一个参数）
    TASK_DESC=""
    EXPECT_VALUE=""
    for arg in "${@:2}"; do
      if [ -n "$EXPECT_VALUE" ]; then
        # 这是前一个 flag 的值，跳过
        EXPECT_VALUE=""
        continue
      fi
      case "$arg" in
        --write|--resume-last|--json|--full-auto|--ephemeral|--oss|--skip-git-repo-check|--dangerously-bypass-approvals-and-sandbox|--background|--resume|--fresh)
          # 不接值的 boolean flag → 直接跳过
          ;;
        --base|--effort|--model|-m|-i|--image|-c|--config|-C|--cd|--add-dir|--output-schema|-o|--output-last-message|--color|--enable|--disable|--local-provider)
          # 显式接值的 flag
          EXPECT_VALUE="$arg"
          ;;
        --*)
          # 未知 flag → 出于安全考虑按带值处理（避免误把下一参数当成 TASK_DESC）
          EXPECT_VALUE="$arg"
          ;;
        *)
          # 非 flag 参数 = 任务描述
          TASK_DESC="$arg"
          ;;
      esac
    done

    # 计算 effort
    COMPUTED_EFFORT=""
    if [ -f "$EFFORT_SCRIPT" ]; then
      if [ -n "$TASK_DESC" ]; then
        COMPUTED_EFFORT=$(bash "$EFFORT_SCRIPT" "$TASK_DESC" 2>/dev/null || true)
      elif [ ! -t 0 ]; then
        # stdin 可用（管道输入）：读取内容并计算 effort
        STDIN_CONTENT=$(cat)
        if [ -n "$STDIN_CONTENT" ]; then
          COMPUTED_EFFORT=$(echo "$STDIN_CONTENT" | bash "$EFFORT_SCRIPT" 2>/dev/null || true)
          # 重新设置 stdin（通过 here-string 传给 companion）
          exec node "$COMPANION" "$@" --effort "${COMPUTED_EFFORT:-medium}" <<< "$STDIN_CONTENT"
        fi
        # 如果 stdin 为空（如 </dev/null），则回落到常规流程
      fi
    fi

    # 回退：环境变量 CODEX_EFFORT → medium
    if [ -z "$COMPUTED_EFFORT" ]; then
      COMPUTED_EFFORT="${CODEX_EFFORT:-medium}"
    fi

    # 仅传递 companion 支持的 effort 级别
    case "$COMPUTED_EFFORT" in
      none|minimal|low|medium|high|xhigh) ;;
      *) COMPUTED_EFFORT="medium" ;;
    esac

    exec node "$COMPANION" "$@" --effort "$COMPUTED_EFFORT"
  fi
fi

exec node "$COMPANION" "$@"
