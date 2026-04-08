/**
 * core/src/state/store.ts
 * Harness v3 SQLite 存储层
 *
 * 使用 better-sqlite3 对 sessions / signals / task_failures / work_states
 * 这些表进行操作的包装类。
 * 利用同步 API（better-sqlite3 的特性）实现简单而稳健的实现方式。
 */
import type { Signal, SessionState, TaskFailure } from "../types.js";
export declare class HarnessStore {
    private readonly db;
    constructor(dbPath: string);
    private initSchema;
    /** 注册或更新会话 */
    upsertSession(session: SessionState): void;
    /** 将会话标记为已结束 */
    endSession(sessionId: string): void;
    /** 获取会话信息 */
    getSession(sessionId: string): SessionState | null;
    /** 发送信号 */
    sendSignal(signal: Omit<Signal, "timestamp">): number;
    /** 接收未消费信号（目标 = sessionId 或广播） */
    receiveSignals(sessionId: string): Signal[];
    /** 记录任务失败 */
    recordFailure(failure: Omit<TaskFailure, "timestamp">, sessionId: string): number;
    /** 获取任务失败历史 */
    getFailures(taskId: string): TaskFailure[];
    /** 注册 work/codex 模式（TTL 24 小时） */
    setWorkState(sessionId: string, options?: {
        codexMode?: boolean;
        bypassRmRf?: boolean;
        bypassGitPush?: boolean;
    }): void;
    /** 获取有效的 work_state（过期则返回 null） */
    getWorkState(sessionId: string): {
        codexMode: boolean;
        bypassRmRf: boolean;
        bypassGitPush: boolean;
    } | null;
    /** 删除过期的 work_states */
    cleanExpiredWorkStates(): number;
    /** 从 schema_meta 表中取值（不存在则返回 null） */
    getMeta(key: string): string | null;
    /** 向 schema_meta 表中保存值（upsert） */
    setMeta(key: string, value: string): void;
    close(): void;
}
//# sourceMappingURL=store.d.ts.map
