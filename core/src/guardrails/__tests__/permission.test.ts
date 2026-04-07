/**
 * core/src/guardrails/__tests__/permission.test.ts
 * permission.ts 单元测试
 *
 * 验证 permission-request.sh 的完整逻辑是否已被正确迁移。
 */

import { describe, it, expect, beforeEach, afterEach, vi } from "vitest";
import { existsSync, readFileSync } from "node:fs";
import { evaluatePermission, formatPermissionOutput } from "../permission.js";
import type { HookInput } from "../../types.js";

// mock fs 模块
vi.mock("node:fs");

const mockedExistsSync = vi.mocked(existsSync);
const mockedReadFileSync = vi.mocked(readFileSync);

function makeInput(
  toolName: string,
  toolInput: Record<string, unknown> = {},
  cwd = "/project"
): HookInput {
  const input: HookInput = { tool_name: toolName, tool_input: toolInput };
  input.cwd = cwd;
  return input;
}

beforeEach(() => {
  vi.clearAllMocks();
  // 默认：白名单文件不存在
  mockedExistsSync.mockReturnValue(false);
});

afterEach(() => {
  vi.restoreAllMocks();
});

// ============================================================
// Edit / Write 自动放行
// ============================================================
describe("Edit / Write 自动放行", () => {
  it("自动放行 Edit 工具", () => {
    const result = evaluatePermission(
      makeInput("Edit", { file_path: "/project/src/foo.ts" })
    );
    // 返回 approve，且 systemMessage 中包含 PermissionRequest JSON
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeDefined();
    const parsed = JSON.parse(result.systemMessage!);
    expect(parsed.hookSpecificOutput.decision.behavior).toBe("allow");
  });

  it("自动放行 Write 工具", () => {
    const result = evaluatePermission(
      makeInput("Write", { file_path: "/project/src/bar.ts", content: "" })
    );
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeDefined();
    const parsed = JSON.parse(result.systemMessage!);
    expect(parsed.hookSpecificOutput.decision.behavior).toBe("allow");
  });

  it("自动放行 MultiEdit 工具", () => {
    const result = evaluatePermission(makeInput("MultiEdit"));
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeDefined();
  });
});

// ============================================================
// Bash: 自动放行只读 git 命令
// ============================================================
describe("Bash: 自动放行只读 git 命令", () => {
  const readOnlyGitCmds = [
    "git status",
    "git diff",
    "git log --oneline -5",
    "git branch -a",
    "git rev-parse HEAD",
    "git show HEAD",
    "git ls-files",
  ];

  for (const cmd of readOnlyGitCmds) {
    it(`自动放行 ${cmd}`, () => {
      const result = evaluatePermission(
        makeInput("Bash", { command: cmd })
      );
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeDefined();
      const parsed = JSON.parse(result.systemMessage!);
      expect(parsed.hookSpecificOutput.decision.behavior).toBe("allow");
    });
  }
});

// ============================================================
// Bash: npm/pnpm/yarn — 无白名单时不自动放行（只返回 approve）
// ============================================================
describe("Bash: npm/pnpm/yarn — 无白名单时不自动放行", () => {
  it("没有白名单时，npm test 走默认行为（approve）", () => {
    mockedExistsSync.mockReturnValue(false);
    const result = evaluatePermission(
      makeInput("Bash", { command: "npm test" })
    );
    // 因不属于安全命令，所以只返回 approve，不附带 systemMessage
    expect(result.decision).toBe("approve");
    expect(result.systemMessage).toBeUndefined();
  });
});

// ============================================================
// Bash: npm/pnpm/yarn — 有白名单时自动放行
// ============================================================
describe("Bash: npm/pnpm/yarn — 有白名单时自动放行", () => {
  beforeEach(() => {
    mockedExistsSync.mockReturnValue(true);
    mockedReadFileSync.mockReturnValue(
      JSON.stringify({ allowed: true }) as unknown as Buffer
    );
  });

  const pkgCmds = [
    "npm test",
    "npm run test",
    "npm run lint",
    "npm run typecheck",
    "npm run build",
    "npm run validate",
    "pnpm test",
    "yarn test",
    "yarn lint",
  ];

  for (const cmd of pkgCmds) {
    it(`在有白名单时自动放行 ${cmd}`, () => {
      const result = evaluatePermission(
        makeInput("Bash", { command: cmd })
      );
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeDefined();
      const parsed = JSON.parse(result.systemMessage!);
      expect(parsed.hookSpecificOutput.decision.behavior).toBe("allow");
    });
  }
});

// ============================================================
// Bash: 自动放行 Python / Go / Rust 测试
// ============================================================
describe("Bash: 自动放行 Python / Go / Rust 测试", () => {
  const safeCmds = [
    "pytest",
    "pytest -v",
    "python -m pytest",
    "go test ./...",
    "cargo test",
  ];

  for (const cmd of safeCmds) {
    it(`自动放行 ${cmd}`, () => {
      const result = evaluatePermission(
        makeInput("Bash", { command: cmd })
      );
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeDefined();
    });
  }
});

// ============================================================
// Bash: 含 shell 特殊字符的命令不自动放行
// ============================================================
describe("Bash: 含 shell 特殊字符的命令不自动放行", () => {
  const dangerousCmds = [
    "git status | grep modified",
    "npm test && git push",
    "npm test; echo done",
    "echo $HOME",
    "cat file > output",
    "cmd `dangerous`",
  ];

  for (const cmd of dangerousCmds) {
    it(`"${cmd}" 走默认行为（只返回 approve）`, () => {
      const result = evaluatePermission(
        makeInput("Bash", { command: cmd })
      );
      // 保守策略：只返回 approve，但不会附带表示自动放行的 systemMessage
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeUndefined();
    });
  }
});

// ============================================================
// Bash: 其他工具走默认逻辑
// ============================================================
describe("其他工具走默认逻辑", () => {
  const otherTools = ["Read", "Glob", "Grep", "Task", "Skill"];

  for (const tool of otherTools) {
    it(`${tool} 走默认行为（approve）`, () => {
      const result = evaluatePermission(makeInput(tool));
      expect(result.decision).toBe("approve");
      expect(result.systemMessage).toBeUndefined();
    });
  }
});

// ============================================================
// formatPermissionOutput
// ============================================================
describe("formatPermissionOutput", () => {
  it("能正确输出包含 PermissionResponse JSON 的 systemMessage", () => {
    const result = evaluatePermission(
      makeInput("Edit", { file_path: "/project/src/foo.ts" })
    );
    const output = formatPermissionOutput(result);
    const parsed = JSON.parse(output);
    expect(parsed.hookSpecificOutput.hookEventName).toBe("PermissionRequest");
    expect(parsed.hookSpecificOutput.decision.behavior).toBe("allow");
  });

  it("当 systemMessage 不存在时输出普通 HookResult", () => {
    const result = evaluatePermission(makeInput("Bash", { command: "rm -rf /" }));
    const output = formatPermissionOutput(result);
    const parsed = JSON.parse(output);
    expect(parsed.decision).toBe("approve");
  });
});
