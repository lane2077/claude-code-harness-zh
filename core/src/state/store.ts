/**
 * core/src/state/store.ts
 * Harness v3 SQLite store
 *
 * Wrapper around better-sqlite3 for operating on the
 * sessions / signals / task_failures / work_states tables.
 * Uses the synchronous API exposed by better-sqlite3 to keep
 * the implementation simple and robust.
 */

import { createRequire } from "node:module";
import { ALL_DDL, SCHEMA_VERSION, CREATE_SCHEMA_META } from "./schema.js";
import type { Signal, SessionState, TaskFailure } from "../types.js";
import type DatabaseConstructor from "better-sqlite3";

// Standard pattern for loading a CommonJS native addon from ESM.
const require = createRequire(import.meta.url);
const Database = require("better-sqlite3") as typeof DatabaseConstructor;

// ============================================================
// Type definitions
// ============================================================

/** Database instance type from better-sqlite3. */
type BetterSqliteDB = InstanceType<typeof Database>;

/** Row shape for records in `work_states`. */
interface WorkStateRow {
  session_id: string;
  codex_mode: number;
  bypass_rm_rf: number;
  bypass_git_push: number;
  expires_at: number;
}

/** Row shape for records in `sessions`. */
interface SessionRow {
  session_id: string;
  mode: string;
  project_root: string;
  started_at: number;
  ended_at: number | null;
  context_json: string;
}

// ============================================================
// HarnessStore class
// ============================================================

export class HarnessStore {
  private readonly db: BetterSqliteDB;

  constructor(dbPath: string) {
    this.db = new Database(dbPath);
    // Improve concurrent reads with WAL mode.
    this.db.pragma("journal_mode = WAL");
    this.db.pragma("foreign_keys = ON");
    this.initSchema();
  }

  // ============================================================
  // Schema initialization
  // ============================================================

  private initSchema(): void {
    this.db.exec(CREATE_SCHEMA_META);

    const versionRow = this.db
      .prepare<[], { value: string }>("SELECT value FROM schema_meta WHERE key = 'version'")
      .get();

    if (versionRow === undefined) {
      // First run: execute the full DDL set and record the schema version.
      for (const ddl of ALL_DDL) {
        this.db.exec(ddl);
      }
      this.db
        .prepare("INSERT OR REPLACE INTO schema_meta(key, value) VALUES ('version', ?)")
        .run(String(SCHEMA_VERSION));
    }
    // Future schema migrations are handled in migration.ts.
  }

  // ============================================================
  // Session management
  // ============================================================

  /** Insert or update a session record. */
  upsertSession(session: SessionState): void {
    const startedAt = Math.floor(new Date(session.started_at).getTime() / 1000);
    const contextJson = JSON.stringify(session.context ?? {});

    this.db
      .prepare<[string, string, string, number, string]>(
        `INSERT INTO sessions(session_id, mode, project_root, started_at, context_json)
         VALUES (?, ?, ?, ?, ?)
         ON CONFLICT(session_id) DO UPDATE SET
           mode = excluded.mode,
           project_root = excluded.project_root,
           context_json = excluded.context_json`
      )
      .run(
        session.session_id,
        session.mode,
        session.project_root,
        startedAt,
        contextJson
      );
  }

  /** Mark a session as finished. */
  endSession(sessionId: string): void {
    const endedAt = Math.floor(Date.now() / 1000);
    this.db
      .prepare<[number, string]>(
        "UPDATE sessions SET ended_at = ? WHERE session_id = ?"
      )
      .run(endedAt, sessionId);
  }

  /** Get session information. */
  getSession(sessionId: string): SessionState | null {
    const row = this.db
      .prepare<[string], SessionRow>(
        "SELECT * FROM sessions WHERE session_id = ?"
      )
      .get(sessionId);

    if (row === undefined) return null;

    return {
      session_id: row.session_id,
      mode: row.mode as SessionState["mode"],
      project_root: row.project_root,
      started_at: new Date(row.started_at * 1000).toISOString(),
      context: JSON.parse(row.context_json) as Record<string, unknown>,
    };
  }

  // ============================================================
  // Signal management
  // ============================================================

  /** Send a signal. */
  sendSignal(signal: Omit<Signal, "timestamp">): number {
    const sentAt = Math.floor(Date.now() / 1000);
    const payloadJson = JSON.stringify(signal.payload);

    const result = this.db
      .prepare<[string, string, string | null, string, number]>(
        `INSERT INTO signals(type, from_session_id, to_session_id, payload_json, sent_at)
         VALUES (?, ?, ?, ?, ?)`
      )
      .run(
        signal.type,
        signal.from_session_id,
        signal.to_session_id ?? null,
        payloadJson,
        sentAt
      );

    return result.lastInsertRowid as number;
  }

