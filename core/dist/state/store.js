/**
 * core/src/state/store.ts
 * Harness v3 SQLite 存储层
 *
 * 使用 better-sqlite3 对 sessions / signals / task_failures / work_states
 * 这些表进行操作的包装类。
 * 利用同步 API（better-sqlite3 的特性）实现简单而稳健的实现方式。
 */
import { createRequire } from "node:module";
import { ALL_DDL, SCHEMA_VERSION, CREATE_SCHEMA_META } from "./schema.js";
// 在 ESM 中加载 CommonJS 原生扩展的标准模式
const require = createRequire(import.meta.url);
const Database = require("better-sqlite3");
// ============================================================
// HarnessStore 类
// ============================================================
export class HarnessStore {
    db;
    constructor(dbPath) {
        this.db = new Database(dbPath);
        // 用 WAL 模式提升并发读取能力
        this.db.pragma("journal_mode = WAL");
        this.db.pragma("foreign_keys = ON");
        this.initSchema();
    }
    // ============================================================
    // 初始化 schema
    // ============================================================
    initSchema() {
        this.db.exec(CREATE_SCHEMA_META);
        const versionRow = this.db
            .prepare("SELECT value FROM schema_meta WHERE key = 'version'")
            .get();
        if (versionRow === undefined) {
            // 首次运行：执行全部 DDL，并记录版本
            for (const ddl of ALL_DDL) {
                this.db.exec(ddl);
            }
            this.db
                .prepare("INSERT OR REPLACE INTO schema_meta(key, value) VALUES ('version', ?)")
                .run(String(SCHEMA_VERSION));
        }
        // 迁移逻辑由未来的 migration.ts 负责
    }
    // ============================================================
    // 会话管理
    // ============================================================
    /** 注册或更新会话 */
    upsertSession(session) {
        const startedAt = Math.floor(new Date(session.started_at).getTime() / 1000);
        const contextJson = JSON.stringify(session.context ?? {});
        this.db
            .prepare(`INSERT INTO sessions(session_id, mode, project_root, started_at, context_json)
         VALUES (?, ?, ?, ?, ?)
         ON CONFLICT(session_id) DO UPDATE SET
           mode = excluded.mode,
           project_root = excluded.project_root,
           context_json = excluded.context_json`)
            .run(session.session_id, session.mode, session.project_root, startedAt, contextJson);
    }
    /** 将会话标记为已结束 */
    endSession(sessionId) {
        const endedAt = Math.floor(Date.now() / 1000);
        this.db
            .prepare("UPDATE sessions SET ended_at = ? WHERE session_id = ?")
            .run(endedAt, sessionId);
    }
    /** 获取会话信息 */
    getSession(sessionId) {
        const row = this.db
            .prepare("SELECT * FROM sessions WHERE session_id = ?")
            .get(sessionId);
        if (row === undefined)
            return null;
        return {
            session_id: row.session_id,
            mode: row.mode,
            project_root: row.project_root,
            started_at: new Date(row.started_at * 1000).toISOString(),
            context: JSON.parse(row.context_json),
        };
    }
    // ============================================================
    // 信号管理
    // ============================================================
    /** 发送信号 */
    sendSignal(signal) {
        const sentAt = Math.floor(Date.now() / 1000);
        const payloadJson = JSON.stringify(signal.payload);
        const result = this.db
            .prepare(`INSERT INTO signals(type, from_session_id, to_session_id, payload_json, sent_at)
         VALUES (?, ?, ?, ?, ?)`)
            .run(signal.type, signal.from_session_id, signal.to_session_id ?? null, payloadJson, sentAt);
        return result.lastInsertRowid;
    }
    /** 接收未消费信号（目标 = sessionId 或广播） */
    receiveSignals(sessionId) {
        const rows = this.db
            .prepare(`SELECT * FROM signals
         WHERE consumed = 0
           AND (to_session_id = ? OR to_session_id IS NULL)
           AND from_session_id != ?
         ORDER BY sent_at ASC`)
            .all(sessionId, sessionId);
        if (rows.length === 0)
            return [];
        // 标记为已消费
        const ids = rows.map((r) => r.id);
        const placeholders = ids.map(() => "?").join(",");
        this.db
            .prepare(`UPDATE signals SET consumed = 1 WHERE id IN (${placeholders})`)
            .run(...ids);
        return rows.map((r) => {
            const signal = {
                type: r.type,
                from_session_id: r.from_session_id,
                payload: JSON.parse(r.payload_json),
                timestamp: new Date(r.sent_at * 1000).toISOString(),
            };
            if (r.to_session_id !== null) {
                signal.to_session_id = r.to_session_id;
            }
            return signal;
        });
    }
    // ============================================================
    // 任务失败管理
    // ============================================================
    /** 记录任务失败 */
    recordFailure(failure, sessionId) {
        const failedAt = Math.floor(Date.now() / 1000);
        const result = this.db
            .prepare(`INSERT INTO task_failures(task_id, session_id, severity, message, detail, failed_at, attempt)
         VALUES (?, ?, ?, ?, ?, ?, ?)`)
            .run(failure.task_id, sessionId, failure.severity, failure.message, failure.detail ?? null, failedAt, failure.attempt);
        return result.lastInsertRowid;
    }
    /** 获取任务失败历史 */
    getFailures(taskId) {
        const rows = this.db
            .prepare("SELECT task_id, severity, message, detail, failed_at, attempt FROM task_failures WHERE task_id = ? ORDER BY failed_at ASC")
            .all(taskId);
        return rows.map((r) => {
            const failure = {
                task_id: r.task_id,
                severity: r.severity,
                message: r.message,
                timestamp: new Date(r.failed_at * 1000).toISOString(),
                attempt: r.attempt,
            };
            if (r.detail !== null) {
                failure.detail = r.detail;
            }
            return failure;
        });
    }
    // ============================================================
    // work_states 管理
    // ============================================================
    /** 注册 work/codex 模式（TTL 24 小时） */
    setWorkState(sessionId, options = {}) {
        const expiresAt = Math.floor(Date.now() / 1000) + 24 * 3600;
        this.db
            .prepare(`INSERT INTO work_states(session_id, codex_mode, bypass_rm_rf, bypass_git_push, expires_at)
         VALUES (?, ?, ?, ?, ?)
         ON CONFLICT(session_id) DO UPDATE SET
           codex_mode = excluded.codex_mode,
           bypass_rm_rf = excluded.bypass_rm_rf,
           bypass_git_push = excluded.bypass_git_push,
           expires_at = excluded.expires_at`)
            .run(sessionId, options.codexMode ? 1 : 0, options.bypassRmRf ? 1 : 0, options.bypassGitPush ? 1 : 0, expiresAt);
    }
    /** 获取有效的 work_state（过期则返回 null） */
    getWorkState(sessionId) {
        const now = Math.floor(Date.now() / 1000);
        const row = this.db
            .prepare("SELECT * FROM work_states WHERE session_id = ? AND expires_at > ?")
            .get(sessionId, now);
        if (row === undefined)
            return null;
        return {
            codexMode: row.codex_mode === 1,
            bypassRmRf: row.bypass_rm_rf === 1,
            bypassGitPush: row.bypass_git_push === 1,
        };
    }
    /** 删除过期的 work_states */
    cleanExpiredWorkStates() {
        const now = Math.floor(Date.now() / 1000);
        const result = this.db
            .prepare("DELETE FROM work_states WHERE expires_at <= ?")
            .run(now);
        return result.changes;
    }
    // ============================================================
    // schema_meta 键值管理
    // ============================================================
    /** 从 schema_meta 表中取值（不存在则返回 null） */
    getMeta(key) {
        const row = this.db
            .prepare("SELECT value FROM schema_meta WHERE key = ?")
            .get(key);
        return row?.value ?? null;
    }
    /** 向 schema_meta 表中保存值（upsert） */
    setMeta(key, value) {
        this.db
            .prepare(`INSERT INTO schema_meta(key, value) VALUES (?, ?)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value`)
            .run(key, value);
    }
    // ============================================================
    // 关闭
    // ============================================================
    close() {
        this.db.close();
    }
}
//# sourceMappingURL=store.js.map
