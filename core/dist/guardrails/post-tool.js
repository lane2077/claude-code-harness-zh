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
import { detectTestTampering } from "./tampering.js";
// ============================================================
// 安全模式检测（由 posttooluse-security-review.sh 迁移）
// ============================================================
/**
 * 检测写入代码中的安全风险模式。
 * 如果命中，则把警告附加到 systemMessage 中（不阻断）。
 */
function detectSecurityRisks(input) {
    const toolInput = input.tool_input;
    const content = typeof toolInput["content"] === "string"
        ? toolInput["content"]
        : typeof toolInput["new_string"] === "string"
            ? toolInput["new_string"]
            : null;
    if (content === null)
        return [];
    const warnings = [];
    const securityPatterns = [
        {
            pattern: /process\.env\.[A-Z_]+.*(?:password|secret|key|token)/i,
            message: "可能把机密信息从环境变量直接内嵌进了字符串",
        },
        {
            pattern: /eval\s*\(\s*(?:request|req|input|param|query)/i,
            message: "检测到把用户输入传给 eval() 的代码（存在 RCE 风险）",
        },
        {
            pattern: /exec\s*\(\s*`[^`]*\$\{/,
            message: "检测到把模板字符串传给 exec() 的代码（存在命令注入风险）",
        },
        {
            pattern: /innerHTML\s*=\s*(?:.*\+.*|`[^`]*\$\{)/,
            message: "检测到把用户输入写入 innerHTML 的代码（存在 XSS 风险）",
        },
        {
            pattern: /(?:password|passwd|secret|api_key|apikey)\s*=\s*["'][^"']{8,}["']/i,
            message: "检测到硬编码的机密信息（密码 / API Key）",
        },
    ];
    for (const { pattern, message } of securityPatterns) {
        if (pattern.test(content)) {
            warnings.push(message);
        }
    }
    return warnings;
}
// ============================================================
// PostToolUse 统一入口
// ============================================================
/**
 * PostToolUse hook 的入口。
 * 并行执行多个检测器，并把警告合并后返回。
 */
export async function evaluatePostTool(input) {
    // 仅对 Write / Edit / MultiEdit 做详细检查
    const isWriteOp = ["Write", "Edit", "MultiEdit"].includes(input.tool_name);
    if (!isWriteOp) {
        return { decision: "approve" };
    }
    // 并行执行（通过 Promise.allSettled 保证单项失败不影响整体）
    const [tamperingResult, securityWarnings] = await Promise.allSettled([
        Promise.resolve(detectTestTampering(input)),
        Promise.resolve(detectSecurityRisks(input)),
    ]);
    const systemMessages = [];
    // 收集篡改检测警告
    if (tamperingResult.status === "fulfilled" &&
        tamperingResult.value.systemMessage) {
        systemMessages.push(tamperingResult.value.systemMessage);
    }
    // 收集安全警告
    if (securityWarnings.status === "fulfilled" &&
        securityWarnings.value.length > 0) {
        const secLines = securityWarnings.value
            .map((w) => `- ${w}`)
            .join("\n");
        systemMessages.push(`[Harness v3] 检测到安全风险:\n${secLines}`);
    }
    if (systemMessages.length === 0) {
        return { decision: "approve" };
    }
    return {
        decision: "approve",
        systemMessage: systemMessages.join("\n\n---\n\n"),
    };
}
//# sourceMappingURL=post-tool.js.map
