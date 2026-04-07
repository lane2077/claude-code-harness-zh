# create 子命令 —— 计划创建流程

通过访谈收集想法与需求，并生成可执行的 Plans.md。

## Step 0: 确认对话上下文

如果能从上一段对话中提取需求，就先确认：

> 请选择计划创建方式：
> 1. 基于上一段对话 —— 以刚才的 brainstorm 内容为基础创建计划
> 2. 从零开始 —— 重新访谈收集需求

若选择“基于上一段对话”：提取需求、想法和已做出的决策，并向用户确认。
确认后直接跳到 Step 3（技术调研）。

## Step 1: 询问要做什么

如果用户还没有明确说明，就主动问：

> 你想做什么？
>
> 例：预约管理系统 / 博客网站 / 任务管理应用 / API 服务器
>
> 只是粗略想法也没问题！

## Step 2: 提高需求清晰度（最多 3 个问题）

> 再多告诉我一点：
>
> 1. 谁会使用它？（只自己用？团队用？还是面向公开用户？）
> 2. 有没有想参考的服务或产品？
> 3. 想做到什么范围？（MVP？还是完整功能？）

## Step 3: 技术调研（WebSearch）

这一步不需要再问用户，由 Claude Code 自行调研并提出建议。

```
WebSearch:
- "{{项目类型}} tech stack 2025"
- "{{类似服务}} architecture"
```

## Step 4: 提取功能列表

从需求中抽取出具体的功能列表。

例：以预约管理系统为例
- 用户注册 / 登录
- 展示预约日历
- 创建 / 编辑 / 取消预约
- 管理员仪表盘
- 邮件通知
- 支付功能

## Step 4.5: 生成 optional brief

只在需要时附加 brief。brief 不替代 Plans.md，而是用来简短固定实现前提的补充资料。

- 含 UI 的任务使用 `design brief`
- 含 API 的任务使用 `contract brief`
- UI 与 API 混合时，把 brief 拆开写

### design brief

面向 UI 任务的 brief 至少应包含：

- 想达成什么目标
- 谁来使用
- 关键界面状态
- 视觉与交互限制
- 完成条件

### contract brief

面向 API 任务的 brief 至少应包含：

- 接收什么 / 返回什么
- 输入校验条件
- 失败时行为
- 外部依赖
- 完成条件

## Step 5: 生成优先级矩阵（双轴评估）

将每个功能按 **Impact（影响度）× Risk（风险 / 不确定性）** 两个维度进行评估：

- **Impact**：用户价值 × 目标用户规模（高 / 低）
- **Risk**：技术未知度 × 外部依赖（高 / 低）

| Impact＼Risk | 低风险 | 高风险 |
|-------------|---------|---------|
| **高 Impact** | ★ **Required** —— 最高优先级（确定会带来价值） | ▲ **Required + [needs-spike]** —— 需要尽早验证 |
| **低 Impact** | ○ **Recommended** —— 视剩余能力决定 | ✕ **Optional** —— 可以暂缓或缩小范围 |

### `[needs-spike]` 标记

对于高 Impact × 高 Risk 的任务，会自动附加 `[needs-spike]` 标记。
一旦带有 `[needs-spike]`，系统就会自动先生成一个 **spike（技术验证）任务**：

```markdown
| N.X-spike | [spike] 对 {{任务名}} 做技术验证 | 产出验证结果报告 | - | cc:TODO |
| N.X       | {{任务名}} [needs-spike] | {{DoD}} | N.X-spike | cc:TODO |
```

spike 任务的完成条件是留下验证结果报告（可行 / 不可行 / 需要改设计）。

## Step 5.5: 判断是否跳过 TDD（默认启用）

TDD 默认开启。只有符合以下任一条件的任务，才会打上 `[skip:tdd]` 并跳过：

| 跳过条件 | 理由 |
|-------------|------|
| 仅文档 / 注释修改 | 不影响可执行代码 |
| 仅配置文件修改（JSON、YAML、.env） | 没有可测试逻辑 |
| 只有 1 行以下的简单修正（如 typo） | 测试成本高于收益 |
| 仅样式 / 格式变化 | 不影响行为 |
| 仅更新依赖 | 不改实现逻辑 |
| README / CHANGELOG 更新 | 纯文档改动 |
| 重构（行为不变） | 已有测试已覆盖 |

不符合以上条件的任务都自动适用 TDD（推荐先写测试）。

## Step 5.7: Plans.md v3 格式规范

Plans.md v3 包含以下格式扩展：

### Phase 头部的 Purpose 行（可选）

每个 Phase 的头部都可以增加一行 Purpose（目的）。没有输入时则省略：

```markdown
### Phase N.X: [阶段名] [Px]

Purpose: [用 1 行写清这个阶段要解决的问题]
```

- **默认**: 不额外追问输入（为空时直接省略）
- **填写效果**: 会在 breezing Phase 0 的范围确认中显示
- **生成规则**: 只有用户明确说明该阶段目的时才自动填写

### Artifact 记法（Status 列）

任务完成时，在 Status 中附加 commit hash：

```markdown
| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 1.1  | ... | ... | - | cc:完了 [a1b2c3d] |
| 1.2  | ... | ... | 1.1 | cc:TODO |
```

