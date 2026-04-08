/**
 * core/src/guardrails/rules.ts
 * Harness v3 声明式 guard 规则表
 *
 * 将 pretooluse-guard.sh 的全部规则迁移为具备 TypeScript 类型安全的声明式表。
 * 每个 GuardRule 都是一组“条件（toolPattern + evaluate）+ 动作（HookResult）”。
 */
import type { GuardRule, HookResult, RuleContext } from "../types.js";
export declare const GUARD_RULES: readonly GuardRule[];
/**
 * 按顺序评估全部规则，并返回第一个命中的 HookResult。
 * 如果没有任何规则命中，则返回 approve。
 */
export declare function evaluateRules(ctx: RuleContext): HookResult;
//# sourceMappingURL=rules.d.ts.map
