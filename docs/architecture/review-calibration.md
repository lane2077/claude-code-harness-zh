# Review Calibration

用于抑制 review drift 的存储格式与运行规则。

## 保存先

- `.claude/state/review-result.json`
- `.claude/state/review-calibration.jsonl`
- `.claude/state/review-few-shot-bank.json`

## 记录规则

如果 `review-result.json` 中带有 `calibration`，`record-review-calibration.sh`
就会向 `review-calibration.jsonl` 追加 1 行记录。

`calibration.label` 仅允许使用以下值之一。

- `false_positive`
- `false_negative`
- `missed_bug`
- `overstrict_rule`

## few-shot 更新

`build-review-few-shot-bank.sh` 会从 calibration log 中提取最新样本，
并重新生成用于 few-shot 的 JSON bank。

## 质量准则

- 只有重大缺陷才标记为 `REQUEST_CHANGES`
- 没有证据支撑的不适感应降级为 `minor` 或 `recommendation`
- 问题描述要足够简短具体，以便后续直接用于 few-shot
