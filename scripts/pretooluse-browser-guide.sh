#!/bin/bash
# pretooluse-browser-guide.sh
# 在使用 MCP 浏览器工具时推荐 agent-browser 的 hook
#
# 目标工具:
#   - mcp__chrome-devtools__*
#   - mcp__playwright__* / mcp__plugin_playwright__*
#
# 行为:
#   - 如果已安装 agent-browser，则推荐优先使用
#   - 不会阻断（仅提供信息）
#
# Input: stdin JSON from Claude Code hooks（已通过 matcher 过滤）
# Output: JSON with hookSpecificOutput format

set -euo pipefail

# 从 stdin 读取 JSON
INPUT=""
if [ ! -t 0 ]; then
  INPUT="$(cat 2>/dev/null)"
fi

# 如果没有输入则不执行任何操作
[ -z "$INPUT" ] && exit 0

# 检查是否已安装 agent-browser
if command -v agent-browser &> /dev/null; then
  # 输出推荐消息（hookSpecificOutput 格式）
  # 因为 matcher 已经把范围限定在 MCP 浏览器工具，所以不需要再次检查工具名
  if command -v jq >/dev/null 2>&1; then
    CONTEXT="💡 **建议优先尝试 agent-browser**

agent-browser 是专门为 AI 代理优化的浏览器自动化工具。

\`\`\`bash
# 基本用法
agent-browser open <url>
agent-browser snapshot -i -c  # 面向 AI 的快照
agent-browser click @e1        # 通过元素引用点击
\`\`\`

当然你也可以继续使用当前的 MCP 工具，但 agent-browser 往往更简单也更快。

详情见: \`docs/OPTIONAL_PLUGINS.md\`"

    jq -nc --arg ctx "$CONTEXT" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        additionalContext: $ctx
      }
    }'
  else
    # 若没有 jq，则尝试 Python
    if command -v python3 >/dev/null 2>&1; then
      python3 - <<'PY'
import json
context = """💡 **建议优先尝试 agent-browser**

agent-browser 是专门为 AI 代理优化的浏览器自动化工具。

```bash
# 基本用法
agent-browser open <url>
agent-browser snapshot -i -c  # 面向 AI 的快照
agent-browser click @e1        # 通过元素引用点击
```

当然你也可以继续使用当前的 MCP 工具，但 agent-browser 往往更简单也更快。

详情见: `docs/OPTIONAL_PLUGINS.md`"""
print(json.dumps({
    "hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "additionalContext": context
    }
}))
PY
    fi
  fi
fi

# 若未安装 agent-browser，或消息已输出完成，则正常退出
exit 0
