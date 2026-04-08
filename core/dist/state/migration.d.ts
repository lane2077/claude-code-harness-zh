/**
 * core/src/state/migration.ts
 * Harness v2 JSON / JSONL → v3 SQLite 迁移脚本
 *
 * 将 v2 的状态文件导入到 v3 SQLite DB。
 * 迁移对象:
 *   .claude/state/session.json      → sessions 表
 *   .claude/state/session.events.jsonl → signals 表（task_completed 等）
 *   .claude/work-active.json         → work_states 表
 *
 * 幂等设计：如果已经迁移过，则重复执行也安全。
 */
export interface MigrationResult {
    sessions: number;
    signals: number;
    workStates: number;
    skipped: boolean;
    errors: string[];
}
/**
 * 将 v2 JSON/JSONL 状态文件迁移到 v3 SQLite DB。
 *
 * @param projectRoot - 项目根路径（默认: process.cwd()）
 * @param dbPath - SQLite DB 路径（默认: <projectRoot>/.harness/state.db）
 * @returns 迁移结果
 */
export declare function migrate(projectRoot?: string, dbPath?: string): MigrationResult;
//# sourceMappingURL=migration.d.ts.map
