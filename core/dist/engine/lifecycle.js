/**
 * lifecycle.ts — 会话生命周期管理
 *
 * 吸收旧会话系技能（session / session-init / session-control /
 * session-state / session-memory）的逻辑。
 * 统一管理会话开始、结束和状态流转。
 */
// ============================================================
// 会话开始（相当于 session-init）
// ============================================================
/**
 * 会话开始处理。
 * 负责环境检查、任务状态掌握和交接确认。
 */
export function initSession(opts) {
    const initialState = {
        session_id: opts.sessionId,
        mode: opts.mode ?? "normal",
        project_root: opts.projectRoot,
        started_at: new Date().toISOString(),
    };
    return {
        sessionId: opts.sessionId,
        startedAt: new Date(),
        phase: "active",
        state: initialState,
        recentFiles: [],
    };
}
// ============================================================
// 会话状态流转（相当于 session-state / session-control）
// ============================================================
/** 允许的状态流转映射 */
const VALID_TRANSITIONS = {
    active: ["paused", "completed", "failed"],
    paused: ["active", "completed", "failed"],
    completed: [],
    failed: [],
};
/**
 * 切换会话阶段。
 * 如果是非法流转，则抛出 Error。
 */
export function transitionSession(ctx, next) {
    const allowed = VALID_TRANSITIONS[ctx.phase];
    if (!allowed.includes(next)) {
        throw new Error(`Invalid session transition: ${ctx.phase} → ${next}`);
    }
    return { ...ctx, phase: next };
}
/**
 * 会话结束处理。
 * 无论成功还是失败都应调用。
 */
export function finalizeSession(ctx, signals = []) {
    const duration = Date.now() - ctx.startedAt.getTime();
    return {
        sessionId: ctx.sessionId,
        duration,
        finalPhase: ctx.phase,
        signals,
    };
}
// ============================================================
// 会话 fork（相当于 session-control 的 --fork）
// ============================================================
/**
 * fork 当前会话上下文。
 * 返回一个分配了新 session ID 的独立副本。
 */
export function forkSession(parent, newSessionId) {
    const forkedState = {
        ...parent.state,
        session_id: newSessionId,
        started_at: new Date().toISOString(),
    };
    return {
        ...parent,
        sessionId: newSessionId,
        startedAt: new Date(),
        phase: "active",
        state: forkedState,
    };
}
/**
 * 恢复过去的会话。
 * 如果 lastPhase 是 completed / failed，则作为新会话处理。
 */
export function resumeSession(info) {
    const isResumable = info.lastPhase === "active" || info.lastPhase === "paused";
    const newId = isResumable
        ? info.sessionId
        : `${info.sessionId}-resumed`;
    const state = {
        session_id: newId,
        mode: info.mode,
        project_root: info.projectRoot,
        started_at: new Date().toISOString(),
    };
    return {
        sessionId: newId,
        startedAt: new Date(),
        phase: "active",
        state,
        recentFiles: [],
    };
}
//# sourceMappingURL=lifecycle.js.map
