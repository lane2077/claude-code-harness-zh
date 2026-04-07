#!/bin/bash
# permission.sh — Harness v3 PermissionRequest 轻量 shim
# stdin JSON → core 引擎 → stdout JSON
node "${CLAUDE_PLUGIN_ROOT}/core/dist/index.js" permission
