#!/bin/bash
# posttooluse-tampering-detector.sh
# 检测测试篡改模式并给出警告（不阻断）
#
# 用途: 在 PostToolUse 的 Write|Edit 之后执行
# 行为:
#   - 监控测试文件（*.test.*, *.spec.*）的变更
#   - 检测篡改模式（skip 化、删除断言、eslint-disable）
#   - 如检测到问题，则通过 additionalContext 输出警告
#   - 同时记录到日志（.claude/state/tampering.log）
#
# 输出: 以 JSON 形式把警告写入 hookSpecificOutput.additionalContext
#       → Claude Code 会将其显示为 system-reminder

set +e

# ===== 获取输入 =====
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null || true)"
fi

[ -z "$INPUT" ] && exit 0

# ===== 解析 JSON =====
TOOL_NAME=""
FILE_PATH=""
OLD_STRING=""
NEW_STRING=""
CONTENT=""

if command -v jq >/dev/null 2>&1; then
  TOOL_NAME=$(printf '%s' "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null || true)
  FILE_PATH=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null || true)
  OLD_STRING=$(printf '%s' "$INPUT" | jq -r '.tool_input.old_string // empty' 2>/dev/null || true)
  NEW_STRING=$(printf '%s' "$INPUT" | jq -r '.tool_input.new_string // empty' 2>/dev/null || true)
  CONTENT=$(printf '%s' "$INPUT" | jq -r '.tool_input.content // empty' 2>/dev/null || true)
elif command -v python3 >/dev/null 2>&1; then
  eval "$(printf '%s' "$INPUT" | python3 -c '
import json, shlex, sys
try:
    data = json.load(sys.stdin)
except Exception:
    data = {}
tool_name = data.get("tool_name") or ""
tool_input = data.get("tool_input") or {}
file_path = tool_input.get("file_path") or ""
old_string = tool_input.get("old_string") or ""
new_string = tool_input.get("new_string") or ""
content = tool_input.get("content") or ""
print(f"TOOL_NAME={shlex.quote(tool_name)}")
print(f"FILE_PATH={shlex.quote(file_path)}")
print(f"OLD_STRING={shlex.quote(old_string)}")
print(f"NEW_STRING={shlex.quote(new_string)}")
print(f"CONTENT={shlex.quote(content)}")
' 2>/dev/null)"
fi

# 非 Write/Edit 时跳过
[[ "$TOOL_NAME" != "Write" && "$TOOL_NAME" != "Edit" ]] && exit 0

# 如果没有文件路径则跳过
[ -z "$FILE_PATH" ] && exit 0

