---
name: deploy-setup
description: "部署自动化配置（Vercel / Netlify 等）。当你想把项目发布出去时使用。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Deploy Setup Skill

这是一个把 Vercel / Netlify 部署流程自动化的技能。

---

## 触发短语

- “帮我把部署配好”
- “我想发到 Vercel”
- “我想部署到 Netlify”
- “帮我把生产环境配好”

---

## 功能

- Vercel / Netlify 项目创建指南
- 环境变量配置指南
- 基于 GitHub Actions 的自动部署
- 预览部署（Pull Request）

---

## 执行流程

1. 确认项目结构
2. 选择 Vercel 或 Netlify
3. 生成配置文件（`vercel.json` / `netlify.toml`）
4. 引导配置环境变量
5. 验证部署是否成功
