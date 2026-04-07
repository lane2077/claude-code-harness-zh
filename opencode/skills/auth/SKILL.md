---
name: auth
description: "实现认证与支付功能，支持 Clerk、Supabase Auth 和 Stripe。用户提到登录、认证、支付、订阅或 Stripe 时使用。不要用于：通用 UI 工作、数据库设计或非认证类功能。"
description-en: "Implements authentication and payment features using Clerk, Supabase Auth, or Stripe. Use when user mentions login, authentication, payments, subscriptions, or Stripe. Do NOT load for: general UI work, database design, or non-auth features."
description-zh: "实现认证与支付功能，支持 Clerk、Supabase Auth 和 Stripe。用户提到登录、认证、支付、订阅或 Stripe 时使用。不要用于：通用 UI 工作、数据库设计或非认证类功能。"
description-ja: "实现认证与支付功能，支持 Clerk、Supabase Auth 和 Stripe。用户提到登录、认证、支付、订阅或 Stripe 时使用。不要用于：通用 UI 工作、数据库设计或非认证类功能。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
user-invocable: false
---

# Auth Skills

这是一组负责实现认证与支付功能的技能。

## 功能详情

| 功能 | 详情 |
|------|------|
| **认证功能** | See [references/authentication.md](${CLAUDE_SKILL_DIR}/references/authentication.md) |
| **支付功能** | See [references/payments.md](${CLAUDE_SKILL_DIR}/references/payments.md) |

## 执行步骤

1. **质量判定门**（Step 0）
2. 将用户请求分类（认证或支付）
3. 从上面的“功能详情”中读取合适的参考文件
4. 按照参考内容实现

### Step 0: 质量判定门（安全检查清单）

认证与支付功能天然具有较高安全风险，因此在开始前必须先展示以下检查项：

```markdown
🔐 安全检查清单

这项工作对安全非常关键，请先确认以下内容：

### 认证相关
- [ ] 密码是否已哈希（bcrypt/argon2）
- [ ] 会话管理是否安全（HTTPOnly Cookie）
- [ ] 是否实现了 CSRF 防护
- [ ] 是否有限流（防暴力破解）

### 支付相关
- [ ] 不在服务端保存敏感信息（如卡号）
- [ ] 正确使用 Stripe / 支付服务商 SDK
- [ ] 校验 Webhook 签名
- [ ] 防止金额被篡改（由服务端最终确认金额）

### 通用
- [ ] 错误信息是否过于详细（防止信息泄露）
- [ ] 日志中是否输出了敏感信息
```

### 安全等级提示

```markdown
⚠️ 注意级别: 🔴 高

这个功能存在以下风险：
- 认证信息泄露
- 非法访问
- 支付被恶意操作

建议由专业人员再做一次安全评审。
```

### 面向 VibeCoder

```markdown
🔐 为了更安全地实现登录和支付功能

1. **密码一定要做“哈希化”**
   - 保存成不可逆形式
   - 即使数据泄露也相对安全

2. **不要把卡信息存到自己的服务器**
   - 交给 Stripe 这类专业服务处理
   - 自己的服务器不要保存这类数据

3. **错误信息要保持模糊**
   - 不要说“密码错了”，而说“认证失败”
   - 不给恶意用户额外提示
```
