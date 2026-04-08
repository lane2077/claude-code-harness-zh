/**
 * core/src/guardrails/post-tool.ts
 * PostToolUse hook 统一评估函数
 *
 * 通过 Promise.allSettled 并行执行以下 PostToolUse 脚本组，
 * 再聚合结果并作为 HookResult 返回：
 *
 * 1. tampering-detector: 测试篡改检测（仅警告）
 * 2. security-review: 安全模式检测（仅警告）
 *
 * 其他项（如 log-toolname、commit-cleanup）只有副作用，不影响 HookResult，
 * 因此继续保持为 hooks.json 中的独立条目执行。
 */
import type { HookInput, HookResult } from "../types.js";
/**
 * PostToolUse hook 的入口。
 * 并行执行多个检测器，并把警告合并后返回。
 */
export declare function evaluatePostTool(input: HookInput): Promise<HookResult>;
//# sourceMappingURL=post-tool.d.ts.map
