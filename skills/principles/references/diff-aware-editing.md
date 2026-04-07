---
name: core-diff-aware-editing
description: "以最小差异编辑文件，把对现有代码的影响降到最低。"
allowed-tools: ["Read", "Edit"]
---

# Diff-Aware Editing

这是一个在编辑文件时尽量保持最小差异的技能。
它能避免破坏现有代码，并让变更更容易评审。

---

## 基本原则

### 1. Read Before Edit

**必须先读取目标文件，再进行编辑**

```
❌ 反例: 用 Write 工具直接覆盖整个文件
✅ 正例: Read → 确认内容 → 用 Edit 只改必要部分
```

### 2. 优先最小差异

改动要尽可能保持在必要的最小范围内：

- 保持现有缩进与格式
- 保留现有注释
- 对齐当前代码风格

### 3. 按有意义的单位修改

```typescript
// ❌ 反例: 混入不相关改动
// 新增函数 + 改格式 + 整理 import

// ✅ 正例: 聚焦单一改动
// 只新增函数
```

---

## Edit 工具的使用方式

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

### 1. 重写整个文件

```
❌ 用 Write 工具重写一个 100 行的文件
✅ 用 Edit 工具只修改确实需要变动的 5 行
```

### 2. 混入格式改动

```
❌ 新增功能时顺手改了缩进格式
✅ 只做功能改动，格式单独提交
```

### 3. 添加不必要的空行和注释

```
❌ 强行套用自己的风格
✅ 遵循现有风格
```

---

## 编辑前检查清单

1. [ ] 已用 Read 查看目标文件
2. [ ] 已定位真正需要修改的位置
3. [ ] 已掌握现有风格（缩进、命名规则）
4. [ ] 已确认变更是否包含在 `paths.allowed_modify` 中
5. [ ] 已想清楚修改后的行为

---

## 编辑后的确认

```bash
# 差分の確認
git diff

# 変更行数の確認（大きすぎないか）
git diff --stat

# 構文エラーがないか
npm run build 2>&1 | head -20
# または
npx tsc --noEmit
```

---

## 编辑多个文件时

如果要编辑多个文件：

1. **遵循依赖顺序**: 类型定义 → 实现 → 测试
2. **保证一致性**: 相关改动同步完成
3. **中间状态也能工作**: 每次修改后都尽量保持可构建

---

## 出错时的处理

编辑时如果发生错误：

1. **重新确认原代码**: 用 Read 查看当前状态
2. **确认 old_string 是否精确匹配**: 注意空格和换行
3. **拆分后重试**: 大改动要拆成小步骤
