/**
 * core/src/guardrails/rules.ts
 * Harness v3 声明式 guard 规则表
 *
 * 将 pretooluse-guard.sh 的全部规则迁移为具备 TypeScript 类型安全的声明式表。
 * 每个 GuardRule 都由条件（toolPattern + evaluate）和动作（HookResult）组成。
 */

import type { GuardRule, HookResult, RuleContext } from "../types.js";

// ============================================================
// 辅助函数
// ============================================================

/** 判断文件路径是否属于受保护路径 */
function isProtectedPath(filePath: string): boolean {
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

/** 判断文件路径是否位于项目根目录之下 */
function isUnderProjectRoot(filePath: string, projectRoot: string): boolean {
  const root = projectRoot.endsWith("/") ? projectRoot : `${projectRoot}/`;
  return filePath.startsWith(root) || filePath === projectRoot;
}

/** 从 Bash 命令字符串中检测危险的 rm -rf 模式 */
function hasDangerousRmRf(command: string): boolean {
  // 检测带有 -rf 或 -fr 标志的 rm 命令
  // 注意：不包含 -r 的 rm -f 不在此范围内
  if (/\brm\s+(?:[^\s]*\s+)*-(?=[^-]*r)[rf]+\b/.test(command)) return true;
  if (/\brm\s+--recursive\b/.test(command)) return true;
  return false;
}

/** 检测 git push --force 模式 */
function hasForcePush(command: string): boolean {
  return /\bgit\s+push\b.*--force(?:-with-lease)?\b/.test(command) ||
    /\bgit\s+push\b.*-f\b/.test(command);
}

/** 检测 sudo 的使用 */
function hasSudo(command: string): boolean {
  return /(?:^|\s)sudo\s/.test(command);
}

/** 去掉 Bash token 首尾的引号 */
function normalizeGitToken(token: string): string {
  return token.replace(/^['"]|['"]$/g, "");
}

/** 检测 `--no-verify` / `--no-gpg-sign` 的使用 */
function hasDangerousGitBypassFlag(command: string): boolean {
  return /(?:^|\s)--no-verify(?:\s|$)/.test(command) ||
    /(?:^|\s)--no-gpg-sign(?:\s|$)/.test(command);
}

/** 检测对受保护分支执行 `git reset --hard` */
function hasProtectedBranchResetHard(command: string): boolean {
  const tokens = command.trim().split(/\s+/).map(normalizeGitToken);
  const resetIndex = tokens.indexOf("reset");
  if (resetIndex === -1) return false;
  if (!tokens.includes("--hard")) return false;

  const isProtectedBranchRef = (ref: string): boolean =>
    /^(?:origin\/|upstream\/)?(?:refs\/heads\/)?(?:main|master)(?:[~^]\d+)?$/.test(normalizeGitToken(ref));

  return tokens.slice(resetIndex + 1).some((token) => !token.startsWith("-") && isProtectedBranchRef(token));
}

/** 检测向受保护分支直接 push */
function hasDirectPushToProtectedBranch(command: string): boolean {
  if (!/\bgit\s+push\b/.test(command)) return false;

  const tokens = command.trim().split(/\s+/);
  const pushIndex = tokens.indexOf("push");
  if (pushIndex === -1) return false;

  const args = tokens.slice(pushIndex + 1).filter((token) => !token.startsWith("-"));
  if (args.length === 0) return false;

  const isProtectedBranchRef = (ref: string): boolean =>
    /^(?:origin\/|upstream\/)?(?:refs\/heads\/)?(?:main|master)(?:[~^]\d+)?$/.test(normalizeGitToken(ref));

  for (const arg of args) {
    if (isProtectedBranchRef(arg)) return true;

    const refspecParts = arg.split(":");
    if (refspecParts.length === 2 && typeof refspecParts[1] === "string" && isProtectedBranchRef(refspecParts[1])) {
      return true;
    }
  }

  return false;
}

/** 检测对关键文件的写入，并作为警告对象处理 */
function isProtectedReviewPath(filePath: string): boolean {
  const protected_patterns = [
    /(?:^|\/)package\.json$/,
    /(?:^|\/)Dockerfile$/,
    /(?:^|\/)docker-compose\.yml$/,
    /(?:^|\/)\.github\/workflows\/[^/]+$/,
    /(?:^|\/)schema\.prisma$/,
    /(?:^|\/)wrangler\.toml$/,
    /(?:^|\/)index\.html$/,
  ];
  return protected_patterns.some((p) => p.test(filePath));
}

// ============================================================
// guard 规则表
// ============================================================

export const GUARD_RULES: readonly GuardRule[] = [
  // ------------------------------------------------------------------
  // R01: 阻止 sudo（Bash）
  // ------------------------------------------------------------------
  {
    id: "R01:no-sudo",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      if (!hasSudo(command)) return null;
      return {
        decision: "deny",
        reason: "禁止使用 sudo。如确有需要，请请求用户手动执行。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R02: 阻止写入受保护路径（Write / Edit / Bash）
  // ------------------------------------------------------------------
  {
    id: "R02:no-write-protected-paths",
    toolPattern: /^(?:Write|Edit|MultiEdit)$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const filePath = ctx.input.tool_input["file_path"];
      if (typeof filePath !== "string") return null;
      if (!isProtectedPath(filePath)) return null;
      return {
        decision: "deny",
        reason: `禁止写入受保护路径：${filePath}`,
      };
    },
  },

  // ------------------------------------------------------------------
  // R03: 阻止 Bash 写入受保护路径（echo 重定向 / tee 等）
  // ------------------------------------------------------------------
  {
    id: "R03:no-bash-write-protected-paths",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      // 检测 echo > .env、tee .git/config 等写法
      // 也检测在 '>>' / '>' 后带空格再接受保护路径的模式
      const writePatterns = [
        /(?:>>?|tee)\s+\S*\.env\b/,
        /(?:>>?|tee)\s+\S*\.env\./,
        /(?:>>?|tee)\s+\S*\.git\//,
        /(?:>>?|tee)\s+\S*id_rsa\b/,
        /(?:>>?|tee)\s+\S*id_ed25519\b/,
        /(?:>>?|tee)\s+\S*\.pem\b/,
        /(?:>>?|tee)\s+\S*\.key\b/,
      ];
      if (!writePatterns.some((p) => p.test(command))) return null;
      return {
        decision: "deny",
        reason: "禁止通过 shell 向受保护文件写入内容。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R04: 确认写入项目外路径（work 模式下跳过）
  // ------------------------------------------------------------------
  {
    id: "R04:confirm-write-outside-project",
    toolPattern: /^(?:Write|Edit|MultiEdit)$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const filePath = ctx.input.tool_input["file_path"];
      if (typeof filePath !== "string") return null;
      // 相对路径视为项目内路径
      if (!filePath.startsWith("/")) return null;
      if (isUnderProjectRoot(filePath, ctx.projectRoot)) return null;
      // work 模式下跳过确认
      if (ctx.workMode) return null;
      return {
        decision: "ask",
        reason: `即将写入项目根目录之外的路径：${filePath}\n是否允许？`,
      };
    },
  },

  // ------------------------------------------------------------------
  // R05: 确认 rm -rf（work 模式可跳过）
  // ------------------------------------------------------------------
  {
    id: "R05:confirm-rm-rf",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      if (!hasDangerousRmRf(command)) return null;
      // 如果 work 模式允许绕过，则跳过确认
      if (ctx.workMode) return null;
      return {
        decision: "ask",
        reason: `检测到危险删除命令：\n${command}\n是否执行？`,
      };
    },
  },

  // ------------------------------------------------------------------
  // R06: 阻止 git push --force（work 模式下也无例外）
  // ------------------------------------------------------------------
  {
    id: "R06:no-force-push",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      if (!hasForcePush(command)) return null;
      return {
        decision: "deny",
        reason: "禁止执行 git push --force。不允许进行破坏历史的操作。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R07: Codex 模式下阻止 Write/Edit
  // Claude 负责 PM 角色，具体实现应委托给 Codex Worker
  // ------------------------------------------------------------------
  {
    id: "R07:codex-mode-no-write",
    toolPattern: /^(?:Write|Edit|MultiEdit)$/,
    evaluate(ctx: RuleContext): HookResult | null {
      // 仅针对 Write / Edit / MultiEdit（不包含 Bash）
      if (!["Write", "Edit", "MultiEdit"].includes(ctx.input.tool_name)) {
        return null;
      }
      if (!ctx.codexMode) return null;
      return {
        decision: "deny",
        reason: "在 Codex 模式中，Claude 不能直接写文件。请将实现委托给 Codex Worker（codex exec）。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R08: Breezing 角色保护：reviewer 不可执行 Write/Edit
  // ------------------------------------------------------------------
  {
    id: "R08:breezing-reviewer-no-write",
    toolPattern: /^(?:Write|Edit|MultiEdit|Bash)$/,
    evaluate(ctx: RuleContext): HookResult | null {
      if (ctx.breezingRole !== "reviewer") return null;
      // Bash 仅允许只读命令（是否拦截由脚本侧判断）
      if (ctx.input.tool_name === "Bash") {
        const command = ctx.input.tool_input["command"];
        if (typeof command !== "string") return null;
        // 禁止 git commit / git push / rm / mv 等命令
        const prohibited = [
          /\bgit\s+(?:commit|push|reset|checkout|merge|rebase)\b/,
          /\brm\s+/,
          /\bmv\s+/,
          /\bcp\s+.*-r\b/,
        ];
        if (!prohibited.some((p) => p.test(command))) return null;
      }
      return {
        decision: "deny",
        reason: "Breezing reviewer 角色不能执行文件写入或数据修改命令。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R09: 限制访问可能包含敏感信息的文件（Read 仅警告）
  // ------------------------------------------------------------------
  {
    id: "R09:warn-secret-file-read",
    toolPattern: /^Read$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const filePath = ctx.input.tool_input["file_path"];
      if (typeof filePath !== "string") return null;
      const secretPatterns = [/\.env$/, /id_rsa$/, /\.pem$/, /\.key$/, /secrets?\//];
      if (!secretPatterns.some((p) => p.test(filePath))) return null;
      return {
        decision: "approve",
        systemMessage: `警告：你正在读取可能包含敏感信息的文件：${filePath}`,
      };
    },
  },

  // ------------------------------------------------------------------
  // R10: 阻止 Bash 中使用 `--no-verify` / `--no-gpg-sign`
  // ------------------------------------------------------------------
  {
    id: "R10:no-git-bypass-flags",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      if (!hasDangerousGitBypassFlag(command)) return null;
      return {
        decision: "deny",
        reason: "禁止使用 --no-verify / --no-gpg-sign。不要绕过 hook 或签名校验。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R11: 阻止对受保护分支执行 `git reset --hard`
  // ------------------------------------------------------------------
  {
    id: "R11:no-reset-hard-protected-branch",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      if (!hasProtectedBranchResetHard(command)) return null;
      return {
        decision: "deny",
        reason: "禁止对受保护分支执行 git reset --hard。请使用不会破坏历史的方法。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R12: 对受保护分支直接 push 时给出警告
  // ------------------------------------------------------------------
  {
    id: "R12:warn-direct-push-protected-branch",
    toolPattern: /^Bash$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const command = ctx.input.tool_input["command"];
      if (typeof command !== "string") return null;
      if (!hasDirectPushToProtectedBranch(command)) return null;
      return {
        decision: "approve",
        systemMessage: "警告：检测到直接 push 到 main/master。建议通过 feature branch 流程提交。",
      };
    },
  },

  // ------------------------------------------------------------------
  // R13: 关键文件变更警告（Write / Edit / MultiEdit）
  // ------------------------------------------------------------------
  {
    id: "R13:warn-protected-review-paths",
    toolPattern: /^(?:Write|Edit|MultiEdit)$/,
    evaluate(ctx: RuleContext): HookResult | null {
      const filePath = ctx.input.tool_input["file_path"];
      if (typeof filePath !== "string") return null;
      if (!isProtectedReviewPath(filePath)) return null;
      return {
        decision: "approve",
        systemMessage: `警告：检测到对关键文件的修改：${filePath}`,
      };
    },
  },
];

/**
 * 按顺序评估全部规则，并返回首个命中规则的 HookResult。
 * 如果没有任何规则命中，则返回 approve。
 */
export function evaluateRules(ctx: RuleContext): HookResult {
  const toolName = ctx.input.tool_name;

  for (const rule of GUARD_RULES) {
    if (!rule.toolPattern.test(toolName)) continue;
    const result = rule.evaluate(ctx);
    if (result !== null) return result;
  }

  return { decision: "approve" };
}
