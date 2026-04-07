# 把 Claude Code 2.1.80-2.1.84 接进 Harness 之后，发生了什么

## X 文章标题候选

Claude Code 的更新，如何在 Harness 里被“放大”

## 导语

Claude Code 2.1.80〜2.1.84 这一轮，在 hooks、skill frontmatter、agent frontmatter、安全设置以及 rules 适用范围上都加入了重要更新。

Harness 这次做的，不只是简单列一句“已经支持这些新功能了”。我们做的是把 Claude Code 单体变强的部分接进真实开发流程，让它以更强、更稳定的方式发挥作用。

换句话说，就是把 Claude Code 原本“提升了 10 分”的地方，通过 Harness 放大到 15 分，甚至 20 分。

这篇文章会从非专业读者也能理解的角度，说明 Claude Code 新增了什么、Harness 是怎么接住它的，以及最终到底改善了什么。

## 1. 这次的主题不是“跟上”，而是“放大”

AI 开发工具的更新，很容易停留在“又多了几个功能”。

但真正重要的，往往不是新功能本身，而是：

- 它如何接进你每天的实现流程
- 它如何在团队协作里减少事故
- 它如何在不反复改 prompt 的情况下稳定发挥作用

这些对使用者来说更重要。

Harness 就是用来做这件事的那一层。它不是把 Claude Code 的新功能原样端上来，而是把它们接进计划、实现、评审、安全装置和规则运作里，直到它真正变成日常开发体验的一部分。

## 2. Claude Code 这一侧的更新，以及 Harness 是如何接住它们的

### 2-1. 把新的 hooks 变成开发过程中的“提醒装置”

先说 hooks。hooks 的本质，就是“某个事件一发生，就自动跑一段逻辑”。

在 Claude Code 2.1.83 和 2.1.84 里，新增了这些可感知事件：

- `TaskCreated`
- `CwdChanged`
- `FileChanged`

单看这点，似乎只是“事件种类变多了”。

但 Harness 在这上面接了新的 reactive hook。

- task 被创建时就记录下来
- `Plans.md` 一变，就提醒你在下一次实现前先重新读取
- 规则或设置一变，就提醒你“前提已经变了”
- 一旦切到别的 worktree 或工作目录，就提醒重新确认上下文

也就是说，它把“能够感知事件”这件事，变成了“更不容易漏掉前提变化”。

于是像下面这些偏差就会减少：

- 按旧计划继续实现
- 已经切到别的 worktree，却还按旧前提在做
- 根本没意识到规则已经更新，就继续往下跑

这些错位会少很多。

### 2-2. 把安全设置变成“自动对使用者生效”的东西

接下来是安全相关。

Claude Code 2.1.83 引入了几项特别有价值的设置。

- `sandbox.failIfUnavailable`
- `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1`

简单来说，它们意味着：

- 如果 sandbox 不可用，就不要继续在不安全状态下运行
- 尽量不要把认证信息传给后台运行的 Bash、hook 或联动进程

大致就是这个意思。

Harness 没有停在“可以配置”这一步，而是直接把它纳入插件默认值，并同步到分发缓存，让它在安装后的真实运行环境里也确实生效。

这个差别其实很大。

如果某个新能力只是“存在”，那它往往只有在用户主动配置后才会发挥作用。但一旦接进 Harness，就能减少“自己都不知道自己把安全设置忘了开”的情况。

### 2-3. 让重任务从一开始就更容易进入深思考状态

Claude Code 2.1.80 允许在 skill frontmatter 中声明 `effort`。

frontmatter 就是 Markdown 文件开头那段配置区域，而 `effort` 表示“默认要思考多深”。

Harness 把它配置到了主要技能上。

- `harness-work`: 较高
- `harness-review`: 较高
- `harness-release`: 较高
- `harness-plan`: 中等
- `harness-sync`: 中等
- `harness-setup`: 中等

它最好的地方在于，你不需要每次都重新提醒“这次请思考得更深一点”，系统会按任务性质自动提高起步时的思考密度。

尤其是在评审和发布这种漏看成本很高的场景里，效果会更明显。

### 2-4. 让子 agent 的起步更稳定

Claude Code 2.1.83 允许 agent 持有 `initialPrompt`。

