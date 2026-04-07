---
name: ci-fix-failing-tests
description: "用于修复 CI 中失败测试的指南。适用于在已定位 CI 失败原因后尝试自动修复。"
allowed-tools: ["Read", "Edit", "Bash"]
---

# CI Fix Failing Tests

这是一个用于修复 CI 中失败测试的技能。
它可以修改测试代码，也可以修改被测实现代码。

---

## 输入

- **失败测试信息**: 测试名、错误信息
- **测试文件**: 失败测试的源文件
- **被测代码**: 对应实现代码

---

## 输出

- **修复后的代码**: 包括测试或实现的修复
- **测试通过确认**

---

## 执行步骤

### Step 1: 定位失败测试

```bash
# 在本地运行测试
npm test 2>&1 | tail -50

# 运行指定文件的测试
npm test -- {{test-file}}
```

### Step 2: 分类错误类型

#### 类型 A: 断言失败

```
Expected: "expected value"
Received: "actual value"
```

→ 说明实现与预期不一致，或测试期望值本身有误

#### 类型 B: 超时

```
Timeout - Async callback was not invoked within the 5000ms timeout
```

→ 异步处理没有完成，或耗时过长

#### 类型 C: 类型错误

```
TypeError: Cannot read properties of undefined
```

→ 可能是访问了 null / undefined，或初始化有问题

#### 类型 D: mock 相关问题

```
expected mockFn to have been called
```

→ 可能是 mock 配置不足，或调用本身没有发生

### Step 3: 决定修复策略

```markdown
## 修复方针判断

1. **测试是对的** → 修实现
2. **实现是对的** → 修测试
3. **两边都要修** → 先修实现

判断依据:
- 对照规格和需求，哪边才是正确行为
- 最近改动了什么
- 会不会影响其他测试
```

### Step 4: 落实修复

#### 修复断言失败

```typescript
// 如果测试期望值错了
it('calculates correctly', () => {
  // 修复前
  expect(calculate(2, 3)).toBe(5)
  // 修复后（如果规格要求做乘法）
  expect(calculate(2, 3)).toBe(6)
})

// 如果实现有误
// → 修改实现文件
```

#### 修复超时

```typescript
// 延长超时时间
it('fetches data', async () => {
  // ...
}, 10000)  // 延长到 10 秒

// 或正确使用 async/await
it('fetches data', async () => {
  await waitFor(() => {
    expect(screen.getByText('Data')).toBeInTheDocument()
  })
})
```

#### 修复 mock 相关问题

```typescript
// 补充 mock 配置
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
# 重跑失败测试
npm test -- {{test-file}}

# 跑全量测试（确认没有回归）
npm test
```

---

## 常见修复模式

### 更新快照

```bash
# 更新快照
npm test -- -u

# 仅更新指定测试
npm test -- {{test-file}} -u
```

### 修复异步测试

```typescript
// 使用 findBy（自动等待）
const element = await screen.findByText('Text')

// 使用 waitFor
await waitFor(() => {
  expect(mockFn).toHaveBeenCalled()
})
```

### 更新 mock 数据

```typescript
// 按实现变更同步更新 mock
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
- [ ] 行为与实现意图一致
- [ ] 没有把测试放得过于宽松

---

## 完成汇报格式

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

可以继续说“提交吧”或“重跑 CI”
```

---

## 注意事项

- **不要删除测试**: 删除只能是最后手段
- **skip 只能临时用**: 永久 skip 是禁止的
- **要找根因**: 避免只做表面修复
