/**
 * core/src/guardrails/pre-tool.ts
 * PreToolUse hook 评估函数
 *
 * 接收 HookInput，评估 rules.ts 中的声明式 guard 规则表，
 * 并返回 approve / deny / ask 形式的 HookResult。
 */
import { type HookInput, type HookResult } from "../types.js";
/**
 * PreToolUse hook 的入口。
 * 接收 HookInput，评估 guard 规则并返回 HookResult。
 */
export declare function evaluatePreTool(input: HookInput): HookResult;
//# sourceMappingURL=pre-tool.d.ts.map
