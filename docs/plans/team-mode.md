# Team Mode and Issue Bridge

`Plans.md` 继续保持为正本，GitHub Issue 联动只在 opt-in 的 team mode 中启用。

## 使用边界

- solo 开发时不要使用 issue bridge
- team mode 下创建 1 个 tracking issue，并在其下为每个 task 生成 sub-issue payload（dry-run）
- issue bridge 不会反向更新 Plans.md
- 默认只执行 dry-run，不直接改写 GitHub

## 转换规则

`scripts/plans-issue-bridge.sh` 会把 Plans.md 中的每个 task 展开成下面两类内容。

- tracking issue
  - 用于汇总的父 issue
  - 在 body 中列出所有 phase 和 task
- sub-issue
  - 每个 task 对应一个独立 payload
  - 在 body 中保留 `task id`、`DoD`、`Depends`、`Status`

## 执行示例

```bash
scripts/plans-issue-bridge.sh --team-mode --plans Plans.md
```

指定 `--format markdown` 后，会切换为更适合人工阅读的 dry-run 输出。

## 这样做的价值

- 可以继续把 Plans.md 当成唯一正本
- 只在团队协作时引入 issue 视图，不污染个人工作流
- solo 开发不会被额外流程拖慢
