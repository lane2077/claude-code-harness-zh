---
name: auth
description: "认证功能实现（如 Clerk / Supabase Auth）。适用于需要添加登录能力的场景。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Auth Skill

用于基于 Clerk 或 Supabase Auth 实现认证功能的技能。

---

## 触发语

- “帮我加登录功能”
- “帮我加认证”
- “用 Clerk 做认证”
- “帮我配置 Supabase Auth”
- “帮我加 Google 登录”

---

## 功能

- 注册 / 登录
- 社交登录（Google、GitHub）
- 邮箱认证
- 密码重置
- 用户资料管理

---

## 执行流程

1. 检查项目结构
2. 选择 Clerk 或 Supabase Auth
3. 安装所需依赖包
4. 生成认证配置文件
5. 创建登录 / 注册 UI
6. 设置中间件 / 受保护路由
