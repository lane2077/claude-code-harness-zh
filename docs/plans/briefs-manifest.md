# Optional Briefs and Skill Manifest

`harness-plan create` 只在需要时附加 brief。brief 不会替代 Plans.md，而是用来简短固定实现前提的辅助资料。

## Design Brief

涉及 UI 的任务建议创建 `design brief`。

至少应包含：

- 想达成什么
- 谁来使用
- 关键界面状态
- 视觉或交互约束
- 完成条件

## Contract Brief

涉及 API 的任务建议创建 `contract brief`。

至少应包含：

- 接收什么 / 返回什么
- 输入校验条件
- 失败时的行为
- 外部依赖
- 完成条件

## Skill Manifest

`scripts/generate-skill-manifest.sh` 会把仓库里的 `SKILL.md` frontmatter 生成稳定的 JSON。

适用场景：

- 审计技能 surface
- 比较不同 mirror
- 作为自动生成文档的输入

输出中包含以下字段：

- `name`
- `description`
- `do_not_use_for`
- `allowed_tools`
- `argument_hint`
- `effort`
- `user_invocable`
- `surface`
- `related_surfaces`

`related_surfaces` 里还会包含 `skills-v3`、`skills`、`codex/.codex/skills`、`opencode/skills` 这类 mirror 信息。

## 执行示例

```bash
scripts/generate-skill-manifest.sh --output .claude/state/skill-manifest.json
```
