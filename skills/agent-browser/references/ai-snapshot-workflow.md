# AI Snapshot Workflow

面向 AI 代理的工作流，利用 agent-browser 的 `snapshot` 命令进行页面理解与操作。

---

## 概述

`snapshot` 命令会读取页面的无障碍树，并为每个元素分配引用 ID（如 `@e1`、`@e2`）。这样可以做到：

1. **不需要 CSS 选择器**：不依赖动态 ID 或 class 名
2. **上下文更清晰**：元素角色（button、input、link）一目了然
3. **操作更确定**：可以直接通过 `@e1` 这类引用稳定操作

---

## 基本工作流

### Step 1：打开页面

```bash
agent-browser open https://example.com
```

### Step 2：获取快照

```bash
agent-browser snapshot -i -c
```

**选项说明**：
- `-i, --interactive`: 只显示可交互元素（按钮、链接、输入框等）
- `-c, --compact`: 移除空结构节点，让输出更紧凑

**输出示例**：
```
✓ Example Domain
  https://example.com/

- link "Home" [ref=e1]
- link "About" [ref=e2]
- button "Login" [ref=e3]
- input "Search" [ref=e4]
- button "Search" [ref=e5]
```

### Step 3：通过元素引用操作

```bash
# 点击链接
agent-browser click @e1

# 在搜索框中输入
agent-browser fill @e4 "search query"

# 点击搜索按钮
agent-browser click @e5
```

### Step 4：确认结果

```bash
# 重新获取当前状态快照
agent-browser snapshot -i -c
```

---

## Snapshot 选项详解

### `-i, --interactive`

只显示可交互元素，适合在准备操作前先缩小范围。

```bash
# 只显示可交互元素
agent-browser snapshot -i

# 显示全部元素（包含文本节点）
agent-browser snapshot
```

### `-c, --compact`

移除空结构节点（例如无内容的 div、span）。

```bash
# 紧凑输出
agent-browser snapshot -c

# 连结构节点一起显示
agent-browser snapshot
```

### `-d, --depth <n>`

限制树的深度，适合在大页面里快速把握概要。

```bash
# 最多显示 3 层
agent-browser snapshot -d 3
```

### `-s, --selector <sel>`

将范围限制在特定选择器内。

```bash
# 只看表单内部
agent-browser snapshot -s "form.login"

# 只看导航区域
agent-browser snapshot -s "nav"
```

### 组合用法

```bash
# 推荐：interactive + compact
agent-browser snapshot -i -c

# 仅查看表单内的可交互元素
agent-browser snapshot -i -c -s "form"

# 用浅层树快速了解结构
agent-browser snapshot -i -d 2
```

---

## 按场景划分的工作流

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

# 5. 检查结果
agent-browser snapshot -i -c
agent-browser get url
```

### 表单提交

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

# 3. 填写表单
agent-browser fill @e1 "John Doe"
agent-browser fill @e2 "john@example.com"
agent-browser fill @e3 "Hello, this is a test message."

# 4. 提交
agent-browser click @e4

# 5. 确认结果
agent-browser snapshot -i -c
```

### 导航探索

```bash
# 1. 打开首页
agent-browser open https://example.com

# 2. 查看导航
agent-browser snapshot -i -c -s "nav"
# 输出:
# - link "Home" [ref=e1]
# - link "Products" [ref=e2]
# - link "About" [ref=e3]
# - link "Contact" [ref=e4]

# 3. 进入 Products 页面
agent-browser click @e2

# 4. 检查新页面结构
agent-browser snapshot -i -c
```

### 动态内容操作

```bash
# 1. 打开页面
agent-browser open https://example.com/dashboard

# 2. 获取初始快照
agent-browser snapshot -i -c

# 3. 打开下拉菜单
agent-browser click @e5

# 4. 等待动态内容加载
agent-browser wait 500

# 5. 再次快照（此时下拉菜单已显示）
agent-browser snapshot -i -c
# 新出现的元素：
# - menuitem "Option 1" [ref=e10]
# - menuitem "Option 2" [ref=e11]
# - menuitem "Option 3" [ref=e12]

# 6. 选择一个选项
agent-browser click @e11
```

---

## 故障排查

### 找不到元素时

```bash
# 获取完整快照（全部元素）
agent-browser snapshot

# 用特定选择器缩小范围
agent-browser snapshot -s "#target-element"

# 等待后重试
agent-browser wait 2000
agent-browser snapshot -i -c
```

### 动态页面

```bash
# 执行 JavaScript 后再截图
agent-browser eval "document.querySelector('#load-more').click()"
agent-browser wait 1000
agent-browser snapshot -i -c
```

### iframe 内的元素

```bash
# 获取主 frame 的快照
agent-browser snapshot -i -c

# iframe 内无法直接访问，
# 需要通过 eval 在 iframe 中执行操作
agent-browser eval "document.querySelector('iframe').contentDocument.querySelector('button').click()"
```

---

## 最佳实践

### 1. 始终从快照开始

操作前先获取快照，确认当前页面状态。

### 2. 默认使用 interactive + compact

```bash
agent-browser snapshot -i -c
```

### 3. 操作后确认状态

```bash
agent-browser click @e1
agent-browser snapshot -i -c  # 确认结果
```

### 4. 加入合适的等待

如果存在动态内容，就加入等待：

```bash
agent-browser click @e1
agent-browser wait 500
agent-browser snapshot -i -c
```

### 5. 善用会话

为了保持认证状态，建议使用会话：

```bash
agent-browser --session myapp open https://example.com/login
# ... 执行登录操作 ...
# 后续继续在同一会话中操作
agent-browser --session myapp open https://example.com/dashboard
```
