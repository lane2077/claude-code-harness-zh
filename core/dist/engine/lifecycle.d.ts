/**
 * lifecycle.ts — 会话生命周期管理
 *
 * 吸收旧会话系技能（session / session-init / session-control /
 * session-state / session-memory）的逻辑。
 * 统一管理会话开始、结束与状态流转。
 */
import type { SessionState, SessionMode, Signal } from "../types.js";
/** 会话执行阶段 */
export type SessionPhase = "active" | "paused" | "completed" | "failed";
/** 会话上下文 */
export interface SessionContext {
    sessionId: string;
    startedAt: Date;
    phase: SessionPhase;
    state: SessionState;
    /** 最近的 agent-trace 条目 */
    recentFiles: string[];
}
/**
 * 会话开始处理。
 * 负责环境检查、任务状态掌握与交接确认。
 */
export declare function initSession(opts: {
    sessionId: string;
    projectRoot: string;
    mode?: SessionMode;
}): SessionContext;
/**
 * 切换会话阶段。
 * 若为非法流转，则抛出 Error。
 */
export declare function transitionSession(ctx: SessionContext, next: SessionPhase): SessionContext;
/** 会话结束时的摘要 */
export interface SessionSummary {
    sessionId: string;
    duration: number;
    finalPhase: SessionPhase;
    signals: Signal[];
}
/**
 * 会话结束处理。
 * 无论成功还是失败都应调用。
 */
export declare function finalizeSession(ctx: SessionContext, signals?: Signal[]): SessionSummary;
/**
 * fork 当前会话上下文。
 * 返回一个分配了新 session ID 的独立副本。
 */
export declare function forkSession(parent: SessionContext, newSessionId: string): SessionContext;
/** 恢复会话所需的最小信息 */
export interface ResumeInfo {
    sessionId: string;
    projectRoot: string;
    mode: SessionMode;
    lastPhase: SessionPhase;
}
/**
 * 恢复过去的会话。
 * 如果 lastPhase 为 completed / failed，则按新会话处理。
 */
export declare function resumeSession(info: ResumeInfo): SessionContext;
//# sourceMappingURL=lifecycle.d.ts.map
