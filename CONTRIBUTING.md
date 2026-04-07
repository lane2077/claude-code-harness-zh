# 参与贡献 claude-code-harness

感谢你愿意参与 **claude-code-harness** 的改进！本文档提供贡献指南。

## 如何参与贡献

### 提交 Issue

1. 先在 [GitHub Issues](https://github.com/Chachamaru127/claude-code-harness/issues) 中确认问题是否已存在
2. 如果不存在，请新建 issue，并至少写明：
   - 清晰的问题标题
   - 复现步骤
   - 预期行为与实际行为
   - Claude Code 版本与操作系统

### 提交改动

1. Fork 本仓库
2. 创建功能分支：`git checkout -b feature/your-feature-name`
3. 完成你的修改
4. 在本地测试改动
5. 使用清晰的提交信息提交：`git commit -m "feat: add new feature"`
6. 推送到你的 fork：`git push origin feature/your-feature-name`
7. 打开 Pull Request

### Commit Message 格式

我们遵循 [Conventional Commits](https://www.conventionalcommits.org/)：

- `feat:` - 新功能
- `fix:` - 缺陷修复
- `docs:` - 文档变更
- `refactor:` - 代码重构
- `test:` - 新增或更新测试
- `chore:` - 维护类任务

### 代码风格

- 使用清晰、可读的命名
- 复杂逻辑加上适度注释
- 让 commands / agents / skills 尽量保持单一职责

## 插件结构

```
claude-code-harness/
├── .claude-plugin/
│   ├── plugin.json      # Plugin manifest
│   └── marketplace.json # Marketplace config
├── skills/              # Skills (primary - v2.17.0+)
├── agents/              # Subagents
├── hooks/               # Lifecycle hooks
├── templates/           # Template files
├── README.md
├── LICENSE
└── CONTRIBUTING.md
```

> **说明**：从 v2.17.0 开始，commands 已迁移到 skills。新增功能建议优先走 skills 方案。

### 新增 Skill（推荐）

1. 新建 `skills/your-skill/SKILL.md`，并写入 YAML frontmatter：
   ```yaml
   ---
   name: your-skill
   description: "Description with trigger phrases. Use when... Do NOT load for..."
   allowed-tools: ["Read", "Write", "Edit", "Bash"]
   ---
   ```
2. 如有需要，把支持文件放到 `skills/your-skill/references/`
3. 在 README.md 中补充这个新 skill

### 新增 Agent

1. 新建 `agents/your-agent.md`
2. 用 YAML frontmatter 定义该 agent
3. （推荐）同步更新 README.md

> 说明：`agents/` 会被 Claude Code 自动发现，通常不需要手动把它们写进 `plugin.json`。

## 版本管理

版本定义在两个必须保持同步的地方：
- `VERSION` - 真正的源头
- `.claude-plugin/plugin.json` - 插件系统会读取这里

普通 feature / docs PR 应保持这两个文件不变，并把用户可见变化记录到 `CHANGELOG.md` 的 `[Unreleased]` 区块。
只有在你明确要切 release 时，才进行 version bump。

### 版本脚本

```bash
# 检查版本是否同步
./scripts/sync-version.sh check

# 将 plugin.json 同步到 VERSION
./scripts/sync-version.sh sync

# 在 release 时做 patch bump（例如 2.0.0 → 2.0.1）
./scripts/sync-version.sh bump
```

### 仅在 release 时更新版本的策略

- 普通 PR：不要修改 `VERSION` 或 `.claude-plugin/plugin.json`；把说明写到 `[Unreleased]`
- Release 工作：执行 `./scripts/sync-version.sh bump`，新增带版本号的 `CHANGELOG.md` 条目，然后创建 tag / GitHub Release
- 仓库的 pre-commit hook 只会在你明确编辑 release metadata 时把 `plugin.json` 同步到 `VERSION`，不会自动做 patch bump

### 版本一致性检查

- **本地（推荐）**：提交前执行 `./scripts/sync-version.sh check`
- **CI（推荐）**：在 PR 上执行 `./tests/validate-plugin.sh` 和 `./scripts/ci/check-consistency.sh`

## CHANGELOG 书写规则（必需）

**遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/) 格式**

每个版本条目可使用以下章节：

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- 新功能

### Changed
- 对现有功能的变更

### Deprecated
- 即将移除的功能

### Removed
- 已删除的功能

### Fixed
- Bug 修复

### Security
- 与安全漏洞相关的修复

#### Before/After（仅在较大改动时）

| Before | After |
|--------|-------|
| 变更前状态 | 变更后状态 |
```

**各章节的使用时机**：

| 章节 | 何时使用 |
|------------|----------|
| Added | 新增全新的能力时 |
| Changed | 调整现有功能行为或体验时 |
| Deprecated | 提前告知将来会移除的功能时 |
| Removed | 删除功能或命令时 |
| Fixed | 修复缺陷或故障时 |
| Security | 做了安全相关修复时 |

**Before/After 表格**：只在体验变化较大（例如命令废弃 / 合并、工作流变化、破坏性变更）时才加入。轻微修正可省略。

**版本对比链接**：在 CHANGELOG.md 末尾追加形如 `[X.Y.Z]: https://github.com/.../compare/vPREV...vX.Y.Z` 的链接

---

## 测试

提交前请先完成：

1. 校验插件结构和一致性：

   ```bash
   ./tests/validate-plugin.sh
   ./scripts/ci/check-consistency.sh
   ```

2. （推荐）启用 pre-commit hooks（可同步 release metadata，但不会自动 bump 版本）：

   ```bash
   ./scripts/install-git-hooks.sh
   ```

   **Windows 用户**：Git hooks 依赖 [Git for Windows](https://gitforwindows.org/)，其中已包含 Git Bash。无论你使用 PowerShell、CMD 还是其他 shell，hooks 都会通过 Git Bash 自动运行。

3. 在单独项目里通过 `--plugin-dir` 做本地测试：

   ```bash
   cd /path/to/your-project
   claude --plugin-dir /path/to/claude-code-harness
   ```

4. 确认命令行为正常（`/help`），并且核心循环可用：

   - `/harness-init`
   - `/plan-with-agent`
   - `/work`
   - `/harness-review`

## 有问题？

- 有疑问可以直接提 issue
- 也可以先查看现有文档

感谢你的贡献！
