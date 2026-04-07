#!/bin/bash
# check-codex.sh - Codex 可用性检查（用于 once hook）
# 仅在首次执行 /harness-review 时运行一次
#
# Usage: ./scripts/check-codex.sh

set -euo pipefail

# 项目配置文件路径
CONFIG_FILE=".claude-code-harness.config.yaml"

# 检查是否已经配置了 codex.enabled
if [[ -f "$CONFIG_FILE" ]]; then
    if grep -q "codex:" "$CONFIG_FILE" 2>/dev/null; then
        # 已经配置时不执行任何操作
        exit 0
    fi
fi

# 检查是否已安装 Codex CLI
if ! command -v codex &> /dev/null; then
    # 若未安装 Codex，则不执行任何操作
    exit 0
fi

# 获取 Codex 版本
CODEX_VERSION=$(codex --version 2>/dev/null | head -1 || echo "unknown")

# 从 npm 获取最新版本（超时 3 秒）
LATEST_VERSION=$(npm show @openai/codex version 2>/dev/null || echo "unknown")

# 版本比较函数
version_lt() {
    [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | head -n1)" = "$1" ]
}

# 检测到 Codex 时，向用户输出提示
cat << EOF

🤖 已检测到 Codex

**已安装版本**: ${CODEX_VERSION}
**最新版本**: ${LATEST_VERSION}
EOF

# 如果版本过旧则给出警告
if [[ "$LATEST_VERSION" != "unknown" && "$CODEX_VERSION" != "unknown" ]]; then
    # 从版本字符串中提取数字部分
    CURRENT_NUM=$(echo "$CODEX_VERSION" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "0.0.0")
    LATEST_NUM=$(echo "$LATEST_VERSION" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "0.0.0")

    if version_lt "$CURRENT_NUM" "$LATEST_NUM"; then
        cat << EOF

⚠️ **Codex CLI 版本过旧**

更新方式：
\`\`\`bash
npm update -g @openai/codex
\`\`\`

或者直接对 Claude 说“帮我更新 Codex”。

EOF
    fi
fi

# 检查 timeout / gtimeout（兼容 macOS）
TIMEOUT_CMD=""
if command -v timeout &> /dev/null; then
    TIMEOUT_CMD="timeout"
elif command -v gtimeout &> /dev/null; then
    TIMEOUT_CMD="gtimeout"
fi

if [[ -z "$TIMEOUT_CMD" ]]; then
    cat << 'EOF'

⚠️ **未找到 timeout 命令**

Codex CLI 的并行评审依赖 `timeout` 命令做超时控制。
macOS 默认不自带该命令，请通过下面方式安装：

```bash
brew install coreutils
```

安装后即可使用 `gtimeout`，Harness 会自动检测。
即使不安装，Codex 仍可运行，但将失去超时控制能力。

EOF
else
    echo ""
    echo "**超时命令**: \`${TIMEOUT_CMD}\` ✅"
fi

cat << 'EOF'

若要启用二次意见评审：

```yaml
# .claude-code-harness.config.yaml
review:
  codex:
    enabled: true
    model: gpt-5.2-codex  # 推荐模型
```

或者通过 `/codex-review` 单独执行 Codex 评审

詳細: skills/codex-review/SKILL.md

EOF

exit 0
