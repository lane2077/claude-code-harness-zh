/**
 * core/src/guardrails/rules.ts
 * Harness v3 声明式 guard 规则表
 *
 * 将 pretooluse-guard.sh 的全部规则迁移为具备 TypeScript 类型安全的声明式表。
 * 每个 GuardRule 都是一组“条件（toolPattern + evaluate）+ 动作（HookResult）”。
 */
// ============================================================
// 辅助函数
// ============================================================
/** 判断文件路径是否命中受保护路径 */
function isProtectedPath(filePath) {
    const protected_patterns = [
        /^\.git\//,
        /\/\.git\//,
        /^\.env$/,
        /\/\.env$/,
        /\.env\./,
        /id_rsa/,
        /id_ed25519/,
        /id_ecdsa/,
        /id_dsa/,
        /\.pem$/,
        /\.key$/,
        /\.p12$/,
        /\.pfx$/,
        /authorized_keys/,
        /known_hosts/,
    ];
    return protected_patterns.some((p) => p.test(filePath));
}
/** 判断文件路径是否位于项目根目录下 */
function isUnderProjectRoot(filePath, projectRoot) {
    const root = projectRoot.endsWith("/") ? projectRoot : `${projectRoot}/`;
    return filePath.startsWith(root) || filePath === projectRoot;
}
/** 从 Bash 命令字符串中检测危险的 rm -rf 模式 */
function hasDangerousRmRf(command) {
    // 检测包含 -rf 或 -fr 标记的 rm 命令
    // 注意：rm -f（不含 -r）不在范围内
    if (/\brm\s+(?:[^\s]*\s+)*-(?=[^-]*r)[rf]+\b/.test(command))
        return true;
    if (/\brm\s+--recursive\b/.test(command))
        return true;
    return false;
}
/** 检测 git push --force 模式 */
function hasForcePush(command) {
    return /\bgit\s+push\b.*--force(?:-with-lease)?\b/.test(command) ||
        /\bgit\s+push\b.*-f\b/.test(command);
}
/** 检测 sudo 的使用 */
function hasSudo(command) {
    return /(?:^|\s)sudo\s/.test(command);
}
// ============================================================
// Guard 规则表
// ============================================================
export const GUARD_RULES = [
    // ------------------------------------------------------------------
    // R01: 阻止 sudo（Bash）
    // ------------------------------------------------------------------
    {
        id: "R01:no-sudo",
        toolPattern: /^Bash$/,
        evaluate(ctx) {
            const command = ctx.input.tool_input["command"];
            if (typeof command !== "string")
                return null;
            if (!hasSudo(command))
                return null;
            return {
                decision: "deny",
                reason: "禁止使用 sudo。如确有必要，请请求用户手动执行。",
            };
        },
    },
    // ------------------------------------------------------------------
    // R02: 阻止写入受保护路径（Write / Edit / Bash）
    // ------------------------------------------------------------------
    {
        id: "R02:no-write-protected-paths",
        toolPattern: /^(?:Write|Edit|MultiEdit)$/,
        evaluate(ctx) {
            const filePath = ctx.input.tool_input["file_path"];
            if (typeof filePath !== "string")
                return null;
            if (!isProtectedPath(filePath))
                return null;
            return {
                decision: "deny",
                reason: `禁止写入受保护路径: ${filePath}`,
            };
        },
    },
    // ------------------------------------------------------------------
    // R03: 阻止通过 Bash 向受保护路径写入（如 echo redirect / tee）
    // ------------------------------------------------------------------
    {
        id: "R03:no-bash-write-protected-paths",
        toolPattern: /^Bash$/,
        evaluate(ctx) {
            const command = ctx.input.tool_input["command"];
            if (typeof command !== "string")
                return null;
            // 检测 echo > .env、tee .git/config 等情况
            // 同时检测 '>>' / '>' 后接受保护路径的模式
            const writePatterns = [
                /(?:>>?|tee)\s+\S*\.env\b/,
                /(?:>>?|tee)\s+\S*\.env\./,
                /(?:>>?|tee)\s+\S*\.git\//,
                /(?:>>?|tee)\s+\S*id_rsa\b/,
                /(?:>>?|tee)\s+\S*id_ed25519\b/,
                /(?:>>?|tee)\s+\S*\.pem\b/,
                /(?:>>?|tee)\s+\S*\.key\b/,
            ];
            if (!writePatterns.some((p) => p.test(command)))
                return null;
            return {
                decision: "deny",
                reason: "禁止通过 shell 向受保护文件写入。",
            };
        },
    },
    // ------------------------------------------------------------------
    // R04: 写入项目外路径时要求确认（work 模式下跳过）
    // ------------------------------------------------------------------
    {
        id: "R04:confirm-write-outside-project",
        toolPattern: /^(?:Write|Edit|MultiEdit)$/,
        evaluate(ctx) {
            const filePath = ctx.input.tool_input["file_path"];
            if (typeof filePath !== "string")
                return null;
            // 相对路径视为项目内路径
            if (!filePath.startsWith("/"))
                return null;
            if (isUnderProjectRoot(filePath, ctx.projectRoot))
                return null;
            // work 模式下跳过确认
            if (ctx.workMode)
                return null;
            return {
                decision: "ask",
                reason: `即将写入项目根目录外路径: ${filePath}\n是否允许？`,
            };
        },
    },
    // ------------------------------------------------------------------
    // R05: rm -rf 需要确认（work 模式可绕过）
    // ------------------------------------------------------------------
    {
        id: "R05:confirm-rm-rf",
        toolPattern: /^Bash$/,
        evaluate(ctx) {
            const command = ctx.input.tool_input["command"];
            if (typeof command !== "string")
                return null;
            if (!hasDangerousRmRf(command))
                return null;
            // 如果 work 模式允许绕过，则跳过
            if (ctx.workMode)
                return null;
            return {
                decision: "ask",
                reason: `检测到危险删除命令:\n${command}\n是否执行？`,
            };
        },
    },
    // ------------------------------------------------------------------
    // R06: 阻止 git push --force（即便在 work 模式也不例外）
    // ------------------------------------------------------------------
    {
        id: "R06:no-force-push",
        toolPattern: /^Bash$/,
        evaluate(ctx) {
            const command = ctx.input.tool_input["command"];
            if (typeof command !== "string")
                return null;
            if (!hasForcePush(command))
                return null;
            return {
                decision: "deny",
                reason: "禁止执行 git push --force。不允许破坏历史的操作。",
            };
        },
    },
    // ------------------------------------------------------------------
    // R07: 在 Codex 模式下阻止 Write/Edit
    // Claude 作为 PM 角色 —— 实现应委派给 Codex Worker
    // ------------------------------------------------------------------
    {
        id: "R07:codex-mode-no-write",
        toolPattern: /^(?:Write|Edit|MultiEdit)$/,
        evaluate(ctx) {
            // 仅针对 Write / Edit / MultiEdit（不含 Bash）
            if (!["Write", "Edit", "MultiEdit"].includes(ctx.input.tool_name)) {
                return null;
            }
            if (!ctx.codexMode)
                return null;
            return {
                decision: "deny",
                reason: "在 Codex 模式中，Claude 不能直接写文件。请把实现委派给 Codex Worker（codex exec）。",
            };
        },
    },
    // ------------------------------------------------------------------
    // R08: Breezing 角色 guard —— reviewer 不能执行 Write/Edit
    // ------------------------------------------------------------------
    {
        id: "R08:breezing-reviewer-no-write",
        toolPattern: /^(?:Write|Edit|MultiEdit|Bash)$/,
        evaluate(ctx) {
            if (ctx.breezingRole !== "reviewer")
                return null;
            // Bash 仅允许只读命令（具体阻止逻辑由脚本侧判断）
            if (ctx.input.tool_name === "Bash") {
                const command = ctx.input.tool_input["command"];
                if (typeof command !== "string")
                    return null;
                // 禁止 git commit / git push / rm / mv 等操作
                const prohibited = [
                    /\bgit\s+(?:commit|push|reset|checkout|merge|rebase)\b/,
                    /\brm\s+/,
                    /\bmv\s+/,
                    /\bcp\s+.*-r\b/,
                ];
                if (!prohibited.some((p) => p.test(command)))
                    return null;
            }
            return {
                decision: "deny",
                reason: `Breezing reviewer 角色不能执行文件写入或数据变更命令。`,
            };
        },
    },
    // ------------------------------------------------------------------
    // R09: 限制访问可能含有机密信息的文件（Read 仅警告）
    // ------------------------------------------------------------------
    {
        id: "R09:warn-secret-file-read",
        toolPattern: /^Read$/,
        evaluate(ctx) {
            const filePath = ctx.input.tool_input["file_path"];
            if (typeof filePath !== "string")
                return null;
            const secretPatterns = [/\.env$/, /id_rsa$/, /\.pem$/, /\.key$/, /secrets?\//];
            if (!secretPatterns.some((p) => p.test(filePath)))
                return null;
            return {
                decision: "approve",
                systemMessage: `警告: 正在读取可能包含机密信息的文件: ${filePath}`,
            };
        },
    },
];
/**
 * 按顺序评估全部规则，并返回第一个命中的 HookResult。
 * 如果没有任何规则命中，则返回 approve。
 */
export function evaluateRules(ctx) {
    const toolName = ctx.input.tool_name;
    for (const rule of GUARD_RULES) {
        if (!rule.toolPattern.test(toolName))
            continue;
        const result = rule.evaluate(ctx);
        if (result !== null)
            return result;
    }
    return { decision: "approve" };
}
//# sourceMappingURL=rules.js.map
