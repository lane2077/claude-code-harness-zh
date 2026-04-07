---
name: core-diff-aware-editing
description: "用最小差异编辑文件，尽量降低对现有代码的影响。"
allowed-tools: ["Read", "Edit"]
---

# Diff-Aware Editing

这是一个在编辑文件时尽量只做最小差异修改的技能。
它能避免破坏现有代码，并让改动更易于评审。

---

## 基本原则

### 1. Read Before Edit

**一定要先读目标文件，再动手编辑**

```
❌ 不好的例子: 用 Write 工具整份覆盖文件
✅ 好的例子: 先 Read → 确认内容 → 再用 Edit 只改必要部分
```

### 2. 优先最小差异

改动要尽量控制在必要最小范围：

- 保持现有缩进和格式
- 保留已有注释
- 遵循现有风格

### 3. 以有意义的单位修改

```typescript
// ❌ 不好的例子: 把无关改动混在一起
// 新增函数 + 格式调整 + import 整理

// ✅ 好的例子: 专注于一个变更
// 只新增函数
```

---

## Edit 工具的用法

### 模式 1: 简单替换

```
old_string: "const value = 1"
new_string: "const value = 2"
```

### 模式 2: 添加代码块

```
old_string: "// TODO: implement feature"
new_string: "// Feature implemented
const feature = () => {
  // implementation
}"
```

### 模式 3: 修改函数

```
old_string: "function getData() {
  return []
}"
new_string: "function getData() {
  const data = fetchData()
  return data
}"
```

---

## 需要避免的模式

### 1. 整个文件重写

```
❌ 用 Write 工具把 100 行文件整份重写
✅ 用 Edit 工具只改那 5 行真正需要改的地方
```

### 2. 混入格式改动

```
❌ 在新增功能的同时顺手改缩进
✅ 只做功能改动，格式调整另起一个提交
```

### 3. 添加不必要的空行或注释

```
❌ 强行套用自己的风格
✅ 遵循已有风格
```

---

## 编辑前检查清单

1. [ ] 已用 Read 看过目标文件
2. [ ] 已定位需要修改的位置
3. [ ] 已理解现有风格（缩进、命名规则）
4. [ ] 已确认改动是否在 `paths.allowed_modify` 允许范围内
5. [ ] 已能想清修改后的行为

---

## 编辑后的确认

```bash
# 查看差异
git diff

# 检查改动行数（是否过大）
git diff --stat

# 检查是否有语法错误
npm run build 2>&1 | head -20
# 或者
npx tsc --noEmit
```

---

## 编辑多个文件时

如果需要同时编辑多个文件：

1. **按依赖顺序**: 类型定义 → 实现 → 测试
2. **保证一致性**: 相关改动一起做
3. **中间态也能运行**: 每次修改后尽量保持可构建状态

---

## 出错时的处理

如果编辑时出错：

1. **重新确认原始代码**: 用 Read 看当前状态
2. **核对 `old_string` 是否完全匹配**: 包括空格和换行
3. **拆小重试**: 大改动拆成小步执行
