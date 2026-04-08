---
name: auth
description: "实现认证功能（Clerk / Supabase Auth 等）。当你想加入登录能力时使用。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Auth Skill

这是一个用 Clerk 或 Supabase Auth 实现认证功能的技能。

---

## 触发短语

- “帮我加登录功能”
- “加一下认证”
- “用 Clerk 做认证”
- “帮我配置 Supabase Auth”
- “加上 Google 登录”

---

## 功能

- 注册 / 登录
- 社交登录（Google、GitHub）
- 邮箱认证
- 重置密码
- 用户资料管理

---

## 执行流程

1. 确认项目结构
2. 选择 Clerk 或 Supabase Auth
3. 安装所需包
4. 生成认证配置文件
5. 创建登录 / 注册 UI
6. 配置中间件 / 受保护路由
