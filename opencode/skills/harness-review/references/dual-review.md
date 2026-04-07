# Dual Review (--dual)

并行运行 Claude Reviewer 与 Codex Reviewer，以不同模型视角提升评审质量。

## 前提条件

- 已安装 Codex CLI（可通过 `scripts/codex-companion.sh setup --json` 确认）
- 若 Codex 不可用，则自动回退到 Claude 单独评审

## 执行流程

1. 检查 Codex 是否可用

   ```bash
   CODEX_AVAILABLE="$(bash scripts/codex-companion.sh setup --json 2>/dev/null | jq -r '.ready // false')"
   ```

2. 通过 Task 工具启动 Claude Reviewer（正常 review 流程）

3. 若 Codex 可用，则并行启动 `scripts/codex-companion.sh review`

   ```bash
   # 若传入了 BASE_REF，就附带 --base；通过 --json 获取结构化输出
   bash scripts/codex-companion.sh review --base "${BASE_REF:-HEAD~1}" --json
   ```

4. 等待两边结果完成

5. Verdict 合并规则（按以下顺序判断）：
   - 两边都 APPROVE → `APPROVE`
   - 任意一边为 REQUEST_CHANGES → `REQUEST_CHANGES`（采用更严格的一侧）
   - `critical_issues` 合并两边列表（不去重）
   - `major_issues` 合并两边列表（不去重）
   - `recommendations` 合并并去重

## 输出格式

在标准 `review-result.v1` schema 基础上增加 `dual_review` 字段：

```json
{
  "schema_version": "review-result.v1",
  "verdict": "APPROVE | REQUEST_CHANGES",
  "dual_review": {
    "claude_verdict": "APPROVE | REQUEST_CHANGES",
    "codex_verdict": "APPROVE | REQUEST_CHANGES | unavailable | timeout",
    "merged_verdict": "APPROVE | REQUEST_CHANGES",
    "divergence_notes": "当判定出现分歧时记录原因。例如：Claude 在 Performance 上发现 major 问题，而 Codex 认为无问题"
  },
  "critical_issues": [],
  "major_issues": [],
  "observations": [],
  "recommendations": []
}
```

### `codex_verdict` 的特殊值

| 值 | 含义 |
|----|------|
| `"unavailable"` | Codex CLI 未安装或不可用 |
| `"timeout"` | Codex 评审超时（120 秒内无响应） |

## 回退逻辑

- **Codex 不可用**：仅执行 Claude，并记录 `codex_verdict: "unavailable"`
- **Codex 超时**：直接采用 Claude 的 verdict，并记录 `codex_verdict: "timeout"`
- **Codex 输出格式非法**：按解析失败处理，并记录 `codex_verdict: "unavailable"`

无论哪种回退情况，最终 verdict 都以 Claude 单独评审结果为准。

## 如何编写 Divergence Notes

如果判定一致（`claude_verdict == codex_verdict`），则 `divergence_notes` 置为空字符串。

如果判定分歧，则按以下格式记录：

```
Claude: REQUEST_CHANGES（Security - 存在 SQL 注入风险）
Codex: APPROVE（同一位置被判定为无问题）
最终采用: REQUEST_CHANGES（取更严格的一侧）
```
