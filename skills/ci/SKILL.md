---
name: ci
description: "CI 变红就叫我们，流水线消防队出动。用户提到 CI 失败、构建报错、测试失败或流水线问题时使用。不要用于：本地构建、常规实现工作、评审或初始化。"
description-en: "CI red? Call us. Pipeline fire brigade deploys. Use when user mentions CI failures, build errors, test failures, or pipeline issues. Do NOT load for: local builds, standard implementation work, reviews, or setup."
description-zh: "CI 变红就叫我们，流水线消防队出动。用户提到 CI 失败、构建报错、测试失败或流水线问题时使用。不要用于：本地构建、常规实现工作、评审或初始化。"
description-ja: "CI 变红就叫我们，流水线消防队出动。用户提到 CI 失败、构建报错、测试失败或流水线问题时使用。不要用于：本地构建、常规实现工作、评审或初始化。"
allowed-tools: ["Read", "Grep", "Bash", "Task"]
user-invocable: false
context: fork
argument-hint: "[analyze|fix|run]"
---

# CI/CD Skills

这是一个用于处理 CI/CD 流水线问题的技能集合。

---

## 触发条件

- “CI 挂了”“GitHub Actions 失败了”
- “构建报错”“测试过不去”
- “把流水线修一下”

---

## 功能详情

| 功能 | 详情 | 触发语 |
|------|------|----------|
| **失败分析** | See [references/analyzing-failures.md](${CLAUDE_SKILL_DIR}/references/analyzing-failures.md) | “看看日志”“查一下原因” |
| **测试修复** | See [references/fixing-tests.md](${CLAUDE_SKILL_DIR}/references/fixing-tests.md) | “把测试修了”“给我修复方案” |

---

## 执行步骤

1. **先判断是测试问题还是实现问题**（Step 0）
2. 对用户意图做分类（分析 or 修复）
3. 判断复杂度（见下方）
4. 从上面的“功能详情”中读取合适的 reference，或启动 `ci-cd-fixer` 子 agent
5. 确认结果，并在需要时再次执行

### Step 0: 测试 vs 实现判定（质量判定门）

CI 失败时，第一步必须先做原因切分：

```
CI 失败报告
    ↓
┌─────────────────────────────────────────┐
│          测试 vs 实现判定               │
├─────────────────────────────────────────┤
│  分析错误原因：                         │
│  ├── 实现写错了 → 修实现                │
│  ├── 测试预期过时 → 向用户确认          │
│  └── 环境问题 → 修环境配置              │
└─────────────────────────────────────────┘
```

#### 禁止事项（防篡改）

```markdown
⚠️ CI 失败时的禁止事项

以下这些“解决办法”是禁止的：

| 禁止项 | 例子 | 正确做法 |
|------|-----|-----------|
| 把测试改成 skip | `it.skip(...)` | 修实现 |
| 删除断言 | 删掉 `expect()` | 重新确认期望值 |
| 绕过 CI 检查 | `continue-on-error` | 修根本原因 |
| 放宽 lint 规则 | `eslint-disable` | 修代码本身 |
```

#### 判断流程

```markdown
🔴 CI 失败了

**现在需要判断**：

1. **实现写错了** → 修实现 ✅
2. **测试期望过时了** → 向用户确认
3. **环境有问题** → 修环境配置

⚠️ 禁止通过篡改测试（skip、删除断言）来“修复”

当前属于哪一种？
```

#### 需要审批时

如果测试 / 配置的变更确实不可避免：

```markdown
## 🚨 测试 / 配置变更审批请求

### 理由
[为什么必须这样改]

### 变更内容
[差异]

### 备选方案评估
- [ ] 已确认无法通过修实现来解决

等待用户明确批准
```

### 利用 Git log 扩展参数（CC 2.1.49+）

在 CI 失败时，可以通过结构化日志定位问题提交。

#### 定位问题提交

```bash
# 用结构化格式分析提交
git log --format="%h|%s|%an|%ad" --date=short -10

# 用拓扑顺序做时序分析
git log --topo-order --oneline -20

# 将变更文件与问题提交关联起来
git log --raw --oneline -5
```

#### 主要使用场景

| 用途 | 参数 | 效果 |
|------|--------|------|
| **定位失败原因** | `--format="%h|%s"` | 把提交列表结构化 |
| **时序追踪** | `--topo-order` | 在考虑 merge 顺序的前提下追踪 |
| **掌握变更影响** | `--raw` | 展示文件级变更细节 |
| **排除 merge 噪音** | `--cherry-pick --no-merges` | 只抽取真实提交 |

#### 出力例

```markdown
🔍 CI 失敗原因分析

最近提交（结构化）：
| Hash | Subject | Author | Date |
|------|---------|--------|------|
| a1b2c3d | feat: update API | Alice | 2026-02-04 |
| e4f5g6h | test: add tests | Bob | 2026-02-03 |

变更文件（--raw）：
├── src/api/endpoint.ts (Modified) ← 这里出现了类型错误
├── tests/api.test.ts (Modified)
└── package.json (Modified)

→ 高概率是 a1b2c3d 这个提交引入了问题
  类型错误：src/api/endpoint.ts:42
```

## 子 agent 协作

满足以下条件时，应通过 Task tool 启动 `ci-cd-fixer`：

- “修复 → 重跑 → 失败”的循环已经出现 **2 次以上**
- 或者错误横跨多个文件，已经属于复杂场景

**启动方式：**

```
Task tool:
  subagent_type="ci-cd-fixer"
  prompt="请诊断并修复 CI 失败。错误日志: {error_log}"
```

`ci-cd-fixer` 以安全优先的方式工作（默认 dry-run）。
详情见 `agents/ci-cd-fixer.md`。

---

## 面向 VibeCoder

```markdown
🔧 CI 出问题时可以这样说

1. **“CI 挂了”“变红了”**
   - 表示自动测试失败了

2. **“为什么会失败？”**
   - 表示你想先查原因

3. **“修一下”**
   - 表示要尝试自动修复

💡 重点：禁止通过“糊弄测试”来修
   - ❌ 删除测试、把测试改成 skip
   - ⭕ 正确修代码

如果你怀疑“测试本身可能写错了”，
也要先确认，再决定怎么处理
```
