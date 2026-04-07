/**
 * core/src/state/migration.ts
 * Harness v2 JSON / JSONL -> v3 SQLite migration script
 *
 * Imports v2 state files into the v3 SQLite database.
 * Migration targets:
 *   .claude/state/session.json         -> sessions table
 *   .claude/state/session.events.jsonl -> signals table (task_completed, etc.)
 *   .claude/work-active.json           -> work_states table
 *
 * Idempotent by design: safe to run again after a successful migration.
 */

import { readFileSync, existsSync, renameSync } from "node:fs";
import { resolve } from "node:path";
import type { SignalType } from "../types.js";
import { HarnessStore } from "./store.js";

// ============================================================
// Type definitions for v2 JSON payloads
// ============================================================

interface V2Session {
  session_id?: string;
  id?: string; // legacy field name
  mode?: string;
  project_root?: string;
  started_at?: string | number;
  ended_at?: string | number | null;
  context?: Record<string, unknown>;
}

interface V2Event {
  type?: string;
  event?: string; // legacy field name
  session_id?: string;
  from_session_id?: string;
  to_session_id?: string | null;
  payload?: Record<string, unknown>;
  data?: Record<string, unknown>; // legacy field name
  timestamp?: string | number;
  sent_at?: string | number; // legacy field name
}

interface V2WorkActive {
  session_id?: string;
  codex_mode?: boolean;
  bypass_rm_rf?: boolean;
  bypass_git_push?: boolean;
  mode?: string;
}

// ============================================================
// Helper functions
// ============================================================

/** Normalize an ISO string or Unix timestamp into an ISO string. */
function toIsoString(value: string | number | null | undefined): string {
  if (value === null || value === undefined) {
    return new Date().toISOString();
  }
  if (typeof value === "number") {
    // Distinguish Unix timestamps in seconds from milliseconds.
    const ms = value > 1e10 ? value : value * 1000;
    return new Date(ms).toISOString();
  }
  // If the value is already an ISO string, return it as-is.
  return value;
}

/** Normalize a v2 mode string into a v3 mode. */
function normalizeMode(mode: string | undefined): "normal" | "work" | "codex" | "breezing" {
  switch (mode) {
    case "work":
    case "codex":
    case "breezing":
      return mode;
    default:
      return "normal";
  }
}

/** Normalize arbitrary strings into valid SignalType values. */
function normalizeSignalType(type: string | undefined): SignalType {
  // Valid SignalType values, kept in sync with types.ts.
  const valid: SignalType[] = [
    "task_completed", "task_failed", "teammate_idle",
    "session_start", "session_end", "stop_failure", "request_review",
  ];
  if (type && (valid as string[]).includes(type)) return type as SignalType;
  return "task_completed"; // Fallback for unknown signal types.
}

// ============================================================
// JSON file loading utilities
// ============================================================

/** Safely read a JSON file. Returns null if the file does not exist. */
function readJsonFile<T>(filePath: string): T | null {
  if (!existsSync(filePath)) return null;
  try {
    const content = readFileSync(filePath, "utf8");
    return JSON.parse(content) as T;
  } catch {
    return null;
  }
}

/** Safely read a JSONL file (one JSON object per line). */
function readJsonlFile<T>(filePath: string): T[] {
  if (!existsSync(filePath)) return [];
  try {
    const content = readFileSync(filePath, "utf8");
    return content
      .split("\n")
      .filter((line) => line.trim().length > 0)
      .map((line) => JSON.parse(line) as T);
  } catch {
    return [];
  }
}

// ============================================================
// Migration logic
// ============================================================

export interface MigrationResult {
  sessions: number;
  signals: number;
  workStates: number;
  skipped: boolean;
  errors: string[];
}

/**
 * Migrate v2 JSON / JSONL state files into the v3 SQLite database.
 *
 * @param projectRoot - Project root path. Defaults to process.cwd().
 * @param dbPath - SQLite database path. Defaults to <projectRoot>/.harness/state.db.
 * @returns Migration result summary.
 */
