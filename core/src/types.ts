/**
 * core/src/types.ts
 * Shared type definitions for Harness v3.
 *
 * Defines the stdin/stdout JSON schema used by Claude Code hooks
 * and the internal types used by the guardrail engine.
 */

// ============================================================
// Hook I/O types (Claude Code Hooks protocol)
// ============================================================

/** Input for PreToolUse / PostToolUse hooks. */
export interface HookInput {
  /** Name of the tool being executed (for example: "Bash", "Write"). */
  tool_name: string;
  /** Input parameters passed to the tool. */
  tool_input: Record<string, unknown>;
  /** Session ID provided by Claude Code. */
  session_id?: string;
  /** Current working directory. */
  cwd?: string;
  /** Plugin root directory. */
  plugin_root?: string;
}

/** Action returned by a hook. */
export type HookDecision = "approve" | "deny" | "ask";

/** Hook output following the Claude Code Hooks protocol. */
export interface HookResult {
  /** Whether the action is approved, denied, or requires asking. */
  decision: HookDecision;
  /** User-facing explanation. */
  reason?: string;
  /** Additional system context passed back to Claude. */
  systemMessage?: string;
}

// ============================================================
// Guardrail types
// ============================================================

/** Evaluation context for guard rules. */
export interface RuleContext {
  input: HookInput;
  projectRoot: string;
  workMode: boolean;
  codexMode: boolean;
  breezingRole: string | null;
}

/** Definition of a single guard rule. */
export interface GuardRule {
  /** Rule identifier used for logging and debugging. */
  id: string;
  /** Tool-name pattern the rule applies to. */
  toolPattern: RegExp;
  /** Rule evaluator. Returns null when the rule does not match. */
  evaluate: (ctx: RuleContext) => HookResult | null;
}

// ============================================================
// Signal types (inter-agent communication)
// ============================================================

/** Types of signals exchanged between agents. */
export type SignalType =
  | "task_completed"
  | "task_failed"
  | "teammate_idle"
  | "session_start"
  | "session_end"
  | "stop_failure"
  | "request_review";

/** Signal exchanged between agents. */
export interface Signal {
  type: SignalType;
  /** Source session ID. */
  from_session_id: string;
  /** Target session ID; omitted for broadcast. */
  to_session_id?: string;
  /** Signal payload. */
  payload: Record<string, unknown>;
  /** Timestamp in ISO 8601 format. */
  timestamp: string;
}

// ============================================================
// Task failure types
// ============================================================

/** Severity of a task failure. */
export type FailureSeverity = "warning" | "error" | "critical";

/** Task failure event. */
export interface TaskFailure {
  /** Identifier of the failed task. */
  task_id: string;
  /** Failure severity. */
  severity: FailureSeverity;
  /** Failure message. */
  message: string;
  /** Stack trace or detailed information. */
  detail?: string;
  /** Timestamp in ISO 8601 format. */
  timestamp: string;
  /** Attempt count. */
  attempt: number;
}

// ============================================================
// Session-state types
// ============================================================

/** Session execution mode. */
export type SessionMode = "normal" | "work" | "codex" | "breezing";

/** Session state. */
export interface SessionState {
  session_id: string;
  mode: SessionMode;
  project_root: string;
  started_at: string;
  /** Context payload for work/breezing modes. */
  context?: Record<string, unknown>;
}
