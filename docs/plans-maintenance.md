# Plans Maintenance

最后更新：2026-03-06

`Plans.md` 是正本，但如果长期无限增长，就很容易出现“过去的完成表述”和“当前仓库状态”脱节的问题。
这份文档给出的是一套最小维护规则，用来降低这种 drift。

## Lightweight Rule

1. 开始新的大型改进阶段前，只把最近 1-2 个 phase 视为 active zone
2. 更早的已完成 phase，如有必要，迁移到 `docs/plans-history/` 这类历史目录
3. 像“已删除”“迁移完成”这种容易和 current tree 冲突的表述，要在后续阶段状态变化时补充修正说明
4. 当 README / docs / `.gitignore` / build scripts 的处理方式发生变化时，要在同一个 commit 里同步修正 `Plans.md` 的表述

## When to Archive

满足以下任一情况时，应考虑归档旧的已完成 phase。

- 想看清当前主要工作，需要往前翻超过 3 个 phase
- “已删除”“已整合”这类词开始与 current repo 形成误导
- 每次跑 sync-status 都明显感觉读取历史内容成本过高

## Recommended Shape

- `Plans.md`：只保留当前 active phase 与最近完成的 phase
- `docs/plans-history/`：存放过去 phase 的固定快照
- `docs/distribution-scope.md`：记录残留物和分发边界的 current truth

## Phase 21 Decision

- 这次没有直接做 archive，而是优先处理**容易引起误解的完成表述**
- 在下一次新增大型 phase 之前，建议把 Phase 17 及更早的完成历史迁到 `docs/plans-history/`
