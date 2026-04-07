---
name: deploy-setup
description: "部署自动化配置（如 Vercel / Netlify）。适用于需要把项目发布出去的场景。"
allowed-tools: ["Read", "Write", "Edit", "Bash"]
---

# Deploy Setup Skill

用于自动化部署到 Vercel / Netlify 的技能。

---

## 触发语

- “帮我配置部署”
- “我想发到 Vercel”
- “我想部署到 Netlify”
- “帮我配置生产环境”

---

## 功能

- Vercel / Netlify 项目创建指引
- 环境变量配置指引
- 基于 GitHub Actions 的自动部署
- 预览部署（Pull Request）

---

## 执行流程

1. 检查项目结构
2. 选择 Vercel 或 Netlify
3. 生成配置文件（`vercel.json` / `netlify.toml`）
4. 引导设置环境变量
5. 验证部署是否正常