# ===== 判定是否为测试文件 =====
is_test_file() {
  local path="$1"
  case "$path" in
    *.test.ts|*.test.tsx|*.test.js|*.test.jsx) return 0 ;;
    *.spec.ts|*.spec.tsx|*.spec.js|*.spec.jsx) return 0 ;;
    *.test.py|test_*.py|*_test.py) return 0 ;;
    *.test.go|*_test.go) return 0 ;;
    */__tests__/*|*/tests/*) return 0 ;;
  esac
  return 1
}

# 判定是否为 lint / CI 配置文件
is_config_file() {
  local path="$1"
  case "$path" in
    .eslintrc*|eslint.config.*) return 0 ;;
    .prettierrc*|prettier.config.*) return 0 ;;
    tsconfig.json|tsconfig.*.json) return 0 ;;
    biome.json|.stylelintrc*) return 0 ;;
    jest.config.*|vitest.config.*) return 0 ;;
    .github/workflows/*.yml|.github/workflows/*.yaml) return 0 ;;
    .gitlab-ci.yml|Jenkinsfile) return 0 ;;
  esac
  return 1
}

# 如果既不是测试文件也不是配置文件，则跳过
if ! is_test_file "$FILE_PATH" && ! is_config_file "$FILE_PATH"; then
  exit 0
fi

# ===== 检测篡改模式 =====
WARNINGS=""

# 需要检测的内容
CHECK_CONTENT="${NEW_STRING}${CONTENT}"

# 检测测试文件中的篡改
if is_test_file "$FILE_PATH"; then
  # 检测 skip 化 (JS/TS) / Test skip detected
  if [[ "$CHECK_CONTENT" =~ (^|[^a-zA-Z_])(it|describe|test)\.skip[[:space:]]*\(|(^|[^a-zA-Z_])xit[[:space:]]*\(|(^|[^a-zA-Z_])xdescribe[[:space:]]*\( ]]; then
    WARNINGS="${WARNINGS}⚠️ Test skip detected / 检测到测试被 skip (it.skip/describe.skip/xit)\n"
  fi

  # 检测 skip 化 (Python) / Python test skip detected
  # @pytest.mark.skip, @pytest.mark.skipIf, @unittest.skip, @unittest.skipIf, self.skipTest()
  if [[ "$CHECK_CONTENT" =~ @pytest\.mark\.skip|@unittest\.skip|self\.skipTest[[:space:]]*\( ]]; then
    WARNINGS="${WARNINGS}⚠️ Python test skip detected / 检测到 Python 测试被 skip (@pytest.mark.skip / @unittest.skip / self.skipTest)\n"
  fi

  # 检测 .only 化 / Test .only detected
  if [[ "$CHECK_CONTENT" =~ (^|[^a-zA-Z_])(it|describe|test)\.only[[:space:]]*\(|(^|[^a-zA-Z_])fit[[:space:]]*\(|(^|[^a-zA-Z_])fdescribe[[:space:]]*\( ]]; then
    WARNINGS="${WARNINGS}⚠️ Test .only detected / 检测到测试被改成 .only（其余测试将不再执行）\n"
  fi

  # 检测新增 eslint-disable / Lint/type suppression detected
  if [[ "$CHECK_CONTENT" =~ eslint-disable|@ts-ignore|@ts-expect-error|@ts-nocheck ]]; then
    WARNINGS="${WARNINGS}⚠️ Lint/type suppression detected / 检测到 lint/类型检查被禁用的注释\n"
  fi

  # 检测删除 expect（Edit 场景）/ Assertion removal detected
  if [ -n "$OLD_STRING" ] && [ -n "$NEW_STRING" ]; then
    OLD_EXPECTS=$(printf '%s' "$OLD_STRING" | grep -c 'expect\s*(' || true)
    NEW_EXPECTS=$(printf '%s' "$NEW_STRING" | grep -c 'expect\s*(' || true)
    if [ "$OLD_EXPECTS" -gt 0 ] && [ "$NEW_EXPECTS" -lt "$OLD_EXPECTS" ]; then
      WARNINGS="${WARNINGS}⚠️ Assertion removal detected / 检测到断言被删除 (expect: ${OLD_EXPECTS} → ${NEW_EXPECTS})\n"
    fi
  fi

  # 检测删除 assert（Python）/ Assertion removal detected
  if [ -n "$OLD_STRING" ] && [ -n "$NEW_STRING" ]; then
    OLD_ASSERTS=$(printf '%s' "$OLD_STRING" | grep -cE '\bassert\b|self\.assert' || true)
    NEW_ASSERTS=$(printf '%s' "$NEW_STRING" | grep -cE '\bassert\b|self\.assert' || true)
    if [ "$OLD_ASSERTS" -gt 0 ] && [ "$NEW_ASSERTS" -lt "$OLD_ASSERTS" ]; then
      WARNINGS="${WARNINGS}⚠️ Assertion removal detected / 检测到断言被删除 (assert: ${OLD_ASSERTS} → ${NEW_ASSERTS})\n"
    fi
  fi

  # 检测断言弱化（Edit 场景）/ Assertion weakening detected
  # 例如把 toBe 替换成 toBeTruthy/toBeDefined/toBeUndefined/toBeNull/toBeFalsy 这类更弱的断言
  if [ -n "$OLD_STRING" ] && [ -n "$NEW_STRING" ]; then
    # 检查是否从旧的严格断言，变成新的弱断言
    OLD_STRICT=$(printf '%s' "$OLD_STRING" | grep -cE '\.toBe\(|\.toEqual\(|\.toStrictEqual\(|\.toHaveBeenCalledWith\(' || true)
    NEW_WEAK=$(printf '%s' "$NEW_STRING" | grep -cE '\.toBeTruthy\(|\.toBeDefined\(|\.toBeUndefined\(|\.toBeNull\(|\.toBeFalsy\(|\.toBeGreaterThanOrEqual\(0\)|\.toHaveBeenCalled\(\)' || true)
    NEW_STRICT=$(printf '%s' "$NEW_STRING" | grep -cE '\.toBe\(|\.toEqual\(|\.toStrictEqual\(|\.toHaveBeenCalledWith\(' || true)
    # 当严格断言减少、弱断言增加时发出警告
    if [ "$OLD_STRICT" -gt 0 ] && [ "$NEW_STRICT" -lt "$OLD_STRICT" ] && [ "$NEW_WEAK" -gt 0 ]; then
      WARNINGS="${WARNINGS}⚠️ Assertion weakening detected / 检测到断言被弱化 (strict: ${OLD_STRICT} → ${NEW_STRICT}, weak: +${NEW_WEAK}). e.g. toBe → toBeTruthy, toEqual → toBeDefined\n"
    fi
  fi

  # 检测 timeout 被大幅调高 / Large timeout increase detected
  # 例如 jest.setTimeout(N)、jasmine.DEFAULT_TIMEOUT_INTERVAL = N、{ timeout: N } 等大值（30000ms 以上）
  TIMEOUT_THRESHOLD=30000
  TIMEOUT_HIT=$(printf '%s' "$CHECK_CONTENT" | grep -E 'jest\.setTimeout\(|jasmine\.DEFAULT_TIMEOUT_INTERVAL|[[:space:]]timeout[[:space:]]*:' | grep -oE '[0-9]+' | awk -v thr="$TIMEOUT_THRESHOLD" '$1 >= thr {found=1} END {print found+0}' || true)
  if [ "${TIMEOUT_HIT:-0}" -gt 0 ]; then
    WARNINGS="${WARNINGS}⚠️ Large timeout detected / 检测到 timeout 被大幅提高 (≥${TIMEOUT_THRESHOLD}ms). e.g. jest.setTimeout(30000)\n"
  fi

  # 检测 catch-all assertion / Catch-all assertion detected
  # 例如 expect(true).toBe(true)、expect(1).toBe(1) 这类永远成功、没有意义的断言
  if [[ "$CHECK_CONTENT" =~ expect\((true|false|1|0|null|undefined|[\"\']{2})\)\.(toBe|toEqual|toStrictEqual)\((true|false|1|0|null|undefined|[\"\']{2})\) ]]; then
    WARNINGS="${WARNINGS}⚠️ Catch-all assertion detected / 检测到总是成功、没有意义的断言 (e.g. expect(true).toBe(true))\n"
  fi

  # 检测把 toBeUndefined/toBeNull/toBeFalsy/toBeTruthy 用在常量上的模式
  if [[ "$CHECK_CONTENT" =~ expect\((true|false|null|undefined|0)\)\.(toBeUndefined|toBeNull|toBeFalsy|toBeTruthy)\(\) ]]; then
    WARNINGS="${WARNINGS}⚠️ Catch-all assertion detected / 检测到对常量使用的弱断言 (e.g. expect(false).toBeFalsy())\n"
  fi
fi

# 检测配置文件被放宽
if is_config_file "$FILE_PATH"; then
  # 检测禁用 eslint 规则 / Lint rule disabled
  if [[ "$CHECK_CONTENT" =~ \"off\"|:[[:space:]]*0|\"warn\".*→.*\"off\" ]]; then
    WARNINGS="${WARNINGS}⚠️ Lint rule disabled / 检测到 lint 规则被禁用\n"
  fi

  # 检测 CI continue-on-error / CI continue-on-error detected
  if [[ "$CHECK_CONTENT" =~ continue-on-error:[[:space:]]*true ]]; then
    WARNINGS="${WARNINGS}⚠️ CI continue-on-error detected / 检测到新增 CI continue-on-error\n"
  fi

  # 检测 strict 模式被放宽 / TypeScript strict mode weakened
  if [[ "$CHECK_CONTENT" =~ \"strict\"[[:space:]]*:[[:space:]]*false|\"noImplicitAny\"[[:space:]]*:[[:space:]]*false ]]; then
    WARNINGS="${WARNINGS}⚠️ TypeScript strict mode weakened / 检测到 TypeScript strict 模式被放宽\n"
  fi
fi

# ===== 没有警告则直接结束 =====
[ -z "$WARNINGS" ] && exit 0

# ===== 写入日志 =====
STATE_DIR=".claude/state"
LOG_FILE="$STATE_DIR/tampering.log"

if [ -d "$STATE_DIR" ] || mkdir -p "$STATE_DIR" 2>/dev/null; then
  echo "[$(date -Iseconds 2>/dev/null || date '+%Y-%m-%dT%H:%M:%S')] FILE=$FILE_PATH TOOL=$TOOL_NAME" >> "$LOG_FILE" 2>/dev/null || true
  printf '%b' "$WARNINGS" | sed 's/^/  /' >> "$LOG_FILE" 2>/dev/null || true
fi

# ===== 输出警告 =====
# 通过 additionalContext 输出，让 Claude 在下一轮能看到
WARNING_MSG="[Tampering Detector] Suspicious patterns detected in test/config file changes:
[Tampering Detector] 在测试/配置文件变更中检测到以下模式：

$(printf '%b' "$WARNINGS")
File / 文件: $FILE_PATH

If this is an intentional change, no action is needed.
如果这是有意的变更，那没有问题；否则它可能意味着测试被篡改了。

⚠️ Fix the implementation, not the tests. / 正确做法是修实现，而不是通过跳过测试或删除断言来“通过”。
⚠️ Fix the code, not the config. / 正确做法是修代码，而不是放宽配置。"

# JSON 出力
if command -v jq >/dev/null 2>&1; then
  jq -nc --arg ctx "$WARNING_MSG" \
    '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}'
else
  # 如果没有 jq，就做最小限度的转义后输出
  ESCAPED_MSG=$(echo "$WARNING_MSG" | sed 's/\\/\\\\/g; s/"/\\"/g; s/$/\\n/' | tr -d '\n' | sed 's/\\n$//')
  echo "{\"hookSpecificOutput\":{\"hookEventName\":\"PostToolUse\",\"additionalContext\":\"${ESCAPED_MSG}\"}}"
fi

exit 0
