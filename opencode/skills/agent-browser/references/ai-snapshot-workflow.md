# AI Snapshot Workflow

这是一个面向 AI 代理的工作流，核心是利用 `agent-browser` 的 `snapshot` 命令。

---

## 概要

`snapshot` 命令会读取页面的可访问性树，并给每个元素附加引用 ID（如 `@e1`、`@e2`）。这样一来：

1. **不需要 CSS 选择器**: 不依赖动态 ID 或 class
2. **更容易理解上下文**: 元素角色（button、input、link）会更明确
3. **操作更确定**: 能直接通过 `@e1` 这类引用来操作

---

## 基本工作流

### Step 1: 打开页面

```bash
agent-browser open https://example.com
```

### Step 2: 获取快照

```bash
agent-browser snapshot -i -c
```

**参数说明**:
- `-i, --interactive`: 只显示可交互元素（按钮、链接、输入框等）
- `-c, --compact`: 去掉空的结构元素，让输出更紧凑

**输出示例**:
```
✓ Example Domain
  https://example.com/

- link "Home" [ref=e1]
- link "About" [ref=e2]
- button "Login" [ref=e3]
- input "Search" [ref=e4]
- button "Search" [ref=e5]
```

### Step 3: 通过元素引用操作

```bash
# 点击链接
agent-browser click @e1

# 向搜索表单输入
agent-browser fill @e4 "search query"

# 点击搜索按钮
agent-browser click @e5
```

### Step 4: 确认结果

```bash
# 对新状态重新做快照
agent-browser snapshot -i -c
```

---

## Snapshot 参数细节

### `-i, --interactive`

只显示可交互元素。适合在需要缩小操作范围时使用。

```bash
# 仅显示交互元素
agent-browser snapshot -i

# 显示全部元素（包括文本节点）
agent-browser snapshot
```

### `-c, --compact`

去除空的结构元素（例如没有内容的 div、span）。

```bash
# 紧凑输出
agent-browser snapshot -c

# 包含完整结构显示
agent-browser snapshot
```

### `-d, --depth <n>`

限制树的深度。适合在大页面里快速掌握概要。

```bash
# 最深到第 3 层
agent-browser snapshot -d 3
```

### `-s, --selector <sel>`

把范围限制在指定 selector 内。

```bash
# 仅看表单内部
agent-browser snapshot -s "form.login"

# 仅看导航区域
agent-browser snapshot -s "nav"
```

### 参数组合

```bash
# 推荐：interactive + compact
agent-browser snapshot -i -c

# 只显示表单内的交互元素
agent-browser snapshot -i -c -s "form"

# 用浅层树快速看概要
agent-browser snapshot -i -d 2
```

---

## 按场景分类的工作流

### 登录流程

```bash
# 1. 打开登录页
agent-browser open https://example.com/login

# 2. 获取快照
agent-browser snapshot -i -c
# 输出:
# - input "Email" [ref=e1]
# - input "Password" [ref=e2]
# - button "Login" [ref=e3]
# - link "Forgot password?" [ref=e4]

# 3. 输入登录信息
agent-browser fill @e1 "user@example.com"
agent-browser fill @e2 "password123"

# 4. 点击登录按钮
agent-browser click @e3

# 5. 确认结果
agent-browser snapshot -i -c
agent-browser get url
```

### 提交表单

```bash
# 1. 打开表单页面
agent-browser open https://example.com/contact

# 2. 获取表单区域快照
agent-browser snapshot -i -c -s "form"
# 输出:
# - input "Name" [ref=e1]
# - input "Email" [ref=e2]
# - textarea "Message" [ref=e3]
# - button "Send" [ref=e4]

# 3. 向表单输入内容
agent-browser fill @e1 "John Doe"
agent-browser fill @e2 "john@example.com"
agent-browser fill @e3 "Hello, this is a test message."

# 4. 提交
agent-browser click @e4

# 5. 确认
agent-browser snapshot -i -c
```

### 导航探索

```bash
# 1. 打开首页
agent-browser open https://example.com

# 2. 检查导航
agent-browser snapshot -i -c -s "nav"
# 输出:
# - link "Home" [ref=e1]
# - link "Products" [ref=e2]
# - link "About" [ref=e3]
# - link "Contact" [ref=e4]

# 3. 进入 Products 页面
agent-browser click @e2

# 4. 查看新页面结构
agent-browser snapshot -i -c
```

### 处理动态内容

```bash
# 1. 打开页面
agent-browser open https://example.com/dashboard

# 2. 获取初始快照
agent-browser snapshot -i -c

# 3. 打开下拉菜单
agent-browser click @e5

# 4. 等待（让动态内容加载）
agent-browser wait 500

# 5. 重新获取快照（此时下拉菜单已经显示）
agent-browser snapshot -i -c
# 出现了新的元素:
# - menuitem "Option 1" [ref=e10]
# - menuitem "Option 2" [ref=e11]
# - menuitem "Option 3" [ref=e12]

# 6. 选择某个选项
agent-browser click @e11
```

---

## 故障排查

### 找不到元素

```bash
# 获取完整快照（全部元素）
agent-browser snapshot

# 用特定 selector 缩小范围
agent-browser snapshot -s "#target-element"

# 等待后重试
agent-browser wait 2000
agent-browser snapshot -i -c
```

### 动态页面

```bash
# 执行 JavaScript 后重新做快照
agent-browser eval "document.querySelector('#load-more').click()"
agent-browser wait 1000
agent-browser snapshot -i -c
```

### iframe 内的元素

```bash
# 先获取主框架快照
agent-browser snapshot -i -c

# 因为不能直接访问 iframe 内部，
# 所以用 eval 在 iframe 内执行操作
agent-browser eval "document.querySelector('iframe').contentDocument.querySelector('button').click()"
```

---

## 最佳实践

### 1. 总是先做快照

操作之前一定要先做快照，先掌握当前状态。

### 2. 默认使用 interactive + compact

```bash
agent-browser snapshot -i -c
```

### 3. 操作后要确认状态

```bash
agent-browser click @e1
agent-browser snapshot -i -c  # 确认结果
```

### 4. 加入合适的等待

如果有动态内容，就要加入等待：

```bash
agent-browser click @e1
agent-browser wait 500
agent-browser snapshot -i -c
```

### 5. 利用会话

为了保持登录态，建议用会话：

```bash
agent-browser --session myapp open https://example.com/login
# ... 执行登录操作 ...
# 之后继续在同一个会话里操作
agent-browser --session myapp open https://example.com/dashboard
```
