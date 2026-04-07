#!/bin/bash
# pre-tool.sh — Harness v3 PreToolUse 轻量 shim（5 行以内）
# stdin JSON → core 引擎 → stdout JSON
node "${CLAUDE_PLUGIN_ROOT}/core/dist/index.js" pre-tool
