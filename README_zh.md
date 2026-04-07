<p align="center">
  <img src="docs/images/claude-harness-logo-with-text.png" alt="Claude Harness" width="400">
</p>

<p align="center">
  <strong>Plan. Work. Review. Ship.</strong><br>
  <em>把 Claude Code 变成有纪律、可追踪、可复验的开发搭档。</em>
</p>

<p align="center">
  <a href="https://github.com/Chachamaru127/claude-code-harness/releases/latest"><img src="https://img.shields.io/github/v/release/Chachamaru127/claude-code-harness?display_name=tag&sort=semver" alt="Latest Release"></a>
  <a href="LICENSE.md"><img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License"></a>
  <a href="docs/CLAUDE_CODE_COMPATIBILITY.md"><img src="https://img.shields.io/badge/Claude_Code-v2.1+-purple.svg" alt="Claude Code"></a>
  <img src="https://img.shields.io/badge/Skills-5_Verbs-orange.svg" alt="Skills">
  <img src="https://img.shields.io/badge/Core-TypeScript-blue.svg" alt="TypeScript Core">
</p>

<p align="center">
  <a href="README.md">English</a> | 简体中文 | <a href="README_ja.md">日本語</a>
</p>

---

## 为什么用 Harness？

Claude Code 本身很强，但默认工作流不一定稳定。Harness 把它整理成一条更容易信任、也更不容易跑偏的交付闭环。

<p align="center">
  <img src="assets/readme-visuals-zh/generated/why-harness-pillars.svg" alt="Claude Harness 带来的变化：共享计划、运行时防护、可重复验证" width="860">
</p>

5 个动词技能把 setup、plan、work、review、release 串到同一条路径上；TypeScript guardrail engine 负责保护执行；验证则可以在需要时重复运行。

## 30 秒安装

```bash
# 在你的项目里启动 Claude Code
claude

# 添加 marketplace 并安装
/plugin marketplace add Chachamaru127/claude-code-harness
/plugin install claude-code-harness@claude-code-harness-marketplace

# 初始化项目
/harness-setup
```

安装完成后，建议从 `/harness-plan` 开始。

## 一句话版

如果你不想先看完文档，直接执行：

```bash
/harness-work all
```

这条命令会在计划获批后跑完整个闭环：计划 → 并行实现 → 复核 → 提交。

<p align="center">
  <img src="assets/readme-visuals-zh/work-all-flow.svg" alt="/work all 流程图" width="700">
</p>

> ⚠️ 这是实验性工作流。正式依赖前，请先阅读 [docs/evidence/work-all.md](docs/evidence/work-all.md) 里的成功/失败契约。

## 5 动词工作流

<p align="center">
  <img src="assets/readme-visuals-zh/generated/core-loop.svg" alt="Plan → Work → Review 循环" width="560">
</p>

### 0. Setup

```bash
/harness-setup
```

初始化项目文件、规则和命令面，确保后续流程遵循同一套约定。

### 1. Plan

```bash
/harness-plan
```

把需求整理成带验收标准的 `Plans.md`。

### 2. Work

```bash
/harness-work
/harness-work --parallel 5
```

支持自动判定并行度，也支持显式指定并行 worker 数量。

<p align="center">
  <img src="assets/readme-visuals-zh/parallel-workers.svg" alt="并行 worker" width="640">
</p>

### 3. Review

```bash
/harness-review
```

<p align="center">
  <img src="assets/readme-visuals-zh/review-perspectives.svg" alt="四视角评审" width="640">
</p>

| 视角 | 关注点 |
|------|--------|
| Security | 漏洞、注入、认证 |
| Performance | 瓶颈、内存、扩展性 |
| Quality | 模式、命名、可维护性 |
| Accessibility | WCAG、读屏器、可访问性 |

### 4. Release

```bash
/harness-release
```

在实现和评审完成后，整理 CHANGELOG、标签以及发布交接所需内容。

## 安全防护

<p align="center">
  <img src="assets/readme-visuals-zh/generated/safety-guardrails.svg" alt="安全防护系统" width="640">
</p>

Harness v3 通过 `core/` 下的 **TypeScript guardrail engine** 为仓库提供运行时保护。它覆盖破坏性命令、受保护路径、敏感文件写入、跳过校验参数等常见风险点。

运行时差异和细节可参考 [docs/hardening-parity.md](docs/hardening-parity.md)。

## 关键命令

| 命令 | 作用 |
|------|------|
| `/harness-plan` | 生成或更新 `Plans.md` |
| `/harness-work` | 执行任务，支持并行 |
| `/harness-work all` | 按已批准计划跑完整闭环 |
| `/harness-review` | 多视角代码评审 |
| `/harness-release` | 整理发布产物 |
| `/harness-setup` | 初始化项目 |
| `/memory` | 管理 SSOT / 记忆文件 |

## 延伸阅读

| 文档 | 用途 |
|------|------|
| [CHANGELOG.md](CHANGELOG.md) | 版本历史 |
| [docs/CLAUDE_CODE_COMPATIBILITY.md](docs/CLAUDE_CODE_COMPATIBILITY.md) | 兼容性与要求 |
| [docs/distribution-scope.md](docs/distribution-scope.md) | 分发范围说明 |
| [docs/evidence/work-all.md](docs/evidence/work-all.md) | Work All 证据包与契约 |
| [docs/CURSOR_INTEGRATION.md](docs/CURSOR_INTEGRATION.md) | 2-Agent 集成 |
| [docs/benchmark-rubric.md](docs/benchmark-rubric.md) | 证据评分标准 |
| [docs/positioning-notes.md](docs/positioning-notes.md) | 对外定位文案 |
| [docs/content-layout.md](docs/content-layout.md) | 源文档与生成产物布局 |

## 贡献

欢迎提交 Issue 和 PR。开始前请先阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 许可证

**MIT License**，可自由使用、修改和商用。

[English](LICENSE.md) | [简体中文](LICENSE.zh.md) | [日本語](LICENSE.ja.md)
