# Claude Code Harness v3.10 —— X（Twitter）发文线程

> **发布时间**: 工作日 19:00-21:00（工程师下班后的黄金时段）
> **目标人群**: 对 AI 辅助开发感兴趣的开发者

---

### 🧵 1/6

让 Claude Code 以 “Plan → Work → Review” 方式自律运行的 Harness，已经来到 v3.10。

我们把 Claude Code 2.1.50〜2.1.74 的全部能力整理成了一个统一 Feature Table，收进了 50 多个条目。

“这个功能到底该怎么用？”的答案，都集中在这里了。

🔗 github.com/Chachamaru127/claude-code-harness

#ClaudeCode #AIDevTools #Harness

---

### 🧵 2/6

⚡ Auto Mode 适配

Auto Mode 最初是以 Claude Code 的 Research Preview 形式出现的。

Harness 把从 `bypassPermissions` 过渡到 Auto Mode 的路径梳理清楚了。

- shipped default 仍保持为 `bypassPermissions`
- `--auto-mode` 作为 opt-in 分阶段引入
- 结合 hooks 的多层防御，尽量安全地实现自主运行

这是通往“安全的 AI 自主运行”的现实桥梁。

#ClaudeCode #AutoMode #AIDevTools

---

### 🧵 3/6

🤖 Agent Teams 进一步进化

我们为 `SubagentStart` / `SubagentStop` 加入了 matcher，因此现在可以分别追踪 Worker、Reviewer、Scaffolder、Video Generator 的启动与停止。

另外还包括：
- 自动管理任务依赖关系
- 遵循官方 5-6 tasks / teammate 的最佳实践
- 在 agent 定义中声明式写入 `permissionMode`

团队的可见性和可控性又提升了一层。

#ClaudeCode #AgentTeams #Harness

---

### 🧵 4/6

🛠️ 开发体验显著提升

📊 Status Line —— 持续显示上下文使用率、成本和 git 状态。超过 90% 会用红色警告。

⏪ Checkpointing —— 用 `/rewind` 回到会话中的任意位置，适合从调试迷路中脱身。

🔒 Sandboxing —— 操作系统级的文件系统 / 网络隔离，是 `bypassPermissions` 的补充层。

这些都不是炫技功能，但都是每天会碰到的东西。

#ClaudeCode #DevEx #AIDevTools

---

### 🧵 5/6

📖 Feature Table 完全版

Claude Code 2.1.50〜2.1.74 的能力如何被 Harness 实际利用，我们把它们全部收进了一个表里。

50+ 个条目，超过 1000 行。

Agent Memory、Worktree、Hooks、Chrome Integration、LSP 集成、1M Context……

这几乎可以说是一份面向开发者的“Claude Code 功能辞典”。

🔗 docs/CLAUDE-feature-table.md

#ClaudeCode #Harness #AIDevTools

---

### 🧵 6/6

🔄 Harness 是 self-referential 的

这个插件本身，就在用 Harness 改进它自己。

通过 `/breezing` 启动 Agent Teams → 由 Worker 实现 → Reviewer 评审 → 最终写出 Harness 自己的代码。

这几乎就是 dogfooding 的极致了。

如果你也想试试 👇
🔗 github.com/Chachamaru127/claude-code-harness

⭐ 给个 star 会很有鼓励

#ClaudeCode #AIDevTools #Harness

---

## 图片提示词候选（供 Nano Banana Pro / Gemini 生成使用）

### Post 1 用

```
A sleek infographic showing the "Plan → Work → Review" cycle as three interconnected nodes in a circular flow diagram. Dark background with blue and purple gradient accents. Text "v3.10" prominently displayed. "50+ Features" badge in the corner. Modern tech aesthetic, clean lines, minimal design. Simplified Chinese labels for each node: 计划, 实施, 评审. 16:9 aspect ratio.
```

### Post 2 用

```
A diagram showing a migration path from "bypassPermissions" to "Auto Mode" with a bridge metaphor. Left side labeled "Current: bypassPermissions" in blue, right side "Future: Auto Mode" in green, bridge in the middle with safety guardrails. Shield icons representing Hooks defense layers. Dark tech background. 16:9 aspect ratio.
```

### Post 3 用

```
Four agent icons (Worker, Reviewer, Scaffolder, Video Generator) arranged around a central monitoring dashboard with tracking lines for each role. Each agent has a distinct color: Worker in blue, Reviewer in green, Scaffolder in orange, Video Generator in magenta. Metrics and status indicators floating around each agent. "SubagentStart/Stop" label. Dark background, modern UI style. 16:9 aspect ratio.
```

### Post 4 用

```
A developer's terminal screen showing three feature panels: Left panel shows a status bar with context usage meter (gradient from green to yellow to red at 90%), cost counter, and git branch. Center panel shows a timeline with rewind points marked as checkpoints. Right panel shows a sandbox container with lock icon. Dark theme terminal aesthetic. "DevEx" header text. 16:9 aspect ratio.
```

### Post 5 用

```
A large reference book or encyclopedia open to a two-page spread, with a dense feature table visible on the pages. "50+" floating above the book as a badge. Small icons representing different features scattered around: gears, terminal, brain, shield, git branch. Title "Claude Code Feature Dictionary" on the cover. Blue and purple color scheme, dark background. 16:9 aspect ratio.
```

### Post 6 用

```
An ouroboros (snake eating its own tail) reimagined as a code loop: a plugin icon that points to itself with arrows labeled "improve". The cycle shows: "Harness writes code" → "Code improves Harness" → repeat. GitHub star icon in the corner with a sparkle effect. "Self-Referential" label. Minimal, modern design with dark background and accent colors. 16:9 aspect ratio.
```
