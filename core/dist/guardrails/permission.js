/**
 * core/src/guardrails/permission.ts
 * PermissionRequest hook 评估函数
 *
 * 将 permission-request.sh 的全部逻辑迁移到 TypeScript。
 * 自动批准安全命令（只读 git、测试命令等）。
 *
 * 参照元: scripts/permission-request.sh
 */
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
function makeAllow() {
    return {
        hookSpecificOutput: {
            hookEventName: "PermissionRequest",
            decision: { behavior: "allow" },
        },
    };
}
// ============================================================
// 包管理器自动批准白名单
// ============================================================
/**
 * 如果存在 .claude/config/allowed-pkg-managers.json 且 allowed: true，
 * 就自动批准 npm/pnpm/yarn 的 test/build/lint 等命令。
 */
function isPkgManagerAllowed(cwd) {
    const allowlistPath = join(cwd, ".claude", "config", "allowed-pkg-managers.json");
    if (!existsSync(allowlistPath))
        return false;
    try {
        const raw = readFileSync(allowlistPath, "utf-8");
        const data = JSON.parse(raw);
        if (typeof data === "object" && data !== null && "allowed" in data) {
            return data["allowed"] === true;
        }
    }
    catch {
        // JSON 解析失败时按“不允许”处理
    }
    return false;
}
// ============================================================
// 判定安全命令
// ============================================================
/**
 * 判定命令字符串是否可以自动批准。
 *
 * security hardening:
 * - 包含管道、重定向、变量展开、命令替换时一律不批准（保守策略）
 * - 仅自动批准简单命令
 */
function isSafeCommand(command, cwd) {
    // 多行命令不批准
    if (command.includes("\n") || command.includes("\r"))
        return false;
    // 包含 shell 特殊字符（管道、重定向、变量展开、命令替换）时不批准
    if (/[;&|<>`$]/.test(command))
        return false;
    // 只读 git 命令始终视为安全
    if (/^git\s+(status|diff|log|branch|rev-parse|show|ls-files)(\s|$)/i.test(command)) {
        return true;
    }
    // JS/TS 测试与验证命令需要检查包管理器白名单
    if (/^(npm|pnpm|yarn)\s+(test|run\s+(test|lint|typecheck|build|validate)|lint|typecheck|build)(\s|$)/i.test(command)) {
        return isPkgManagerAllowed(cwd);
    }
    // Python 测试（不存在 package.json 风险）
    if (/^(pytest|python\s+-m\s+pytest)(\s|$)/i.test(command))
        return true;
    // Go / Rust 测试
    if (/^(go\s+test|cargo\s+test)(\s|$)/i.test(command))
        return true;
    return false;
}
// ============================================================
// evaluatePermission: 主导出函数
// ============================================================
/**
 * PermissionRequest hook 的评估函数。
 *
 * Edit/Write 按 bypassPermissions 的等价行为自动批准。
 * Bash 仅对安全命令模式自动批准。
 * 其他情况不主动拦截（默认行为 = 交由用户确认）。
 */
export function evaluatePermission(input) {
    const toolName = input.tool_name;
    const cwd = input.cwd ?? process.cwd();
    // Edit / Write 自动批准（补足 bypassPermissions 模式）
    if (toolName === "Edit" || toolName === "Write" || toolName === "MultiEdit") {
        return _permissionResponseToHookResult(makeAllow());
    }
    // 非 Bash 走默认行为（直接放行到上层）
    if (toolName !== "Bash") {
        return { decision: "approve" };
    }
    // Bash: 取出命令并做安全检查
    const command = input.tool_input["command"];
    if (typeof command !== "string" || command.trim() === "") {
        return { decision: "approve" };
    }
    if (isSafeCommand(command, cwd)) {
        return _permissionResponseToHookResult(makeAllow());
    }
    // 不安全的命令走默认行为（交给用户确认）
    return { decision: "approve" };
}
/**
 * 将 PermissionResponse 转换为 HookResult。
 *
 * PermissionRequest hook 的输出格式与普通 HookResult 不同，
 * 但在内部类型系统中仍按 HookResult 处理，
 * 并由 index.ts 的 route() 在输出 stdout 时调用 formatPermissionOutput()
 * 转成正确格式（计划在 Phase 17.1.7 替换 hooks.json 后正式接通）。
 */
function _permissionResponseToHookResult(response) {
    return {
        decision: "approve",
        systemMessage: JSON.stringify(response),
    };
}
/**
 * 为 PermissionRequest hook 生成 stdout 输出。
 * 由 index.ts 的 route() 在 "permission" hook 类型下调用。
 */
export function formatPermissionOutput(result) {
    // 如果 systemMessage 中已经包含 PermissionResponse 的 JSON，就优先使用它
    if (result.systemMessage !== undefined) {
        try {
            const parsed = JSON.parse(result.systemMessage);
            if (typeof parsed === "object" &&
                parsed !== null &&
                "hookSpecificOutput" in parsed) {
                return JSON.stringify(parsed);
            }
        }
        catch {
            // 解析失败时按普通 HookResult 输出
        }
    }
    return JSON.stringify(result);
}
//# sourceMappingURL=permission.js.map
