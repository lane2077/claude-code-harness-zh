/**
 * core/src/guardrails/permission.ts
 * PermissionRequest hook 评估函数
 *
 * 将 permission-request.sh 的全部逻辑迁移到 TypeScript。
 * 自动批准安全命令（只读 git、测试命令等）。
 *
 * 参照元: scripts/permission-request.sh
 */
import { type HookInput, type HookResult } from "../types.js";
/**
 * PermissionRequest hook 的评估函数。
 *
 * Edit/Write 按 bypassPermissions 的等价行为自动批准。
 * Bash 仅对安全命令模式自动批准。
 * 其他情况不主动拦截（默认行为 = 交由用户确认）。
 */
export declare function evaluatePermission(input: HookInput): HookResult;
/**
 * 为 PermissionRequest hook 生成 stdout 输出。
 * 由 index.ts 的 route() 在 "permission" hook 类型下调用。
 */
export declare function formatPermissionOutput(result: HookResult): string;
//# sourceMappingURL=permission.d.ts.map
