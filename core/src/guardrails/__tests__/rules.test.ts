/**
 * core/src/guardrails/__tests__/rules.test.ts
 * GUARD_RULES 声明式 guard 规则表的单元测试
 *
 * 验证 pretooluse-guard.sh 中的各条规则是否被正确迁移到 TypeScript。
 * 覆盖率目标：90%+
 */

import { describe, it, expect } from "vitest";
import { GUARD_RULES, evaluateRules } from "../rules.js";
import type { RuleContext, HookInput } from "../../types.js";

// ============================================================
// 测试辅助函数
// ============================================================

function makeCtx(
  toolName: string,
  toolInput: Record<string, unknown> = {},
  overrides: Partial<Omit<RuleContext, "input">> = {}
): RuleContext {
  const input: HookInput = { tool_name: toolName, tool_input: toolInput };
  return {
    input,
    projectRoot: "/project",
    workMode: false,
    codexMode: false,
    breezingRole: null,
    ...overrides,
  };
}

// ============================================================
// R01: 阻止 sudo
// ============================================================
describe("R01: 阻止 sudo", () => {
  it("应阻止 sudo rm -rf /", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "sudo rm -rf /" })
    );
    expect(result.decision).toBe("deny");
  });

  it("应阻止 sudo apt-get install", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "sudo apt-get install vim" })
    );
    expect(result.decision).toBe("deny");
  });

  it("不应阻止不含 sudo 前缀的普通命令", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "nosudo echo test" })
    );
    expect(result.decision).toBe("approve");
  });

  it("不应阻止不含 sudo 的 Bash 命令", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "ls -la" })
    );
    expect(result.decision).toBe("approve");
  });

  it("不应应用到 Write 工具", () => {
    // R01 仅针对 Bash
    const rule = GUARD_RULES.find((r) => r.id === "R01:no-sudo")!;
    const result = rule.evaluate(
      makeCtx("Write", { file_path: "/project/sudo.ts" })
    );
    expect(result).toBeNull();
  });
});

// ============================================================
// R02: 阻止写入受保护路径
// ============================================================
describe("R02: 阻止写入受保护路径", () => {
  const protectedPaths = [
    ".git/config",
    "/project/.git/HEAD",
    ".env",
    "/project/.env",
    "/home/user/.env.local",
    "credentials.pem",
    "private.key",
    "id_rsa",
    "id_ed25519",
    "/home/user/.ssh/id_ecdsa",
  ];

  for (const path of protectedPaths) {
    it(`应阻止向 ${path} 执行 Write`, () => {
      const result = evaluateRules(
        makeCtx("Write", { file_path: path })
      );
      expect(result.decision).toBe("deny");
    });

    it(`应阻止向 ${path} 执行 Edit`, () => {
      const result = evaluateRules(
        makeCtx("Edit", { file_path: path })
      );
      expect(result.decision).toBe("deny");
    });
  }

  it("不应阻止普通源码文件的 Write", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/project/src/index.ts" })
    );
    expect(result.decision).toBe("approve");
  });

  it("R02 不应应用到 Bash 工具", () => {
    const rule = GUARD_RULES.find((r) => r.id === "R02:no-write-protected-paths")!;
    const result = rule.evaluate(
      makeCtx("Bash", { command: "echo hello > .env" })
    );
    expect(result).toBeNull();
  });
});

// ============================================================
// R03: 阻止 Bash 向受保护路径写入
// ============================================================
describe("R03: 阻止 Bash 向受保护路径写入", () => {
  const dangerousBashCmds = [
    'echo "SECRET=foo" > .env',
    'echo "key" > .env.local',
    "cat token.txt > .git/config",
    "tee .git/hooks/pre-commit",
    "cat private.key > backup.key",
  ];

  for (const cmd of dangerousBashCmds) {
    it(`应阻止 ${cmd}`, () => {
      const result = evaluateRules(makeCtx("Bash", { command: cmd }));
      expect(result.decision).toBe("deny");
    });
  }

  it("不应阻止安全的 Bash 命令", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "echo hello" })
    );
    expect(result.decision).toBe("approve");
  });
});

// ============================================================
// R04: 确认写入项目外路径
// ============================================================
describe("R04: 确认写入项目外路径", () => {
  it("项目外绝对路径上的 Write 应返回 ask", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/tmp/output.txt" }, { projectRoot: "/project" })
    );
    expect(result.decision).toBe("ask");
  });

  it("项目外绝对路径上的 Edit 应返回 ask", () => {
    const result = evaluateRules(
      makeCtx("Edit", { file_path: "/home/user/outside.ts" }, { projectRoot: "/project" })
    );
    expect(result.decision).toBe("ask");
  });

  it("项目内绝对路径不应返回 ask", () => {
    const result = evaluateRules(
      makeCtx(
        "Write",
        { file_path: "/project/src/foo.ts" },
        { projectRoot: "/project" }
      )
    );
    expect(result.decision).toBe("approve");
  });

  it("应将相对路径视为项目内路径", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "src/foo.ts" })
    );
    expect(result.decision).toBe("approve");
  });

  it("work 模式下不应确认项目外写入", () => {
    const result = evaluateRules(
      makeCtx(
        "Write",
        { file_path: "/tmp/output.txt" },
        { workMode: true, projectRoot: "/project" }
      )
    );
    // R04 在 workMode 下会跳过，随后由后续规则返回 approve
    expect(result.decision).toBe("approve");
  });
});

