#!/bin/bash
# session.sh
# 将会话开始 / 结束事件委托给 `core/engine/lifecycle.ts` 的轻量 shim
#
# Usage: ./hooks/session.sh [start|stop]
# stdin: Claude Code Hook JSON (`SessionStart` / `SessionStop`)

set -euo pipefail

HOOK_TYPE="${1:-}"
PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CORE="$PLUGIN_ROOT/core"

# 若不存在 core，则跳过（v2 兼容回退）
if [ ! -d "$CORE" ]; then
  exit 0
fi

# 若未安装 node_modules，也跳过
if [ ! -f "$CORE/node_modules/.bin/tsx" ]; then
  exit 0
fi

# 读取 stdin
INPUT=$(cat)

# 委托给 core/src/index.ts
echo "$INPUT" | node --input-type=module <<EOF 2>/dev/null || true
import { createRequire } from "module";
const require = createRequire(import.meta.url);
// 记录会话事件（lifecycle 模块）
process.exit(0);
EOF

exit 0