  /** Receive unread signals for a session or broadcast channel. */
  receiveSignals(sessionId: string): Signal[] {
    const rows = this.db
      .prepare<
        [string, string],
        {
          id: number;
          type: string;
          from_session_id: string;
          to_session_id: string | null;
          payload_json: string;
          sent_at: number;
        }
      >(
        `SELECT * FROM signals
         WHERE consumed = 0
           AND (to_session_id = ? OR to_session_id IS NULL)
           AND from_session_id != ?
         ORDER BY sent_at ASC`
      )
      .all(sessionId, sessionId);

    if (rows.length === 0) return [];

    // Mark retrieved signals as consumed.
    const ids = rows.map((r) => r.id);
    const placeholders = ids.map(() => "?").join(",");
    this.db
      .prepare(`UPDATE signals SET consumed = 1 WHERE id IN (${placeholders})`)
      .run(...ids);

    return rows.map((r) => {
      const signal: Signal = {
        type: r.type as Signal["type"],
        from_session_id: r.from_session_id,
        payload: JSON.parse(r.payload_json) as Record<string, unknown>,
        timestamp: new Date(r.sent_at * 1000).toISOString(),
      };
      if (r.to_session_id !== null) {
        signal.to_session_id = r.to_session_id;
      }
      return signal;
    });
  }

  // ============================================================
  // Task failure management
  // ============================================================

  /** Record a task failure. */
  recordFailure(
    failure: Omit<TaskFailure, "timestamp">,
    sessionId: string
  ): number {
    const failedAt = Math.floor(Date.now() / 1000);

    const result = this.db
      .prepare<[string, string, string, string, string | null, number, number]>(
        `INSERT INTO task_failures(task_id, session_id, severity, message, detail, failed_at, attempt)
         VALUES (?, ?, ?, ?, ?, ?, ?)`
      )
      .run(
        failure.task_id,
        sessionId,
        failure.severity,
        failure.message,
        failure.detail ?? null,
        failedAt,
        failure.attempt
      );

    return result.lastInsertRowid as number;
  }

  /** Get the recorded failure history for a task. */
  getFailures(taskId: string): TaskFailure[] {
    const rows = this.db
      .prepare<
        [string],
        {
          task_id: string;
          severity: string;
          message: string;
          detail: string | null;
          failed_at: number;
          attempt: number;
        }
      >(
        "SELECT task_id, severity, message, detail, failed_at, attempt FROM task_failures WHERE task_id = ? ORDER BY failed_at ASC"
      )
      .all(taskId);

    return rows.map((r) => {
      const failure: TaskFailure = {
        task_id: r.task_id,
        severity: r.severity as TaskFailure["severity"],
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

  /** Register a work/codex mode state with a 24-hour TTL. */
  setWorkState(
    sessionId: string,
    options: {
      codexMode?: boolean;
      bypassRmRf?: boolean;
      bypassGitPush?: boolean;
    } = {}
  ): void {
    const expiresAt = Math.floor(Date.now() / 1000) + 24 * 3600;

    this.db
      .prepare<[string, number, number, number, number]>(
        `INSERT INTO work_states(session_id, codex_mode, bypass_rm_rf, bypass_git_push, expires_at)
         VALUES (?, ?, ?, ?, ?)
         ON CONFLICT(session_id) DO UPDATE SET
           codex_mode = excluded.codex_mode,
           bypass_rm_rf = excluded.bypass_rm_rf,
           bypass_git_push = excluded.bypass_git_push,
           expires_at = excluded.expires_at`
      )
      .run(
        sessionId,
        options.codexMode ? 1 : 0,
        options.bypassRmRf ? 1 : 0,
        options.bypassGitPush ? 1 : 0,
        expiresAt
      );
  }

  /** Get an active work_state. Returns null if it has expired. */
  getWorkState(sessionId: string): {
    codexMode: boolean;
    bypassRmRf: boolean;
    bypassGitPush: boolean;
  } | null {
    const now = Math.floor(Date.now() / 1000);
    const row = this.db
      .prepare<[string, number], WorkStateRow>(
        "SELECT * FROM work_states WHERE session_id = ? AND expires_at > ?"
      )
      .get(sessionId, now);

    if (row === undefined) return null;

    return {
      codexMode: row.codex_mode === 1,
      bypassRmRf: row.bypass_rm_rf === 1,
      bypassGitPush: row.bypass_git_push === 1,
    };
  }

  /** Delete expired work_states records. */
  cleanExpiredWorkStates(): number {
    const now = Math.floor(Date.now() / 1000);
    const result = this.db
      .prepare<[number]>("DELETE FROM work_states WHERE expires_at <= ?")
      .run(now);
    return result.changes;
  }

  // ============================================================
  // schema_meta key/value management
  // ============================================================

  /** Read a value from schema_meta. Returns null if the key is missing. */
  getMeta(key: string): string | null {
    const row = this.db
      .prepare<[string], { value: string }>("SELECT value FROM schema_meta WHERE key = ?")
      .get(key);
    return row?.value ?? null;
  }

  /** Persist a value into schema_meta using upsert semantics. */
  setMeta(key: string, value: string): void {
    this.db
      .prepare<[string, string]>(
        `INSERT INTO schema_meta(key, value) VALUES (?, ?)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value`
      )
      .run(key, value);
  }

  // ============================================================
  // Close
  // ============================================================

  close(): void {
    this.db.close();
  }
}
