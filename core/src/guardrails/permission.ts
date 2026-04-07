/**
 * core/src/guardrails/permission.ts
 * PermissionRequest hook 评估函数
 *
 * 将 permission-request.sh 的完整逻辑迁移到 TypeScript。
 * 对安全命令（只读 git、测试命令等）自动放行。
 *
 * 参照元: scripts/permission-request.sh
 */

import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { type HookInput, type HookResult } from "../types.js";

// ============================================================
// PermissionRequest 专用输出格式
// ============================================================

/** PermissionRequest hook 的决策响应 */
interface PermissionResponse {
  hookSpecificOutput: {
    hookEventName: "PermissionRequest";
    decision: {
      behavior: "allow" | "deny";
    };
  };
}

function makeAllow(): PermissionResponse {
  return {
    hookSpecificOutput: {
      hookEventName: "PermissionRequest",
      decision: { behavior: "allow" },
    },
  };
}

// ============================================================
// 包管理器自动放行白名单
// ============================================================

/**
 * 如果存在 .claude/config/allowed-pkg-managers.json 且 allowed: true，
 * 则自动放行 npm/pnpm/yarn 的 test/build/lint 等命令。
 */
function isPkgManagerAllowed(cwd: string): boolean {
  const allowlistPath = join(cwd, ".claude", "config", "allowed-pkg-managers.json");
  if (!existsSync(allowlistPath)) return false;

  try {
    const raw = readFileSync(allowlistPath, "utf-8");
    const data = JSON.parse(raw) as unknown;
    if (typeof data === "object" && data !== null && "allowed" in data) {
      return (data as Record<string, unknown>)["allowed"] === true;
    }
  } catch {
    // JSON 解析错误视为不允许
  }

  return false;
}

// ============================================================
// 安全命令判定
// ============================================================

/**
 * 判定命令字符串是否可以自动放行。
 *
 * security hardening:
 * - 包含管道、重定向、变量展开、命令替换时一律不放行（保守策略）
 * - 只自动放行简单命令
 */
function isSafeCommand(command: string, cwd: string): boolean {
  // 多行命令不放行
  if (command.includes("\n") || command.includes("\r")) return false;

  // 包含 shell 特殊字符（管道、重定向、变量展开、命令替换）时不放行
  if (/[;&|<>`$]/.test(command)) return false;

  // 只读 git 命令始终视为安全
  if (/^git\s+(status|diff|log|branch|rev-parse|show|ls-files)(\s|$)/i.test(command)) {
    return true;
  }

  // JS/TS 测试与校验命令需要检查包管理器白名单
  if (
    /^(npm|pnpm|yarn)\s+(test|run\s+(test|lint|typecheck|build|validate)|lint|typecheck|build)(\s|$)/i.test(
      command
    )
  ) {
    return isPkgManagerAllowed(cwd);
  }

  // Python 测试（无 package.json 风险）
  if (/^(pytest|python\s+-m\s+pytest)(\s|$)/i.test(command)) return true;

  // Go / Rust 测试
  if (/^(go\s+test|cargo\s+test)(\s|$)/i.test(command)) return true;

  return false;
}

// ============================================================
// evaluatePermission: 主导出函数
// ============================================================

/**
 * PermissionRequest hook 的评估函数。
 *
 * Edit/Write 等价于 bypassPermissions，自动放行。
 * Bash 仅对安全命令模式自动放行。
 * 其他情况不特殊处理（默认行为 = 交给用户确认）。
 */
export function evaluatePermission(input: HookInput): HookResult {
  const toolName = input.tool_name;
  const cwd = input.cwd ?? process.cwd();

  // Edit / Write 自动放行（补足 bypassPermissions 模式）
  if (toolName === "Edit" || toolName === "Write" || toolName === "MultiEdit") {
    return _permissionResponseToHookResult(makeAllow());
  }

  // 除 Bash 外走默认逻辑
  if (toolName !== "Bash") {
    return { decision: "approve" };
  }

  // Bash: 取出命令并检查安全性
  const command = input.tool_input["command"];
  if (typeof command !== "string" || command.trim() === "") {
    return { decision: "approve" };
  }

  if (isSafeCommand(command, cwd)) {
    return _permissionResponseToHookResult(makeAllow());
  }

  // 不安全命令走默认逻辑（交给用户确认）
  return { decision: "approve" };
}

/**
 * 将 PermissionResponse 转换为 HookResult。
 *
 * PermissionRequest hook 的输出格式与普通 HookResult 不同，
 * 但在内部类型系统中仍按 HookResult 处理，
 * 并在 index.ts 的 route() 中通过 formatPermissionOutput() 转成正确格式输出到 stdout。
 */
function _permissionResponseToHookResult(response: PermissionResponse): HookResult {
  return {
    decision: "approve",
    systemMessage: JSON.stringify(response),
  };
}

/**
 * 生成 PermissionRequest hook 用的 stdout 输出。
 * 会在 index.ts 的 route() 中，当 hook 类型为 "permission" 时调用。
 */
export function formatPermissionOutput(result: HookResult): string {
  // 如果 systemMessage 里放的是 PermissionResponse JSON，则优先使用它
  if (result.systemMessage !== undefined) {
    try {
      const parsed = JSON.parse(result.systemMessage) as unknown;
      if (
        typeof parsed === "object" &&
        parsed !== null &&
        "hookSpecificOutput" in parsed
      ) {
        return JSON.stringify(parsed);
      }
    } catch {
      // 解析失败时按普通 HookResult 输出
    }
  }

  return JSON.stringify(result);
}
