---
name: ci-fix-failing-tests
description: "用于修复 CI 中失败测试的指南。在已经定位 CI 失败原因、准备尝试自动修复时使用。"
allowed-tools: ["Read", "Edit", "Bash"]
---

# CI Fix Failing Tests

这是一个修复 CI 失败测试的技能。
它既可以修测试代码，也可以修对应的实现代码。

---

## 输入

- **失败测试信息**：测试名、报错信息
- **测试文件**：失败测试的源码
- **被测代码**：测试对应的实现

---

## 输出

- **修复后的代码**：测试或实现的改动
- **测试通过确认**

---

## 执行步骤

### Step 1: 确定失败测试

```bash
# 在本地运行测试
npm test 2>&1 | tail -50

# 只运行特定文件的测试
npm test -- {{test-file}}
```

### Step 2: 分类错误类型

#### 类型 A：断言失败

```
Expected: "expected value"
Received: "actual value"
```

→ 说明实现与预期不一致，或者测试期望值本身写错了

#### 类型 B：超时

```
Timeout - Async callback was not invoked within the 5000ms timeout
```

→ 说明异步处理没有完成，或者耗时过长

#### 类型 C：类型错误

```
TypeError: Cannot read properties of undefined
```

→ 说明可能存在 null/undefined 访问，或初始化问题

#### 类型 D：Mock 相关

```
expected mockFn to have been called
```

→ 说明 mock 配置不足，或者目标调用根本没有发生

### Step 3: 确定修复策略

```markdown
## 修复策略判断

1. **如果测试是对的** → 修实现
2. **如果实现是对的** → 修测试
3. **如果两边都要改** → 优先修实现

判断依据：
- 对照规格 / 需求，哪边才是正确的
- 最近改了什么
- 会不会影响其他测试
```

### Step 4: 实施修复

#### 修复断言失败

```typescript
// 如果测试期望值写错了
it('calculates correctly', () => {
  // 修正前
  expect(calculate(2, 3)).toBe(5)
  // 修复后（如果规格要求是乘法）
  expect(calculate(2, 3)).toBe(6)
})

// 如果是实现写错了
// → 去修改实现文件
```

#### 修复超时

```typescript
// 延长超时时间
it('fetches data', async () => {
  // ...
}, 10000)  // 延长到 10 秒

// 或者正确使用 async/await
it('fetches data', async () => {
  await waitFor(() => {
    expect(screen.getByText('Data')).toBeInTheDocument()
  })
})
```

#### 修复 Mock 相关问题

```typescript
// 补上 mock 配置
vi.mock('../api', () => ({
  fetchData: vi.fn().mockResolvedValue({ data: 'mock' })
}))

// 在 beforeEach 中重置
beforeEach(() => {
  vi.clearAllMocks()
})
```

### Step 5: 修复后的确认

```bash
# 重新运行失败的测试
npm test -- {{test-file}}

# 跑完整测试（确认没有引入回归）
npm test
```

---

## 常见修复模式

### 更新 Snapshot

```bash
# 更新 snapshot
npm test -- -u

# 只更新某个特定测试
npm test -- {{test-file}} -u
```

### 修复异步测试

```typescript
// 用 findBy（自动等待）
const element = await screen.findByText('Text')

// 用 waitFor
await waitFor(() => {
  expect(mockFn).toHaveBeenCalled()
})
```

### 更新 Mock 数据

```typescript
// 随着实现变化同步更新 mock
const mockData = {
  id: 1,
  name: 'Test',
  createdAt: new Date().toISOString()  // 新增字段
}
```

---

## 修复后的检查清单

- [ ] 原本失败的测试已经通过
- [ ] 没有把其他测试弄坏
- [ ] 与实现意图保持一致
- [ ] 没有把测试放宽得过头

---

## 完成报告格式

```markdown
## ✅ 测试修复完成

### 修复内容

| 测试 | 问题 | 修复 |
|-------|------|------|
| `{{测试名}}` | {{问题}} | {{修复内容}} |

### 确认结果

```
Tests: {{passed}} passed, {{total}} total
```

### 下一步动作

“提交一下” 或 “重跑 CI”
```

---

## 注意事项

- **不要删除测试**：删除只能作为最后手段
- **skip 只能临时使用**：禁止永久性 skip
- **要定位根因**：避免只做表面修补
