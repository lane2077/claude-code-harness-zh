---
name: session-state
description: "根据 `SESSION_ORCHESTRATION.md` 管理会话状态迁移，控制 `/work` 阶段边界的状态更新、出错时的 escalated 迁移，以及恢复会话时回到 initialized 状态。仅供内部工作流使用。不要用于：用户会话管理、登录状态或应用状态处理。"
description-en: "Manages session state transitions per SESSION_ORCHESTRATION.md. Controls state updates at /work phase boundaries, escalated transitions on error, and initialized restoration on session resume. Internal workflow use only. Do NOT load for: user session management, login state, app state handling."
description-zh: "根据 `SESSION_ORCHESTRATION.md` 管理会话状态迁移，控制 `/work` 阶段边界的状态更新、出错时的 escalated 迁移，以及恢复会话时回到 initialized 状态。仅供内部工作流使用。不要用于：用户会话管理、登录状态或应用状态处理。"
description-ja: "根据 `SESSION_ORCHESTRATION.md` 管理会话状态迁移，控制 `/work` 阶段边界的状态更新、出错时的 escalated 迁移，以及恢复会话时回到 initialized 状态。仅供内部工作流使用。不要用于：用户会话管理、登录状态或应用状态处理。"
allowed-tools: ["Read", "Bash"]
user-invocable: false
---

# Session State Skill

这是一个管理会话状态迁移的内部技能。
它会按照 `docs/SESSION_ORCHESTRATION.md` 中定义的状态机来校验并执行迁移。

## 功能详情

| 功能 | 详情 |
|------|------|
| **状态迁移** | See [references/state-transition.md](${CLAUDE_SKILL_DIR}/references/state-transition.md) |

## 使用时机

- 在 `/work` 阶段边界更新状态
- 出错时迁移到 `escalated`
- 会话结束时迁移到 `stopped`
- 会话恢复时回到 `initialized`

## 注意事项

- 这个技能仅供内部使用
- 不预期由用户直接调用
- 状态迁移规则定义在 `docs/SESSION_ORCHESTRATION.md`
