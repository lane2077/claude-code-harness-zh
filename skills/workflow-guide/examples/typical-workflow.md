# 典型工作流示例

展示双代理工作流的实际推进方式。

---

## 示例 1：新功能开发

### Phase 1：PM（Cursor）创建任务

```markdown
# Plans.md

## 🟡 未开始的任务

- [ ] 用户资料编辑功能 `pm:依赖中`
  - 编辑姓名、邮箱、头像
  - 带校验
  - 保存修改记录
```

**PM 的发言**: “请让 Claude Code 实现资料编辑功能。”

---

### Phase 2：Claude Code 开始工作

```bash
# 在 Claude Code 中执行
/work
```

**Claude Code 的工作**:
1. 读取 `Plans.md`
2. 检测 `pm:依赖中` 任务
3. 将标记更新为 `cc:WIP`
4. 开始实现
5. 用 `/harness-review` 做质量评审
6. 如有问题则修复并再次评审（循环，最多 3 次）
7. Review OK → Auto-commit

```markdown
# Plans.md（更新后）

## 🔴 进行中的任务

- [ ] 用户资料编辑功能 `cc:WIP`
  - 编辑姓名、邮箱、头像
  - 带校验
  - 保存修改记录
  - 相关文件:
    - `src/components/ProfileForm.tsx`
    - `src/lib/api/profile.ts`
```

---

### Phase 3：Claude Code 汇报完成（仅 2-Agent）

当 Review OK 且 Auto-commit 完成后，在 2-Agent 模式下执行 `/handoff-to-cursor` 向 PM 汇报。

> **Solo 模式下不需要 handoff**，Review OK → Auto-commit 后 `/work` 就算完成。

```bash
# 在 Claude Code 中执行（仅 2-Agent 模式）
/handoff-to-cursor
```

**生成的报告**:

```markdown
## 📋 完成汇报：用户资料编辑功能

### 实现内容
- 创建 ProfileForm 组件
- 新增资料 API 端点
- 使用 Zod 做校验
- 新增修改历史表

### 变更文件
- src/components/ProfileForm.tsx (+150 lines)
- src/lib/api/profile.ts (+80 lines)
- src/lib/validations/profile.ts (+25 lines)
- prisma/schema.prisma (+10 lines)

### 评审结果
✅ harness-review APPROVE（无 Critical/High 问题）

### 测试结果
✅ 全部测试通过 (12/12)

### 下一步动作
- [ ] 在 staging 环境验证
- [ ] 做设计评审
```

---

### Phase 4：PM 确认

```markdown
# Plans.md（PM 更新后）

## 🟢 已完成任务

- [x] 用户资料编辑功能 `pm:已确认` (2024-01-15)
```

---

## 示例 2：紧急 Bug 修复

### PM 发来的紧急请求

```markdown
## 🟡 未开始的任务

- [ ] 🔥【紧急】修复登录错误 `pm:依赖中`
  - 症状：部分用户无法登录
  - 错误："Invalid token format"
  - 优先级：最高
```

### Claude Code 的处理

1. 用 `/work` 开始处理
2. 排查错误日志
3. 定位原因并修复
4. 补充测试
5. 用 `/harness-review` 评审（有问题就修复后再评审）
6. Review OK → Auto-commit
7. 用 `/handoff-to-cursor` 汇报完成（仅 2-Agent；Solo 可省略）

---

## 示例 3：CI 失败时自动修复

### CI 失败

```
GitHub Actions: ❌ Build failed
- TypeScript error in src/utils/date.ts:45
```

### Claude Code 的自动处理

1. 检测错误
2. 修复类型错误
3. 重新提交并推送

**如果失败 3 次**：

```markdown
## ⚠️ CI 升级处理

已尝试修复 3 次，但仍无法解决。

### 已尝试的修复
1. 增加类型注解 → 失败
2. 更新类型定义文件 → 失败
3. 调整 tsconfig → 失败

### 推测原因
外部库的类型定义可能过旧

### 建议动作
- [ ] 更新 `@types/xxx` 到最新版
- [ ] 检查库本身的版本
```

---

## 示例 4：并行执行任务

### 当存在多个任务时

```markdown
## 🟡 未开始的任务

- [ ] Header 组件重构 `cc:TODO`
- [ ] Footer 组件重构 `cc:TODO`
- [ ] 为工具函数补测试 `cc:TODO`
```

### 执行 `/work` 时

Claude Code 会判断是否适合并行执行：
- 相互独立的任务 → 并行执行
- 有依赖关系 → 串行执行

```
🚀 开始并行执行
├─ Agent 1: Header 重构
├─ Agent 2: Footer 重构
└─ Agent 3: 补测试
```
