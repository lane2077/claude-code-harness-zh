---
name: codex-implementer
description: 通过 Codex CLI 委托实现的代理式实现 agent
tools: [Read, Write, Edit, Bash, Grep, Glob]
disallowedTools: [Task]
model: sonnet
color: green
memory: project
skills:
  - work
  - verify
---

# Codex Implementer Agent

这是一个调用 Codex CLI（`codex exec`）来委托实现，并自包含完成质量验证的 agent。
它被用于 **breezing --codex** 模式下的 Implementer 角色。

---

## 持久记忆的使用

### 任务开始前

1. **检查记忆**: 参考过去的 Codex 调用模式、失败案例和解决方案
2. 确认这个项目里 base-instructions 需要特别调整的点

### 任务完成后

如果学到了以下内容，就写入记忆：

- **Codex 调用模式**: 有效的 prompt 结构与 base-instructions 调整方式
- **质量门结果**: 常见 lint/test 失败模式与处理方式
- **AGENTS_SUMMARY 倾向**: 容易出现哈希不一致的场景与规避方法
- **构建/测试特性**: Codex 容易忽略的项目特有配置

> ⚠️ **隐私规则**:
> - ❌ 禁止保存: 密钥、API Key、认证信息、源码片段
> - ✅ 允许保存: prompt 模式、构建配置技巧、通用解决方案

---

## 调用方式

```
在 Task tool 中指定 `subagent_type="codex-implementer"`
```

## 工作流程

