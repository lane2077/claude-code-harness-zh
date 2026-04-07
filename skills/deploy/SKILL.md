---
name: deploy
description: "部署到 Vercel 或 Netlify，把上线这件事安排妥当。用户提到部署、Vercel、Netlify、分析埋点或健康检查时使用。不要用于：实现工作、本地开发、评审或初始化。"
description-en: "Deploy to Vercel/Netlify. One-way ticket to production arranged. Use when user mentions deployment, Vercel, Netlify, analytics, or health checks. Do NOT load for: implementation work, local development, reviews, or setup."
description-zh: "部署到 Vercel 或 Netlify，把上线这件事安排妥当。用户提到部署、Vercel、Netlify、分析埋点或健康检查时使用。不要用于：实现工作、本地开发、评审或初始化。"
description-ja: "部署到 Vercel、Netlify 等生产环境。用户提到 deployment、Vercel、Netlify、analytics 或 health checks 时使用。不要用于实现工作、本地开发、评审或初始化。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
disable-model-invocation: true
argument-hint: "[vercel|netlify|health]"
context: fork
---

# Deploy Skills

这是一组负责部署与监控配置的技能。

## 功能详情

| 功能 | 详情 |
|------|------|
| **部署设置** | See [references/deployment-setup.md](${CLAUDE_SKILL_DIR}/references/deployment-setup.md) |
| **分析埋点** | See [references/analytics.md](${CLAUDE_SKILL_DIR}/references/analytics.md) |
| **環境診断** | See [references/health-checking.md](${CLAUDE_SKILL_DIR}/references/health-checking.md) |

## 执行步骤

1. 对用户请求进行分类
2. 从上面的“功能详情”中读取合适的参考文件
3. 按对应内容进行配置
