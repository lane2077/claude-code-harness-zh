---
name: payments
description: "支付功能实现（Stripe）。适用于需要增加订阅或一次性支付的场景。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Payments Skill

用于基于 Stripe 实现支付功能的技能。

---

## 触发语

- “我想加支付”
- “帮我接入 Stripe”
- “帮我做订阅”
- “帮我加一次性支付”

---

## 功能

- 订阅（月付 / 年付）
- 一次性支付
- Webhook（決済完了通知）
- 客户门户（改套餐、取消）

---

## 执行流程

1. 检查项目结构
2. 选择订阅或一次性支付
3. 安装 Stripe SDK
4. 创建支付页面
5. 配置 Webhook 端点
6. 引导设置环境变量
