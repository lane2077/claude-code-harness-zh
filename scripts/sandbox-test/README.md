# Sandbox Test

> 用于验证 `/work --full` 是否正常工作的测试目录

## 目的

这个目录用于验证 Claude harness v2.9.0 中新增的 `/work --full` 命令和 `task-worker` agent 是否正常工作。

## 文件结构

| 文件 | 说明 |
|---------|------|
| `greeting.ts` | 测试用工具函数 |
| `greeting.test.ts` | 单元测试（Vitest） |
| `README.md` | 本文件 |

## 运行测试

```bash
# 如果已安装 Vitest
npx vitest run scripts/sandbox-test/

# 或者
bun test scripts/sandbox-test/
```

## /work --full 测试结果

这个目录是通过以下命令生成的：

```bash
/work --full --parallel 3
```

### 预期行为

1. **Phase 1**: 并行启动 3 个 task-worker
   - task-worker #1: 创建 `greeting.ts`
   - task-worker #2: 创建 `greeting.test.ts`
   - task-worker #3: 创建 `README.md`

2. **Phase 2**: 进行 Codex 8 路并行交叉评审（可选）

3. **Phase 3**: 解决冲突 → 提交

## 相关文档

- [/work --full 文档](../../docs/PARALLEL_FULL_CYCLE.md)
- [task-worker agent](../../agents/task-worker.md)