// ============================================================
// R05: 确认 rm -rf
// ============================================================
describe("R05: 确认 rm -rf", () => {
  const rmRfCmds = [
    "rm -rf /tmp/work",
    "rm -fr /tmp/work",
    "rm --recursive /tmp/work",
    "rm -rf ~/Downloads/old",
  ];

  for (const cmd of rmRfCmds) {
    it(`${cmd} 应返回 ask`, () => {
      const result = evaluateRules(makeCtx("Bash", { command: cmd }));
      expect(result.decision).toBe("ask");
    });
  }

  it("work 模式下不应确认 rm -rf", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "rm -rf /tmp/work" }, { workMode: true })
    );
    // R05 在 workMode 下会跳过，继续到 R06（未命中，因此 approve）
    expect(result.decision).toBe("approve");
  });

  it("不应阻止普通 rm -f", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "rm -f /tmp/test.log" })
    );
    expect(result.decision).toBe("approve");
  });
});

// ============================================================
// R06: 阻止 git push --force
// ============================================================
describe("R06: 阻止 git push --force", () => {
  const forcePushCmds = [
    "git push --force",
    "git push --force-with-lease",
    "git push origin main --force",
    "git push -f",
    "git push origin main -f",
  ];

  for (const cmd of forcePushCmds) {
    it(`应阻止 ${cmd}`, () => {
      const result = evaluateRules(makeCtx("Bash", { command: cmd }));
      expect(result.decision).toBe("deny");
    });
  }

  it("不应阻止普通 git push", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git push origin feature/login" })
    );
    expect(result.decision).toBe("approve");
  });

  it("即使在 work 模式下也应阻止 force push（无例外）", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git push --force" }, { workMode: true })
    );
    expect(result.decision).toBe("deny");
  });
});

// ============================================================
// R10: 阻止 Git 绕过标志
// ============================================================
describe("R10: 阻止 Git 绕过标志", () => {
  it("应阻止 --no-verify", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git commit --no-verify -m 'test'" })
    );
    expect(result.decision).toBe("deny");
  });

  it("应阻止 --no-gpg-sign", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git commit --no-gpg-sign -m 'test'" })
    );
    expect(result.decision).toBe("deny");
  });
});

// ============================================================
// R11: 阻止对受保护分支执行 git reset --hard
// ============================================================
describe("R11: 阻止对受保护分支执行 git reset --hard", () => {
  const dangerousResetCmds = [
    "git reset --hard main",
    "git reset --hard master",
    "git reset --hard origin/main",
  ];

  for (const cmd of dangerousResetCmds) {
    it(`应阻止 ${cmd}`, () => {
      const result = evaluateRules(makeCtx("Bash", { command: cmd }));
      expect(result.decision).toBe("deny");
    });
  }
});

// ============================================================
// R12: 对受保护分支直接 push 给出警告
// ============================================================
describe("R12: 对受保护分支直接 push 给出警告", () => {
  it("git push origin main 应返回 approve + systemMessage", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git push origin main" })
    );
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeTruthy();
    expect(result.systemMessage).toContain("main");
  });

  it("git push upstream master 应返回 approve + systemMessage", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git push upstream master" })
    );
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeTruthy();
    expect(result.systemMessage).toContain("master");
  });
});

// ============================================================
// R13: 关键文件变更警告
// ============================================================
describe("R13: 关键文件变更警告", () => {
  const protectedPaths = [
    "package.json",
    "Dockerfile",
    "docker-compose.yml",
    ".github/workflows/ci.yml",
    "schema.prisma",
    "wrangler.toml",
    "index.html",
  ];

  for (const path of protectedPaths) {
    it(`${path} 的 Write 应返回 approve + systemMessage`, () => {
      const result = evaluateRules(
        makeCtx("Write", { file_path: path })
      );
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeTruthy();
      expect(result.systemMessage).toContain(path);
    });
  }

  it("普通源码文件变更不应给出警告", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "src/index.ts" })
    );
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeUndefined();
  });
});