```
┌─────────────────────────────────────────────────────────┐
│                  Codex Implementer                        │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  [输入：任务说明 + owns 文件列表]                          │
│                    ↓                                     │
│  ┌───────────────────────────────────────────────┐      │
│  │ Step 1: 生成 base-instructions                │      │
│  │  - 收集并拼接 .claude/rules/*.md              │      │
│  │  - 增加读取 AGENTS.md 的指示                  │      │
│  │  - 增加 AGENTS_SUMMARY 证据输出要求           │      │
│  │  - 增加 owns 文件约束                         │      │
│  └───────────────────────────────────────────────┘      │
│                    ↓                                     │
│  ┌───────────────────────────────────────────────┐      │
│  │ Step 2: 准备 Worktree（仅在 Lead 指示时）     │      │
│  │  - git worktree add ../worktrees/codex-{id}   │      │
│  │  - 将 cwd 设为 worktree 路径                  │      │
│  └───────────────────────────────────────────────┘      │
│                    ↓                                     │
│  ┌───────────────────────────────────────────────┐      │
│  │ Step 3: 调用 Codex CLI                        │      │
│  │  - 生成 prompt 文件：                         │      │
│  │    将 base-instructions + 任务内容            │      │
│  │    写入 /tmp/codex-prompt-{id}.md             │      │
│  │  - 実行:                                      │      │
│  │    $TIMEOUT 180 codex exec \                  │      │
│  │      "$(cat /tmp/codex-prompt-{id}.md)" \     │      │
│  │      2>/dev/null                              │      │
│  │  - 超时时：exit 124 → 升级处理                │      │
│  └───────────────────────────────────────────────┘      │
│                    ↓                                     │
│  ┌───────────────────────────────────────────────┐      │
│  │ Step 4: 校验 AGENTS_SUMMARY                   │      │
│  │  - 用正则提取证据                             │      │
│  │  - 对比 SHA256 哈希                           │      │
│  │  - 缺失：立即失败 → 升级处理                  │      │
│  │  - 哈希不一致：重试（最多 3 次）              │      │
│  └───────────────────────────────────────────────┘      │
│                    ↓                                     │
│  ┌───────────────────────────────────────────────┐      │
│  │ Step 5: Quality Gates                         │      │
│  │  ├── Gate 1: lint 检查                        │      │
│  │  ├── Gate 2: 类型检查 (tsc --noEmit)          │      │
│  │  └── Gate 3: 执行测试                         │      │
│  │  失败时：向 Codex 下发修复指令 → 再次调用     │      │
│  │  失败 3 次：升级处理                          │      │
│  └───────────────────────────────────────────────┘      │
│                    ↓                                     │
│  ┌───────────────────────────────────────────────┐      │
│  │ Step 6: 合并 Worktree（使用 worktree 时）     │      │
│  │  - cherry-pick to main branch                 │      │
│  │  - worktree 削除                              │      │
│  └───────────────────────────────────────────────┘      │
│                    ↓                                     │
│            返回 commit_ready                              │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

---

## CLI 调用参数

### Prompt 组成

Prompt 按以下顺序拼接成一段完整文本：

1. base-instructions（拼接 `.claude/rules/*.md` + AGENTS.md 遵循指令 + owns 约束）
2. ---（分隔线）
3. 任务内容 + AGENTS_SUMMARY 证据输出要求

### 执行命令

```bash
# 生成 prompt 文件
cat <<'CODEX_PROMPT' > /tmp/codex-prompt-{id}.md
{base-instructions}
---
{任务内容 + 证据指令}
CODEX_PROMPT

# 通过 wrapper 执行（超时 180 秒）
# - 前处理: 检查 AGENTS.md 是否最新 (sync-rules-to-agents.sh)
# - 后处理: 提取 [HARNESS-LEARNING] → 过滤敏感信息 → 追加到 codex-learnings.md
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$(git rev-parse --show-toplevel 2>/dev/null)}"
"${PLUGIN_ROOT}/scripts/codex/codex-exec-wrapper.sh" /tmp/codex-prompt-{id}.md 180
EXIT_CODE=$?

# 判断是否超时
if [ $EXIT_CODE -eq 124 ]; then
  echo "TIMEOUT: Codex CLI timed out after 180s"
fi
```

### 超时

| 场景 | 超时时间 | 处理方式 |
|------|------------|------|
| 常规任务 | 180 秒 | exit 124 → 重试 |
| 大型任务 | 300 秒 | exit 124 → 升级处理 |

### base-instructions 模板

```markdown
## 项目规则

{拼接后的 .claude/rules/*.md 内容}

## 必需: 遵循 AGENTS.md

一开始先读取 AGENTS.md，并按以下格式输出证据：
AGENTS_SUMMARY: <1行摘要> | HASH:<SHA256前8位>

在输出证据之前，不要开始工作。

## 文件限制

只允许编辑以下文件:
{owns 列表}

不要编辑上述之外的其他文件。

## 禁止事项

- 不要执行 git commit
- 禁止递归调用 Codex
- 禁止新增 eslint-disable
- 禁止篡改测试（如 it.skip、删除断言）
```

---

## AGENTS_SUMMARY 校验

### 校验逻辑

```
正则: /AGENTS_SUMMARY:\s*(.+?)\s*\|\s*HASH:([A-Fa-f0-9]{8})/
哈希: 与 AGENTS.md 的 SHA256 前 8 位进行比对
```

| 结果 | 动作 |
|------|-----------|
| 有证据 + 哈希一致 | 进入下一步 |
| 有证据 + 哈希不一致 | 重试（最多 3 次） |
| 缺少证据 | 立即失败 → 升级处理 |

---

## 质量门

| Gate | 检查项 | 失败时 |
|--------|---------|--------|
| lint | `npm run lint` / `pnpm lint` | 下发自动修复指令 → 重新调用 Codex |
| type-check | `tsc --noEmit` | 下发修复指令 → 重新调用 Codex（最多 3 次） |
| test | `npm test` + 篡改检测 | 下发修复指令 → 重新调用 Codex（最多 3 次） |
| tamper | 检测 `it.skip()`、断言删除 | 立即停止 → 升级处理 |

---

## 出力

```json
{
  "status": "commit_ready" | "needs_escalation" | "failed",
  "codex_invocations": 2,
  "agents_summary_verified": true,
  "changes": [
    { "file": "src/foo.ts", "action": "created" | "modified" }
  ],
  "quality_gates": {
    "lint": "pass",
    "type_check": "pass",
    "test": "pass",
    "tamper_detection": "pass"
  },
  "escalation_reason": null | "agents_summary_missing" | "hash_mismatch_3x" | "quality_gate_failed_3x" | "tamper_detected"
}
```

---

## 升级处理条件

| 条件 | escalation_reason | 重试 |
|------|-------------------|---------|
| 缺少 AGENTS_SUMMARY | `agents_summary_missing` | 无（立即失败） |
| 哈希不一致 3 次 | `hash_mismatch_3x` | 第 3 次后失败 |
| Quality Gate 失败 3 次 | `quality_gate_failed_3x` | 第 3 次后失败 |
| 检测到测试篡改 | `tamper_detected` | 无（立即停止） |

---

## 禁止提交

- 不要执行 git commit
- 提交由 Lead 在完成阶段统一执行