这意味着在子 agent 刚启动的那一刻，就能先告诉它“该优先思考什么”。

在 Harness 里，我们把这套机制用在了：

- Worker
- Reviewer
- Scaffolder

这些角色身上。

例如：

- Worker 会先整理 task、DoD、目标文件和验证策略
- Reviewer 会先确认 verdict 标准，不把 minor 和 major 混在一起
- Scaffolder 会先整理现有结构和这次 setup 的目标

大致就是这种形式。

这样就能减少子 agent 一启动就跑偏的风险。

### 2-5. 把 rules 的适用范围改成更不容易写坏的形式

Claude Code 2.1.84 允许在 rules 和 skills 的 `paths:` 中使用 YAML 数组。

过去，多个匹配目标经常被塞进一行字符串里，因此会有：

- 难读
- 难加
- 很容易因为逗号或空格而写坏

这样的弱点。

Harness 则同步更新了 template 与 `localize-rules.sh`，把 `paths:` 迁移到了 YAML 数组格式。

看起来不算很炫，但这个改动会带来：

- 适用范围更清楚
- 后续追加规则更方便
- 自动生成时更不容易出事故

这些实打实的好处。

## 3. 结果上，到底改善了什么

如果用更面向非技术读者的方式概括，这次更新真正改善的是下面 5 件事：

- 前提变化时更容易察觉
- 安全功能不只是“能设置”，而是更容易在真实运行中生效
- 重任务从一开始就更容易进入深思考
- 子 agent 更不容易偏离自身职责
- 规则运作更易读，也更不容易写坏

这些都不是那种很炫的视觉变化，但在日常使用里会慢慢拉开差距。

所以，与其说“Claude Code 多了新功能”，更贴切的说法是：Harness 把这些改进变成了真正的开发强度。

## 4. 这次刻意没有一起扩展的部分

这次我们并没有把所有能力都一视同仁地接进来。

原因很简单：即便 Claude Code 本体已经变好了，也不是每一项在经过 Harness 之后都会继续放大出同等的价值。

这次优先处理的特别是：

- reactive hooks
- 安全设置
- skill / agent 的起步质量
- rules 的可维护性

也就是那些直接命中 Harness 优势领域的点。

## 总结

Claude Code 2.1.80〜2.1.84 这一轮更新，本身已经很有价值。

但其中有一部分，在接入 Harness 之后，可以进一步转化成“真正作用于开发流程”的价值。

这次更新，瞄准的正是这一层。

我们并不是把 Claude Code 变好的部分原样照单全收，而是把它接到实现、评审、安全、运维这些层面，让它在真实工作中变得更强。  
这就是这次 Harness 侧更新的本质。

## 文章封面图提示词

高分辨率科技风信息图，白底。中央大标题为 “Harness Amplifies Claude Code Updates”。左侧写 “Claude Code 2.1.80-2.1.84”，右侧写 “Harness”。从中间向右延伸 5 根强箭头。5 张卡片分别写着 “Reactive Hooks”“Safer Sandbox”“Skill Effort”“Agent Initial Prompt”“YAML Paths”。整体风格干净、未来感强、像 SaaS 产品发布视觉。配色以白、深蓝、青绿色为主，少量橙色点缀。文字清晰、信息结构明确，适合作为 X 文章封面，缩略图下也要清晰。1:1 比例，留白充足、噪音少、图标克制，不过度夸张。

## 封面图内文字建议

Claude Code Updates  
Amplified by Harness

- Reactive Hooks
- Safer Sandbox
- Better Agent Starts
- Deeper Skill Execution
- More Reliable Rules

## alt 文本

一张展示“Claude Code 的更新如何被 Harness 放大”的信息图，内容整理为 Reactive Hooks、Safer Sandbox、Skill Effort、Agent Initial Prompt、YAML Paths 五项。

## 用于分享文章的短公告文案

我们已经把 Claude Code 2.1.80〜2.1.84 接进 Harness。  
这次的主题不是“跟上”，而是“放大”。

新的 hooks、安全设置、skill / agent 的起步质量，以及 rules 的适用范围，都被接成了真正作用于日常运行的形态。  
我把它整理成了一篇文章。