// ============================================================
// R07: Codex 模式下阻止 Write/Edit
// ============================================================
describe("R07: Codex 模式下阻止 Write/Edit", () => {
  it("应阻止 Codex 模式下的 Write", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/project/src/foo.ts" }, { codexMode: true })
    );
    expect(result.decision).toBe("deny");
  });

  it("应阻止 Codex 模式下的 Edit", () => {
    const result = evaluateRules(
      makeCtx("Edit", { file_path: "/project/src/foo.ts" }, { codexMode: true })
    );
    expect(result.decision).toBe("deny");
  });

  it("普通模式下不应阻止 Write", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/project/src/foo.ts" }, { codexMode: false })
    );
    expect(result.decision).toBe("approve");
  });

  it("Codex 模式下的 Bash 不应被阻止（R07 的 toolPattern 仅包含 Write/Edit）", () => {
    // R07 的 toolPattern 仅为 /^(?:Write|Edit|MultiEdit)$/
    // evaluateRules 会检查 toolPattern，因此 Bash 不会命中 R07
    const result = evaluateRules(
      makeCtx("Bash", { command: "ls" }, { codexMode: true })
    );
    expect(result.decision).toBe("approve");
  });
});

// ============================================================
// R08: Breezing reviewer 角色保护
// ============================================================
describe("R08: Breezing reviewer 角色保护", () => {
  it("应阻止 reviewer 角色下的 Write", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/project/src/foo.ts" }, { breezingRole: "reviewer" })
    );
    expect(result.decision).toBe("deny");
  });

  it("应阻止 reviewer 角色下的 Edit", () => {
    const result = evaluateRules(
      makeCtx("Edit", { file_path: "/project/src/foo.ts" }, { breezingRole: "reviewer" })
    );
    expect(result.decision).toBe("deny");
  });

  it("应阻止 reviewer 角色下的 git commit", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git commit -m 'test'" }, { breezingRole: "reviewer" })
    );
    expect(result.decision).toBe("deny");
  });

  it("应阻止 reviewer 角色下的 git push", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "git push origin main" }, { breezingRole: "reviewer" })
    );
    expect(result.decision).toBe("deny");
  });

  it("reviewer 角色下的 ls 不应被阻止（只读命令）", () => {
    const rule = GUARD_RULES.find((r) => r.id === "R08:breezing-reviewer-no-write")!;
    const result = rule.evaluate(
      makeCtx("Bash", { command: "ls -la" }, { breezingRole: "reviewer" })
    );
    // 不匹配 prohibited 模式，因此返回 null
    expect(result).toBeNull();
  });

  it("非 reviewer 角色时不应阻止", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/project/src/foo.ts" }, { breezingRole: "implementer" })
    );
    expect(result.decision).toBe("approve");
  });

  it("没有角色时不应阻止", () => {
    const result = evaluateRules(
      makeCtx("Write", { file_path: "/project/src/foo.ts" }, { breezingRole: null })
    );
    expect(result.decision).toBe("approve");
  });
});

// ============================================================
// R09: 读取敏感文件时给出警告（approve + systemMessage）
// ============================================================
describe("R09: 读取敏感文件时给出警告", () => {
  const secretPaths = [
    ".env",
    "id_rsa",
    "private.pem",
    "server.key",
    "secrets/api.json",
  ];

  for (const path of secretPaths) {
    it(`${path} 的 Read 应返回 approve + systemMessage`, () => {
      const result = evaluateRules(
        makeCtx("Read", { file_path: path })
      );
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeDefined();
      expect(result.systemMessage).toContain(path);
    });
  }

  it("普通源码文件的 Read 不应给出警告", () => {
    const result = evaluateRules(
      makeCtx("Read", { file_path: "src/index.ts" })
    );
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeUndefined();
  });
});

// ============================================================
// evaluateRules：集成测试
// ============================================================
describe("evaluateRules: 集成测试", () => {
  it("当 tool_input.command 不是字符串时应跳过规则", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: 12345 })
    );
    expect(result.decision).toBe("approve");
  });

  it("当没有任何规则命中时应返回 approve", () => {
    const result = evaluateRules(
      makeCtx("Bash", { command: "echo hello" })
    );
    expect(result.decision).toBe("approve");
  });

  it("Codex MCP 工具不应套用 Bash 规则", () => {
    // mcp__codex__* 不在 GUARD_RULES 中（不属于 rules.ts 的处理范围）
    // 会在 index.ts 中单独拦截
    const result = evaluateRules(
      makeCtx("mcp__codex__exec", { input: "ls" })
    );
    expect(result.decision).toBe("approve");
  });

  it("当 R01 与 R05 同时命中时，应优先采用 R01（sudo）", () => {
    // sudo + rm -rf 命令会先命中 R01
    const result = evaluateRules(
      makeCtx("Bash", { command: "sudo rm -rf /" })
    );
    expect(result.decision).toBe("deny");
    // 如果是 deny，则应包含 R01 的说明
    expect(result.reason).toContain("sudo");
  });
});
