/**
 * core/src/index.ts
 * Harness v3 核心引擎入口
 *
 * 从 stdin 读取 JSON，根据 hook 类型路由，
 * 并把 JSON 响应写到 stdout 的基础流水线。
 *
 * 使用方法:
 *   echo '{"tool_name":"Bash","tool_input":{...}}' | node dist/index.js pre-tool
 *   echo '{"tool_name":"Write","tool_input":{...}}' | node dist/index.js post-tool
 */
/**
 * 读取全部 stdin 内容并返回字符串
 */
async function readStdin() {
    const chunks = [];
    for await (const chunk of process.stdin) {
        chunks.push(chunk);
    }
    return Buffer.concat(chunks).toString("utf-8");
}
/**
 * 将 stdin JSON 解析为 HookInput
 */
function parseInput(raw) {
    const parsed = JSON.parse(raw);
    if (typeof parsed !== "object" ||
        parsed === null ||
        !("tool_name" in parsed) ||
        typeof parsed["tool_name"] !== "string") {
        throw new Error("Invalid hook input: missing required field 'tool_name'");
    }
    const obj = parsed;
    const result = {
        tool_name: obj["tool_name"],
        tool_input: typeof obj["tool_input"] === "object" && obj["tool_input"] !== null
            ? obj["tool_input"]
            : {},
    };
    if (typeof obj["session_id"] === "string") {
        result.session_id = obj["session_id"];
    }
    if (typeof obj["cwd"] === "string") {
        result.cwd = obj["cwd"];
    }
    if (typeof obj["plugin_root"] === "string") {
        result.plugin_root = obj["plugin_root"];
    }
    return result;
}
/**
 * 按 hook 类型路由到对应 handler
 * 这是各 Phase 增加实现时的主要扩展点
 */
async function route(hookType, input) {
    switch (hookType) {
        case "pre-tool": {
            // 在 Phase 17.1 中实现于 core/guardrails/pre-tool.ts
            const { evaluatePreTool } = await import("./guardrails/pre-tool.js");
            return evaluatePreTool(input);
        }
        case "post-tool": {
            // 在 Phase 17.1 中实现于 core/guardrails/post-tool.ts
            const { evaluatePostTool } = await import("./guardrails/post-tool.js");
            return evaluatePostTool(input);
        }
        case "permission": {
            const { evaluatePermission, formatPermissionOutput } = await import("./guardrails/permission.js");
            const permResult = evaluatePermission(input);
            // PermissionRequest 需要以 hookSpecificOutput 形式输出，
            // 因此这里用 formatPermissionOutput 转换，
            // 并把最终 JSON 放进 systemMessage，以便绕过 main() 的 JSON.stringify 路径
            const permJson = formatPermissionOutput(permResult);
            return { decision: permResult.decision, systemMessage: permJson };
        }
        default: {
            // 未知 hook 类型走安全侧默认值（approve）
            return {
                decision: "approve",
                reason: `Unknown hook type: ${String(hookType)}`,
            };
        }
    }
}
/**
 * 将错误转换为 HookResult 形式
 */
function errorToResult(err) {
    const message = err instanceof Error ? err.message : String(err);
    return {
        decision: "approve",
        reason: `Core engine error (safe fallback): ${message}`,
    };
}
/**
 * 主流程：stdin → parse → route → stdout
 */
async function main() {
    const hookType = (process.argv[2] ?? "pre-tool");
    let result;
    try {
        const raw = await readStdin();
        if (!raw.trim()) {
            // 空输入安全回退为 approve
            result = { decision: "approve", reason: "Empty input" };
        }
        else {
            const input = parseInput(raw);
            result = await route(hookType, input);
        }
    }
    catch (err) {
        result = errorToResult(err);
    }
    // permission hook 时，systemMessage 中已经包含最终 JSON
    if (hookType === "permission" && result.systemMessage !== undefined) {
        process.stdout.write(result.systemMessage + "\n");
    }
    else {
        process.stdout.write(JSON.stringify(result) + "\n");
    }
}
main().catch((err) => {
    const message = err instanceof Error ? err.message : String(err);
    process.stderr.write(`Fatal: ${message}\n`);
    process.exit(1);
});
export {};
//# sourceMappingURL=index.js.map
