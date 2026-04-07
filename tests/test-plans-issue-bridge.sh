#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "${TMP_DIR}/Plans.md" <<'EOF'
## Phase 29.1: Plans.md ⇄ GitHub Issue bridge (opt-in)

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.1.1 | 定义 team mode | 明确写出 opt-in 条件 | - | cc:TODO |
| 29.1.2 | 生成 issue payload 的 dry-run | 能从 Plans.md 中抽取任务 | 29.1.1 | cc:TODO |

## Phase 29.3: 轻量 brief 与 machine-readable manifest

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 29.3.1 | 添加 design brief | 提供 UI brief 模板 | - | cc:TODO |
EOF

JSON_OUTPUT="${TMP_DIR}/bridge.json"
(cd "$TMP_DIR" && "${PROJECT_ROOT}/scripts/plans-issue-bridge.sh" --plans "${TMP_DIR}/Plans.md" --team-mode --format json --output "${JSON_OUTPUT}" >/dev/null)

jq -e '
  .schema_version == "plans-issue-bridge.v1" and
  .team_mode.enabled == true and
  .summary.phase_count == 2 and
  .summary.task_count == 3 and
  (.tracking_issue.labels | index("team-mode")) != null and
  (.sub_issues | length) == 3 and
  .sub_issues[1].depends_on == ["29.1.1"] and
  .sub_issues[2].phase.id == "29.3" and
  .sub_issues[2].status == "cc:TODO"
' "${JSON_OUTPUT}" >/dev/null

MARKDOWN_OUTPUT="${TMP_DIR}/bridge.md"
(cd "$TMP_DIR" && "${PROJECT_ROOT}/scripts/plans-issue-bridge.sh" --plans "${TMP_DIR}/Plans.md" --team-mode --format markdown --output "${MARKDOWN_OUTPUT}" >/dev/null)

grep -q "Plans.md issue bridge dry-run" "${MARKDOWN_OUTPUT}"
grep -q "Team mode: enabled" "${MARKDOWN_OUTPUT}"
grep -q "29.1.2 生成 issue payload 的 dry-run" "${MARKDOWN_OUTPUT}"

echo "test-plans-issue-bridge: ok"
