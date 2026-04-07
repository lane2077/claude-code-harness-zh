# GitHub Harness Plugin Benchmark

最后更新：2026-03-06

这份文档是一个带日期的快照，用来比较 GitHub 上热门的 **面向 Claude Code 的 harness / workflow 插件**，重点关注 `claude-code-harness` 在 **接入后会怎样改变日常标准流程**。

- 这不是 **人气投票**，而是 **harness 对比**
- GitHub stars 只作为“为什么选这些仓库做比较”的依据
- 先列出“接入后会变成什么标准流程”，再解释这些差异意味着什么
- 一般 AI coding agent（如 Aider、OpenHands）以及 curated list，因 **不是单体 harness**，所以不放进这张比较表

## Compared Repositories

截至 2026-03-06，我们选择了 GitHub 上公开可见、且明确主张自己是“面向 Claude Code 的多阶段 workflow / plugin / harness”，同时公开信息足够支撑比较的仓库。

| Repo | GitHub stars | Included because |
|------|--------------|------------------|
| [obra/superpowers](https://github.com/obra/superpowers) | 71,993 | 最热门的 workflow / skills 类插件之一，是必须纳入的比较对象 |
| [gotalab/cc-sdd](https://github.com/gotalab/cc-sdd) | 2,770 | 强调需求驱动开发流程的热门 Claude Code harness |
| [Chachamaru127/claude-code-harness](https://github.com/Chachamaru127/claude-code-harness) | 232 | 本仓库 |

## 用户一眼能看懂的比较表

图例：

- `✅` 接入后即可作为标准流程直接使用
- `△` 可以做到，但不是主导流程
- `—` 不是主要卖点

| 用户最关心的点 | Claude Harness | Superpowers | cc-sdd |
|------------------------|----------------|-------------|--------|
| 计划不会随着对话消失，而是留在仓库里 | ✅ | ✅ | ✅ |
| 实现能在批准后沿同一条流程继续推进 | ✅ | ✅ | △ |
| 评审会进入“完成前”的标准流程 | ✅ | ✅ | △ |
| 危险操作会被运行时 guard 拦住 | ✅ | △ | — |
| 验证可以按同一套步骤重复执行 | ✅ | △ | ✅ |
| 批准后可以一口气跑到最后 | ✅ | △ | — |

## 这些差异意味着什么

### Claude Harness

- 最强的点在于 **标准流程固化**、**运行时 guard** 和 **可重复执行的验证**
- Plan → Work → Review 作为独立导线已经齐备，甚至还有 `/harness-work all` 这种一键跑完整流程的捷径
- 它更适合那些不想“每次都靠感觉”，而是希望“每次都按同一套稳定模型推进”的人

### Superpowers

- 最强的点在于 **workflow 的广度** 和 **上手故事的清晰度**
- 从策划、实现、评审到调试，整条路径都更容易看懂，自动触发也更强
- 但相比 Harness，阻止危险操作的运行时规则，以及可重复执行的证据链，并没有作为标准流程那么突出

### cc-sdd

- 最强的点在于 **规格驱动的纪律性**
- `Requirements -> Design -> Tasks -> Implementation` 这条链路非常明确，也带有 dry-run、validate-gap、validate-design
- 但从公开导线看，独立评审流程和一键跑通整条链路的入口，不如 Harness 那么强势

## README 里该怎么表达

在 README 或 LP 里，用下面这套说法会更自然。

> 如果你想扩展 workflow 的武器库，选 Superpowers。
> 如果你想强化“需求 → 设计 → 任务”这条纪律链路，选 cc-sdd。
> 如果你想把计划、实现、评审、验证变成一套不容易崩的标准流程，选 Claude Harness。

## 判定备注

- `计划不会随着对话消失，而是留在仓库里`
  - Harness: `Plans.md` / `/harness-plan`
  - Superpowers: brainstorming / writing-plans workflow
  - cc-sdd: requirements / design / tasks workflow
- `实现能在批准后沿同一条流程继续推进`
  - Harness: `/harness-work --parallel`、Breezing、worker/reviewer flows 本身就在标准流程里
  - Superpowers: parallel agent execution / subagent workflows 在公开导线里也很容易理解
  - cc-sdd: Claude agent variant 下能看到多个 subagent，但并不是所有用法都把它当作核心能力来突出
- `评审会进入“完成前”的标准流程`
  - Harness: `/harness-review` 与 `/harness-work all`
  - Superpowers: code review workflow is explicit
  - cc-sdd: 虽然明确提供了 validate 命令，但把代码评审作为独立流程强力突出这件事，相对弱一些
- `危险操作会被运行时 guard 拦住`
  - Harness: TypeScript guardrail engine + deny / warn rules
  - Superpowers: workflow discipline and hooks are visible, but compiled deny / warn runtime engine is not front-and-center
  - cc-sdd: 从公开 README 中不太容易确认有明确的运行时 safety engine
- `验证可以按同一套步骤重复执行`
  - Harness: validate scripts + consistency checks + evidence pack
  - Superpowers: 虽然有 verify-oriented workflows，但 artifact pack 并不是强主张
  - cc-sdd: 有 dry-run / validate-gap / validate-design
- `批准后可以一口气跑到最后`
  - Harness: `/harness-work all`
  - Superpowers: 有 auto-triggered workflow，但并没有把同意义的 published single command 放在前台
  - cc-sdd: 有 spec-based command set，但不会把“approval 之后一键收束 full loop”的单一导线放在前台

## 注意点

- stars 每天都会变，所以这张表本质上是 **带日期的快照**
- 这个比较强调的不是“市场人气”，而是“用户可见的 harness 功能差异”
- 也有一些维度是 `Superpowers > Claude Harness`，尤其在 ecosystem / adoption / workflow story 上
- 也有一些维度是 `cc-sdd > Claude Harness`，特别是需求驱动纪律的清晰度
- 如果要写进 README，比起直接下胜负结论，更自然的写法是 **说明它适合重视什么的人**

## Evidence Used

### Local evidence

- [README.md](../README.md)
- [docs/claims-audit.md](claims-audit.md)
- [docs/distribution-scope.md](distribution-scope.md)
- [docs/evidence/work-all.md](evidence/work-all.md)

### Public GitHub sources

- [obra/superpowers](https://github.com/obra/superpowers)
- [gotalab/cc-sdd](https://github.com/gotalab/cc-sdd)
- [Chachamaru127/claude-code-harness](https://github.com/Chachamaru127/claude-code-harness)
