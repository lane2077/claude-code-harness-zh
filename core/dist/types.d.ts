/**
 * core/src/types.ts
 * Harness v3 共享类型定义
 *
 * 定义 Claude Code Hooks 使用的 stdin/stdout JSON schema，
 * 以及 guardrail 引擎内部使用的类型。
 */
/** PreToolUse / PostToolUse hook 的输入 */
export interface HookInput {
    /** 即将执行的工具名（例如 "Bash"、"Write"） */
    tool_name: string;
    /** 传给工具的输入参数 */
    tool_input: Record<string, unknown>;
    /** 会话 ID（由 Claude Code 设置） */
    session_id?: string;
    /** 当前工作目录 */
    cwd?: string;
    /** 插件根目录 */
    plugin_root?: string;
}
/** hook 返回的动作 */
export type HookDecision = "approve" | "deny" | "ask";
/** hook 输出（遵循 Claude Code Hooks 协议） */
export interface HookResult {
    /** 是批准、拒绝，还是要求询问用户 */
    decision: HookDecision;
    /** 面向用户的说明消息 */
    reason?: string;
    /** 传给 Claude 的附加上下文（systemMessage） */
    systemMessage?: string;
}
/** guard 规则的评估上下文 */
export interface RuleContext {
    input: HookInput;
    projectRoot: string;
    workMode: boolean;
    codexMode: boolean;
    breezingRole: string | null;
}
/** 单条 guard 规则定义 */
export interface GuardRule {
    /** 规则标识（用于日志与调试） */
    id: string;
    /** 此规则适用的工具名模式（正则表达式） */
    toolPattern: RegExp;
    /** 评估规则的函数；若不匹配则返回 null */
    evaluate: (ctx: RuleContext) => HookResult | null;
}
/** 代理之间交换的信号类型 */
export type SignalType = "task_completed" | "task_failed" | "teammate_idle" | "session_start" | "session_end" | "stop_failure" | "request_review";
/** 代理间信号 */
export interface Signal {
    type: SignalType;
    /** 来源会话 ID */
    from_session_id: string;
    /** 目标会话 ID（省略时表示广播） */
    to_session_id?: string;
    /** 信号载荷 */
    payload: Record<string, unknown>;
    /** 送信時刻（ISO 8601） */
    timestamp: string;
}
/** 任务失败严重度 */
export type FailureSeverity = "warning" | "error" | "critical";
/** 任务失败事件 */
export interface TaskFailure {
    /** 失败任务的标识 */
    task_id: string;
    /** 失败严重度 */
    severity: FailureSeverity;
    /** 失败说明 */
    message: string;
    /** 栈追踪或详细信息 */
    detail?: string;
    /** 失败时间（ISO 8601） */
    timestamp: string;
    /** 尝试次数 */
    attempt: number;
}
/** 会话执行模式 */
export type SessionMode = "normal" | "work" | "codex" | "breezing";
/** 会话状态 */
export interface SessionState {
    session_id: string;
    mode: SessionMode;
    project_root: string;
    started_at: string;
    /** work/breezing 模式下的上下文信息 */
    context?: Record<string, unknown>;
}
//# sourceMappingURL=types.d.ts.map
