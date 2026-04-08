/**
 * core/src/guardrails/tampering.ts
 * 测试篡改检测引擎
 *
 * 将 posttooluse-tampering-detector.sh 的全部模式迁移到 TypeScript。
 * 当通过 Write / Edit / MultiEdit 修改测试文件或 CI 配置后，
 * 检测可疑篡改模式并返回警告（不阻断）。
 */
import type { HookInput, HookResult } from "../types.js";
/**
 * 在 PostToolUse hook 中检测测试篡改并返回警告。
 * 即便检测到篡改，decision 仍然是 "approve"（不阻断）。
 * 警告会通过 systemMessage 传递给 Claude。
 */
export declare function detectTestTampering(input: HookInput): HookResult;
//# sourceMappingURL=tampering.d.ts.map