export function migrate(
  projectRoot: string = process.cwd(),
  dbPath?: string
): MigrationResult {
  const stateDir = resolve(projectRoot, ".claude", "state");
  const resolvedDbPath = dbPath ?? resolve(projectRoot, ".harness", "state.db");

  const result: MigrationResult = {
    sessions: 0,
    signals: 0,
    workStates: 0,
    skipped: false,
    errors: [],
  };

  const store = new HarnessStore(resolvedDbPath);

  try {
    // Skip if a migration marker already exists in schema_meta.
    const migrationDone = store.getMeta("migration_v1_done");
    if (migrationDone === "1") {
      result.skipped = true;
      return result;
    }

    // ------------------------------------------------
    // 1. session.json -> sessions table
    // ------------------------------------------------
    const sessionFile = resolve(stateDir, "session.json");
    const v2Session = readJsonFile<V2Session>(sessionFile);

    if (v2Session !== null) {
      const sessionId = v2Session.session_id ?? v2Session.id ?? "migrated-session";
      try {
        store.upsertSession({
          session_id: sessionId,
          mode: normalizeMode(v2Session.mode),
          project_root: v2Session.project_root ?? projectRoot,
          started_at: toIsoString(v2Session.started_at),
        });
        if (v2Session.ended_at !== null && v2Session.ended_at !== undefined) {
          store.endSession(sessionId);
        }
        result.sessions++;
      } catch (err) {
        result.errors.push(`session migration failed: ${err}`);
      }
    }

    // ------------------------------------------------
    // 2. session.events.jsonl -> signals table
    // ------------------------------------------------
    const eventsFile = resolve(stateDir, "session.events.jsonl");
    const v2Events = readJsonlFile<V2Event>(eventsFile);

    for (const event of v2Events) {
      const type = normalizeSignalType(event.type ?? event.event);
      const fromSessionId = event.from_session_id ?? event.session_id ?? "unknown";
      const payload = event.payload ?? event.data ?? {};

      try {
        const signal: Parameters<HarnessStore["sendSignal"]>[0] = {
          type,
          from_session_id: fromSessionId,
          payload,
        };
        if (event.to_session_id) {
          signal.to_session_id = event.to_session_id;
        }
        store.sendSignal(signal);
        result.signals++;
      } catch (err) {
        result.errors.push(`signal migration failed (type=${type}): ${err}`);
      }
    }

    // ------------------------------------------------
    // 3. work-active.json -> work_states table
    // ------------------------------------------------
    const workActiveFile = resolve(projectRoot, ".claude", "work-active.json");
    const v2WorkActive = readJsonFile<V2WorkActive>(workActiveFile);

    if (v2WorkActive !== null) {
      const sessionId = v2WorkActive.session_id ?? "migrated-work-session";
      try {
        // Insert a temporary session row to satisfy the FK constraint.
        store.upsertSession({
          session_id: sessionId,
          mode: normalizeMode(v2WorkActive.mode ?? "work"),
          project_root: projectRoot,
          started_at: new Date().toISOString(),
        });
        store.setWorkState(sessionId, {
          codexMode: v2WorkActive.codex_mode ?? false,
          bypassRmRf: v2WorkActive.bypass_rm_rf ?? false,
          bypassGitPush: v2WorkActive.bypass_git_push ?? false,
        });
        result.workStates++;
      } catch (err) {
        result.errors.push(`work_state migration failed: ${err}`);
      }
    }

    // ------------------------------------------------
    // 4. Record the migration-complete marker.
    // ------------------------------------------------
    store.setMeta("migration_v1_done", "1");

    // ------------------------------------------------
    // 5. Back up the original files without deleting them.
    // ------------------------------------------------
    if (v2Session !== null && existsSync(sessionFile)) {
      try {
        renameSync(sessionFile, `${sessionFile}.v2.bak`);
      } catch {
        // Ignore backup failures because the migration itself has completed.
      }
    }

  } finally {
    store.close();
  }

  return result;
}

// ============================================================
// CLI entrypoint when executed directly with node
// ============================================================

// In ESM, import.meta.url can be used to detect direct execution.
// After compilation to dist/, this is invoked via `node dist/state/migration.js`.
const isMain = process.argv[1]?.endsWith("migration.js");

if (isMain) {
  const projectRoot = process.argv[2] ?? process.cwd();
  const dbPath = process.argv[3];

  const result = migrate(projectRoot, dbPath);

  if (result.skipped) {
    console.log("Migration already completed. Skipped.");
    process.exit(0);
  }

  if (result.errors.length > 0) {
    console.error("Migration completed with errors:");
    for (const err of result.errors) {
      console.error(`  - ${err}`);
    }
  }

  console.log(
    `Migration done: ${result.sessions} sessions, ${result.signals} signals, ${result.workStates} work_states`
  );
  process.exit(result.errors.length > 0 ? 1 : 0);
}
