---
name: payments
description: "实现支付功能（Stripe）。当你想加入订阅或一次性支付时使用。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Payments Skill

这是一个通过 Stripe 实现支付功能的技能。

---

## 触发短语

- “我想加支付”
- “帮我接 Stripe”
- “做一下订阅”
- “加一次性购买”

---

## 功能

- 订阅（月付 / 年付）
- 一次性支付
- Webhook（支付完成通知）
- Customer Portal（改套餐、取消等）

---

## 执行流程

1. 确认项目结构
2. 选择订阅或一次性支付
3. 安装 Stripe SDK
4. 创建支付页面
5. 配置 Webhook endpoint
6. 指导用户配置环境变量
