# 典型工作流示例

展示双 Agent 工作流的实际推进方式。

---

## 例1: 新機能開発

### Phase 1: PM（Cursor）创建任务

```markdown
# Plans.md

## 🟡 未开始的任务

- [ ] 用户资料编辑功能 `pm:待处理`
  - 编辑姓名、邮箱、头像
  - 带校验
  - 保存修改历史
```

**PM 的发言**: “请 Claude Code 来实现资料编辑功能”

---

### Phase 2: Claude Code 开始工作

```bash
# 在 Claude Code 中执行
/work
```

**Claude Code 的动作**:
1. 读取 Plans.md
2. 检测到 `pm:待处理` 任务
3. 将标记更新为 `cc:WIP`
4. 开始实现
5. 通过 `/harness-review` 做质量评审
6. 如果有指摘就修复 → 再评审（循环最多 3 次）
7. Review OK → Auto-commit

```markdown
# Plans.md（更新后）

## 🔴 进行中的任务

- [ ] 用户资料编辑功能 `cc:WIP`
  - 编辑姓名、邮箱、头像
  - 带校验
  - 保存修改历史
  - 相关文件:
    - `src/components/ProfileForm.tsx`
    - `src/lib/api/profile.ts`
```

---

### Phase 3: Claude Code 提交完成汇报（仅 2-Agent）

当 Review 通过且 Auto-commit 完成后，在 2-Agent 模式下执行 `/handoff-to-cursor` 向 PM 汇报。

> **Solo 模式下不需要 handoff**，Review OK → Auto-commit 后 `/work` 就算完成。

```bash
# 在 Claude Code 中执行（仅 2-Agent 模式）
/handoff-to-cursor
```

**生成的报告**:

```markdown
## 📋 完成汇报: 用户资料编辑功能

### 实现内容
- 创建 ProfileForm 组件
- 增加资料 API 端点
- 用 Zod 做校验
- 增加修改历史表

### 变更文件
- src/components/ProfileForm.tsx (+150 lines)
- src/lib/api/profile.ts (+80 lines)
- src/lib/validations/profile.ts (+25 lines)
- prisma/schema.prisma (+10 lines)

### 评审结果
✅ harness-review APPROVE（无 Critical / High 问题）

### 测试结果
✅ 全部测试通过 (12/12)

### 下一步动作
- [ ] 在 staging 环境验证行为
- [ ] 做设计评审
```

---

### Phase 4: PM 确认

```markdown
# Plans.md（PM 更新后）

## 🟢 已完成任务

- [x] 用户资料编辑功能 `pm:已确认` (2024-01-15)
```

---

## 示例 2: 紧急 Bug 修复

### PM 的紧急请求

```markdown
## 🟡 未开始的任务

- [ ] 🔥 【紧急】修复登录错误 `pm:待处理`
  - 现象: 某些用户无法登录
  - 错误: "Invalid token format"
  - 优先级: 最高
```

### Claude Code 的处理

1. 通过 `/work` 开始处理
2. 排查错误日志
3. 定位并修复原因
4. 补充测试
5. 通过 `/harness-review` 评审（有指摘就修复 → 再评审）
6. Review OK → Auto-commit
7. 用 `/handoff-to-cursor` 提交完成汇报（仅 2-Agent；Solo 模式可省略）

---

## 示例 3: CI 失败时自动修复

### CI 失败

```
GitHub Actions: ❌ Build failed
- TypeScript error in src/utils/date.ts:45
```

### Claude Code 的自动处理

1. 检测到错误
2. 修复类型错误
3. 重新提交并推送

**如果失败 3 次**:

```markdown
## ⚠️ CI 升级处理

已经尝试修复 3 次，但仍未解决。

### 已尝试的修复
1. 增加类型注解 → 失败
2. 更新类型定义文件 → 失败
3. 调整 tsconfig → 失败

### 推测原因
外部库的类型定义可能已经过时

### 推荐动作
- [ ] 把 `@types/xxx` 升级到最新版
- [ ] 检查库本身的版本
```

---

## 示例 4: 并行执行任务

### 有多个任务时

```markdown
## 🟡 未开始的任务

- [ ] 重构 Header 组件 `cc:TODO`
- [ ] 重构 Footer 组件 `cc:TODO`
- [ ] 为工具函数补测试 `cc:TODO`
```

### 执行 `/work` 时

Claude Code 会判断是否适合并行执行：
- 独立任务 → 并行执行
- 存在依赖关系 → 串行执行

```
🚀 开始并行执行
├─ Agent 1: Header 重构
├─ Agent 2: Footer 重构
└─ Agent 3: 补测试
```
