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

这是一组用来解决 CI/CD 流水线问题的技能。

---

## 触发条件

- “CI 挂了”“GitHub Actions 失败了”
- “构建报错”“测试过不了”
- “帮我修一下流水线”

---

## 功能详情

| 功能 | 详情 | 触发词 |
|------|------|----------|
| **失败分析** | See [references/analyzing-failures.md](${CLAUDE_SKILL_DIR}/references/analyzing-failures.md) | “看看日志”“帮我查原因” |
| **测试修复** | See [references/fixing-tests.md](${CLAUDE_SKILL_DIR}/references/fixing-tests.md) | “修一下测试”“给我修复方案” |

---

## 执行步骤

1. **测试 vs 实现判定**（Step 0）
2. 分类用户意图（分析或修复）
3. 判断复杂度（见下方）
4. 从上面的“功能详情”读取合适的参考文件，或启动 `ci-cd-fixer` 子代理
5. 检查结果，并在需要时重试

### Step 0: 测试 vs 实现判定（质量门）

CI 失败时，先做原因切分：

```
CI 失敗報告
    ↓
┌─────────────────────────────────────────┐
│           测试 vs 实现判定             │
├─────────────────────────────────────────┤
│  分析错误原因：                        │
│  ├── 实现有误 → 修实现                  │
│  ├── 测试过旧 → 先向用户确认            │
│  └── 环境问题 → 修环境                  │
└─────────────────────────────────────────┘
```

#### 禁止事项（防止篡改）

```markdown
⚠️ CI 失败时的禁止事项

以下“解决方式”一律禁止：

| 禁止项 | 例子 | 正确做法 |
|------|-----|-----------|
| 跳过测试 | `it.skip(...)` | 修实现 |
| 删除断言 | 删除 `expect()` | 核对正确期望值 |
| 绕过 CI 检查 | `continue-on-error` | 修根因 |
| 放宽 lint 规则 | `eslint-disable` | 修代码 |
```

#### 判断流程

```markdown
🔴 CI 失败了

**需要判断的是**:

1. **实现错了** → 修实现 ✅
2. **测试期望值过旧** → 先向用户确认
3. **环境有问题** → 修环境配置

⚠️ 禁止篡改测试（例如跳过测试、删除断言）

当前属于哪一种？
```

#### 需要批准时

如果测试 / 配置修改确实不可避免：

```markdown
## 🚨 测试 / 配置变更批准请求

### 理由
[为什么必须做这个改动]

### 变更内容
[差异]

### 备选方案评估
- [ ] 已确认无法通过修实现来解决

等待用户明确批准
```

### 利用 Git log 扩展参数（CC 2.1.49+）

在 CI 失败时，可利用结构化日志定位导致失败的 commit。

#### 定位问题 commit

```bash
# 用结构化格式分析 commit
git log --format="%h|%s|%an|%ad" --date=short -10

# 按拓扑顺序做时序分析
git log --topo-order --oneline -20

# 把变更文件和问题 commit 关联起来
git log --raw --oneline -5
```

#### 主要使用场景

| 用途 | 参数 | 效果 |
|------|--------|------|
| **定位失败原因** | `--format="%h|%s"` | 结构化显示 commit 列表 |
| **按时间追踪** | `--topo-order` | 按合并顺序追踪 |
| **查看影响范围** | `--raw` | 展示文件改动细节 |
| **排除 merge 干扰** | `--cherry-pick --no-merges` | 只提取真实提交 |

#### 出力例

```markdown
🔍 CI 失敗原因分析

最近的 commits（结构化）:
| Hash | Subject | Author | Date |
|------|---------|--------|------|
| a1b2c3d | feat: update API | Alice | 2026-02-04 |
| e4f5g6h | test: add tests | Bob | 2026-02-03 |

变更文件（--raw）:
├── src/api/endpoint.ts (Modified) ← 这里出现了类型错误
├── tests/api.test.ts (Modified)
└── package.json (Modified)

→ 很可能是 a1b2c3d 这个 commit 引起的
  类型错误: src/api/endpoint.ts:42
```

## 子代理协作

满足以下条件时，通过 Task tool 启动 `ci-cd-fixer`：

- 出现“修复 → 重跑 → 再失败”的循环 **2 次以上**
- 或者错误横跨多个文件，属于复杂情况

**启动方式：**

```
Task tool:
  subagent_type="ci-cd-fixer"
  prompt="请诊断并修复 CI 失败。错误日志: {error_log}"
```

`ci-cd-fixer` 以安全优先方式运行（默认 dry-run 模式）。
详情见 `agents/ci-cd-fixer.md`。

---

## 面向 VibeCoder

```markdown
🔧 当 CI 挂掉时，可以这样说

1. **“CI 挂了”“变红了”**
   - 表示自动测试失败了

2. **“为什么失败？”**
   - 表示你想让系统帮你查原因

3. **“修一下”**
   - 表示让系统尝试自动修复

💡 重要：禁止用“糊弄测试”的方式修复
   - ❌ 删除测试、跳过测试
   - ⭕ 正确修代码

如果你怀疑“是测试本身写错了”，
也要先确认，再决定如何处理
```