- **格式**: `cc:完了 [7位hash]`
- **附加时机**: `harness-work` Solo Step 7 自动写入
- **向后兼容**: 无 hash 的 `cc:完了` 仍然有效

### 受影响文件列表

与 v3 格式相关的文件：

| 文件 | 影响 |
|---------|------|
| `skills/harness-plan/references/create.md` | 在 Step 6 模板里增加 Purpose 行 |
| `skills/harness-plan/references/sync.md` | 在差异检测中识别 `cc:完了 [hash]` 格式 |
| `skills/harness-work/SKILL.md` | 在 Solo Step 7 写入 hash，失败时重新补票 |
| `skills/harness-sync/SKILL.md` | 用 `--snapshot` 保存快照 |
| `skills/breezing/SKILL.md` | 在 Progress Feed 中显示进度 |

## Step 6: Plans.md 生成

自动生成质量标记、DoD 和 Depends，并据此生成 Plans.md。

### 质量标记附加逻辑
```
分析任务内容
    ↓
├── "auth" "login" "API" → [feature:security]
├── "component" "UI" "screen" → [feature:a11y]
├── "fix" "bug" → [bugfix:reproduce-first]
├── "docs" "comment" "README" "CHANGELOG" → [skip:tdd]
├── "config" "json" "yaml" "env" → [skip:tdd]
├── "style" "format" "lint" → [skip:tdd]
├── "refactor"（不改行为） → [skip:tdd]
├── "payment" "billing" → [feature:security]
└── 其他 → 不加标记（默认启用 TDD）
```

### DoD 自动推断逻辑

根据任务“内容”里的关键词推断 DoD，并自动填入：

| 任务内容关键词 | DoD 推断 |
|---------------------|---------|
| "创建" "新增" "添加" | 文件存在且结构符合预期 |
| "测试" "test" | 测试通过（如 `npm test` / `pytest`） |
| "修复" "fix" "bug" | 问题不再复现 |
| "UI" "页面" "组件" | 完成显示确认（截图或浏览器） |
| "API" "端点" | 用 curl/httpie 验证响应 |
| "配置" "config" | 配置值已生效 |
| "文档" "docs" | 文件存在且没有断链 |
| "迁移" "DB" | 可以执行迁移 |
| "重构" | 现有测试全通过 + lint 错误为 0 |

推断结果只是默认值；如果用户给了明确验收条件，应优先采用用户输入。

### Depends 自动推断逻辑

按以下规则推断同一阶段内任务之间的依赖关系：

1. **DB / schema 类任务** → 往往被其他实现任务依赖（前置任务）
2. **UI 任务** → 依赖 API / 逻辑任务（后置任务）
3. **测试 / 验证任务** → 依赖实现任务（排在最后）
4. **配置 / 环境任务** → 往往被其他任务依赖（前置任务）
5. **没有明确依赖的任务** → 写成 `-`（可并行执行）

如果对依赖关系没有把握，就先写 `-`，再请用户确认。

**生成模板**:

```markdown
# [项目名] Plans.md

创建日期: YYYY-MM-DD

---

## Phase 1: [阶段名]

Purpose: [阶段目的（可省略）]

| Task | 内容 | DoD | Depends | Status |
|------|------|-----|---------|--------|
| 1.1  | [任务说明] [feature:security] | [可验证的完成条件] | - | cc:TODO |
| 1.2  | [任务说明] | [可验证的完成条件] | 1.1 | cc:TODO |
```

**Purpose 行**:
- 只有在用户明确说出阶段目的时才自动填写
- 没有输入时，连同 Purpose 行一起省略（不要保留空行）
- 必须控制在 1 行内（禁止多行）

**DoD（Definition of Done）写法**:
- 用一行写成可验证的条件（如“测试通过”“迁移可执行”“lint 错误为 0”）
- 禁止“差不多”“能跑就行”这类描述，必须能用 Yes/No 判断

**Depends 写法**:
- 无依赖: `-`
- 单一依赖: 任务编号（如 `1.1`）
- 多重依赖: 逗号分隔（如 `1.1, 1.2`）
- 阶段依赖: 阶段编号（如 `Phase 1`）

### Team mode output

只有当用户明确提到 team mode 时，才额外提示 issue bridge 的 dry-run。

- tracking issue 只保留 1 个
- 按 task 列出各自的 sub-issue payload
- Plans.md 继续作为正本维护
- 直接给出可运行的 `scripts/plans-issue-bridge.sh --team-mode` dry-run 提示

## Step 7: 下一步动作提示

> Plans.md 已完成！
>
> 下一步：
> - 用 `harness-work` 开始实现
> - 或者直接说“从 Phase 1 开始”
> - 追加功能时使用 `harness-plan add [功能名]`
> - 需要后移功能时使用 `harness-plan update [任务] blocked`

## CI 模式（--ci）

不做访谈，直接基于现有 Plans.md 做任务拆分。

1. 读取 Plans.md
2. 按优先级列出 `cc:TODO` 任务
3. 给可并行执行的任务加上 `[P]` 标记
4. 提出下一批执行任务
