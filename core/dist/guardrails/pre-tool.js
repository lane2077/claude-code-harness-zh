/**
 * core/src/guardrails/pre-tool.ts
 * PreToolUse hook 评估函数
 *
 * 接收 HookInput，评估 rules.ts 中的声明式 guard 规则表，
 * 并返回 approve / deny / ask 形式的 HookResult。
 */
import { existsSync } from "node:fs";
import { resolve } from "node:path";
import { evaluateRules } from "./rules.js";
import { HarnessStore } from "../state/store.js";
/** 判断环境变量是否为 truthy 值（"1", "true", "yes"） */
function isTruthy(value) {
    return value === "1" || value === "true" || value === "yes";
}
/**
 * 从项目根目录解析 SQLite DB 路径。
 * 如果 .harness/state.db 不存在，则返回 null。
 */
function resolveDbPath(projectRoot) {
    const dbPath = resolve(projectRoot, ".harness", "state.db");
    return existsSync(dbPath) ? dbPath : null;
}
/**
 * 从执行环境构建 RuleContext。
 * 优先级：SQLite work_states > 环境变量
 */
function buildContext(input) {
    // cwd 视为项目根目录。plugin_root 是插件自身路径，因此排除
    const projectRoot = input.cwd ??
        process.env["HARNESS_PROJECT_ROOT"] ??
        process.env["PROJECT_ROOT"] ??
        process.cwd();
    // 基于环境变量的初始值
    let workMode = isTruthy(process.env["HARNESS_WORK_MODE"]) ||
        isTruthy(process.env["ULTRAWORK_MODE"]);
    let codexMode = isTruthy(process.env["HARNESS_CODEX_MODE"]);
    // breezing 角色：从环境变量获取
    const breezingRole = process.env["HARNESS_BREEZING_ROLE"] ?? null;
    // 从 SQLite work_states 中补全（当 session_id 可用时）
    const sessionId = input.session_id;
    if (sessionId) {
        const dbPath = resolveDbPath(projectRoot);
        if (dbPath !== null) {
            try {
                const store = new HarnessStore(dbPath);
                try {
                    const state = store.getWorkState(sessionId);
                    if (state !== null) {
                        // 用 DB 的值覆盖环境变量（可信度更高）
                        workMode = workMode || state.bypassRmRf || state.bypassGitPush;
                        codexMode = codexMode || state.codexMode;
                    }
                }
                finally {
                    store.close();
                }
            }
            catch {
                // 忽略 DB 访问失败（回退到环境变量）
            }
        }
    }
    return {
        input,
        projectRoot,
        workMode,
        codexMode,
        breezingRole,
    };
}
/**
 * PreToolUse hook 的入口。
 * 接收 HookInput，评估 guard 规则并返回 HookResult。
 */
export function evaluatePreTool(input) {
    const ctx = buildContext(input);
    return evaluateRules(ctx);
}
//# sourceMappingURL=pre-tool.js.map
