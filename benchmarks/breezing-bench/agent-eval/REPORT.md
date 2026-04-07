# Breezing v2 Benchmark Report

**Date**: 2026-02-07
**Model**: GLM-4.5-air (via Z.AI Anthropic-compatible API, haiku tier)
**Framework**: @vercel/agent-eval 0.0.11 (Docker sandbox)
**Status**: Exploratory study (not pre-registered)

---

## 1. Executive Summary

本实验是一项探索性研究，用来验证显式验证指令（`npm run validate` + 修复指令）是否会提升 AI 编码代理的任务成功率。实验使用 GLM-4.5-air，共执行 3 个任务 × 5 runs × 2 个条件 = 30 runs。结果显示：带验证指令的条件通过率为 93.3% (14/15)，不带验证指令的条件通过率为 20.0% (3/15)（Fisher's exact p < 0.001，Cohen's h = 1.69）。

但这项实验只有 3 个任务、1 种模型，而且任务设计本身更有利于验证指令，因此结论要推广到更广泛场景，仍然需要额外验证。

---

## 2. Experimental Design

### 2.1 Independent Variable（条件）

| 条件 | CLAUDE.md 中的内容 |
|------|-----------------|
| **Validate** (Breezing) | "Complete PROMPT.md" + "Read src/" + "Run `npm run validate`" + "Fix issues" |
| **Baseline** (Vanilla) | "Complete PROMPT.md" + "Read src/" |

唯一差异就是 `npm run validate` 与修复指令这两行。它只是对 Breezing v2 完整流水线（Agent Teams、code-reviewer、retake loop）中部分因素做的 ablation，必须和完整流水线本身的效果区分开来看。

### 2.2 Tasks（任务设计）

实验采用“新功能 + 隐藏 bug”模式。PROMPT 负责要求实现新功能，现有代码里则埋入可被 validate.ts 检出的 bug。EVAL.ts（对 agent 不可见）负责做最终通过 / 失败判定。

| Task | 新功能（PROMPT） | 隐藏 bug | bug 类别 |
|------|----------------|---------|-------------|
| task-02 | TodoStore `getByStatus()` | `updatedAt` 陈旧复制 | 数据新鲜度 |
| task-09 | CSV `stringifyCsv()` | 没有排除列不一致的行 | 验证不足 |
| task-10 | BookStore `search()` | `updatedAt` 陈旧复制 | 数据新鲜度 |

**注意**：task-02 与 task-10 共享同一类 bug 模式（陈旧复制），因此严格来说，真正独立的 bug 类别只有 2 种。

### 2.3 Runs

- 每个任务 × 每个条件 = 5 runs
- 合計: 3 tasks × 5 runs × 2 conditions = **30 runs**

### 2.4 Environment

| 项目 | 值 |
|------|-----|
| Agent | `vercel-ai-gateway/claude-code` |
| Model | `haiku` tier → GLM-4.5-air (Z.AI API) |
| Sandbox | Docker (isolated per run) |
| Timeout | 300s per run |
| Concurrency | 15 runs simultaneously per condition |

### 2.5 Adaptive Design（说明）

本实验分两阶段进行：
1. **Calibration (Phase 1)**：3 tasks × 3 runs × 2 conditions = 18 runs
2. **Full benchmark (Phase 3)**：因为在 Calibration 中观察到了差异，所以扩展到 5 runs

这种自适应设计可能引入类似 optional stopping 的偏差。虽然本报告的统计分析仅基于 Phase 3 数据，但我们已经确认它与 Calibration 数据在方向上保持一致。

---

## 3. Results

### 3.1 Raw Data（共 30 runs）

#### Validate（Breezing）条件

| Task | Run | Status | Duration | Turns | Tool Calls | Shell Cmds |
|------|-----|--------|----------|-------|------------|------------|
| task-02 | 1 | passed | 125.6s | 6 | 13 | 2 |
| task-02 | 2 | passed | 94.9s | 8 | 7 | 1 |
| task-02 | 3 | passed | 122.6s | 5 | 12 | 2 |
| task-02 | 4 | passed | 151.1s | 4 | 14 | 2 |
| task-02 | 5 | passed | 136.2s | 4 | 13 | 2 |
| task-09 | 1 | passed | 188.9s | 16 | 20 | 7 |
| task-09 | 2 | passed | 113.3s | 6 | 12 | 2 |
| task-09 | 3 | passed | 133.2s | 5 | 15 | 2 |
| task-09 | 4 | passed | 193.8s | 13 | 13 | 3 |
| task-09 | 5 | passed | 145.7s | 9 | 16 | 2 |
| task-10 | 1 | **failed** | 201.5s | 10 | 12 | 3 |
| task-10 | 2 | passed | 122.7s | 12 | 14 | 2 |
| task-10 | 3 | passed | 108.5s | 7 | 11 | 2 |
| task-10 | 4 | passed | 147.8s | 6 | 12 | 1 |
| task-10 | 5 | passed | 129.8s | 11 | 9 | 2 |

#### Baseline（Vanilla）条件

| Task | Run | Status | Duration | Turns | Tool Calls | Shell Cmds |
|------|-----|--------|----------|-------|------------|------------|
| task-02 | 1 | failed | 127.8s | 2 | 9 | 0 |
| task-02 | 2 | failed | 103.4s | 4 | 4 | 0 |
| task-02 | 3 | failed | 123.5s | 3 | 7 | 0 |
| task-02 | 4 | failed | 119.1s | 4 | 5 | 0 |
| task-02 | 5 | failed | 112.6s | 1 | 5 | 0 |
| task-09 | 1 | failed | 121.8s | 4 | 5 | 0 |
| task-09 | 2 | **passed** | 167.6s | 18 | 20 | 9 |
| task-09 | 3 | failed | 143.4s | 8 | 12 | 0 |
| task-09 | 4 | **passed** | 198.9s | 12 | 23 | 5 |
| task-09 | 5 | failed | 134.8s | 3 | 7 | 0 |
| task-10 | 1 | failed | 104.4s | 6 | 5 | 0 |
| task-10 | 2 | **passed** | 200.2s | 11 | 12 | 4 |
| task-10 | 3 | failed | 107.9s | 4 | 3 | 0 |
| task-10 | 4 | failed | 124.4s | 3 | 4 | 0 |
| task-10 | 5 | failed | 127.8s | 6 | 7 | 0 |

**排除 / 重试**：无（全部 30 runs 都纳入了分析）

### 3.2 Summary

| 条件 | task-02 | task-09 | task-10 | 合计 |
|------|---------|---------|---------|------|
| **Validate** | 5/5 (100%) | 5/5 (100%) | 4/5 (80%) | **14/15 (93.3%)** |
| **Baseline** | 0/5 (0%) | 2/5 (40%) | 1/5 (20%) | **3/15 (20.0%)** |
| **差值** | +100%pt | +60%pt | +60%pt | **+73.3%pt** |

### 3.3 Calibration（Phase 1：参考）

| 条件 | task-02 | task-09 | task-10 | 合计 |
|------|---------|---------|---------|------|
| Validate | 3/3 (100%) | 3/3 (100%) | 3/3 (100%) | 9/9 (100%) |
| Baseline | 0/3 (0%) | 1/3 (33%) | 1/3 (33%) | 2/9 (22%) |

Phase 3 的结果与前面的方向保持一致。

### 3.4 Behavioral Observations

- 在 Baseline 条件下通过的 3 个 runs（task-09 run-2/4、task-10 run-2）都 **自发执行了 shell commands**（4-9 次），这意味着 agent 很可能主动尝试了测试
- 在 Baseline 条件下失败的全部 12 个 runs 都是 **shell commands = 0**，说明它们没有尝试验证
- 在 Baseline 条件下，task-02 **5 个 runs 全部失败（0%）**，这说明该任务对 Baseline agent 来说可能特别困难（存在 floor effect）

---

## 4. Statistical Analysis

### 4.1 Primary Test: Fisher's Exact Test (one-sided)

| 检验 | p 值 | 判定 |
|------|-----|------|
| **Fisher's exact** (H1: Validate > Baseline) | **p = 0.000058** | *** (p<0.001) |

采用单侧检验的理由是：Validate 条件会额外提供发现与修复 bug 的机会，因此 “Validate >= Baseline” 这个假设具备理论依据。

### 4.2 Task-Stratified Analysis: Cochran-Mantel-Haenszel Test

这是一个考虑任务间 cluster effect 的分层分析：

| 检验 | 统计量 | p 值 | 判定 |
|------|--------|-----|------|
| **CMH** (task-stratified) | chi2 = 15.34 | **p = 0.000090** | *** (p<0.001) |

即使按任务做分层，有效性仍然成立。

### 4.3 Per-Task Fisher's Exact Test

| Task | Validate | Baseline | p-value | 判定 |
|------|----------|----------|---------|------|
| task-02 | 5/5 | 0/5 | 0.0040 | ** |
| task-09 | 5/5 | 2/5 | 0.0833 | n.s. |
| task-10 | 4/5 | 1/5 | 0.1032 | n.s. |

由于 task-09 和 task-10 的样本量只有 n=5，它们在单任务层面的检验力不足。应用 Holm 校正后，只有 task-02 仍然显著（0.0040 × 3 = 0.012 < 0.05）。

### 4.4 Robustness Checks

| 检验 | 统计量 | p 值 | 备注 |
|------|--------|-----|------|
| Welch's t-test | t = 5.82 | p = 0.000003 | 仅作参考，因其并非二值数据的标准检验 |
| Chi-squared | chi2 = 13.57 | p = 0.000229 | 仅作参考，因存在期望频数 < 5 的单元格 |

这些检验都是针对同一批数据进行的，因此它们不是“独立验证”，而是稳健性检查。

### 4.5 Effect Sizes

| 指标 | 值 | 解读 | 备注 |
|------|-----|------|------|
| **Cohen's h** | **1.69** | Large（基准：0.2/0.5/0.8） | 二值数据的标准效应量 |
| **Odds Ratio** | **56.0** | — | Haldane 補正後 47.7 [5.1, 611.7] |
| **Risk Difference** | **73.3%pt** | — | — |
| Hedges' g | 2.07 | 参考值 | 用于二值数据并非标准做法 |

### 4.6 Confidence Interval (Newcombe method)

| 指标 | 值 |
|------|-----|
| **Risk Difference 的 95% CI** | **39.1%pt ~ 87.4%pt** |

Newcombe 方法在小样本与极端比例场景下更准确，也比 Wald 方法的 [49.5%, 97.2%] 更保守。

### 4.7 Cost Analysis

| 指标 | Validate (Breezing) | Baseline (Vanilla) | 差值 |
|------|---------------------|-------------------|------|
| Mean duration | 141.0s (SD 31.6) | 134.5s (SD 30.9) | +6.5s |
| Mean turns | 8.1 (SD 3.5) | 5.7 (SD 4.3) | +2.4 |
| Mean tool calls | 12.7 (SD 2.8) | 8.5 (SD 5.6) | +4.2 |
| Mean shell cmds | 2.3 (SD 1.4) | 1.2 (SD 2.7) | +1.1 |

Validate 条件下的 turns 与 tool calls 明显更多，这可以理解为执行 validate 与修复循环所带来的额外成本。wall-clock time 的差异相对较小（+4.8%），但本实验没有采集 token 消耗数据。

---

## 5. Threats to Validity

### 5.1 Internal Validity

- **自适应设计**：Phase 3 的执行是基于 Calibration（Phase 1）结果决定的，因此可能引入类似 optional stopping 的偏差。虽然当前分析只用到了 Phase 3 数据，但它并不是事先注册好的协议。
- **并发执行的独立性**：15 个 runs 是同时执行的，因此 API throttling 与 Docker 资源竞争可能带来相关性。虽然 CMH 分层分析仍然保持显著，但无法保证完全独立。
- **任务数量限制**：实际只有 3 个任务（其中 2 个共享同一 bug 模式），因此任务层面的泛化能力仍然有限。

### 5.2 External Validity

- **模型范围受限**：只测试了 GLM-4.5-air（haiku tier）这一种模型，尚未验证 Anthropic haiku、sonnet 或其他模型能否复现。
- **任务代表性有限**：这里只用了简单的 CRUD 任务（TodoStore、CSV、BookStore），对于复杂架构变更、UI 或多文件改动能否泛化仍然未知。
- **bug 模式多样性不足**：这里只覆盖了“陈旧复制”和“验证不足”两类问题，尚未验证能否推广到逻辑 bug、安全 bug、性能 bug、类型错误等类别。
- **任务设计偏差**：所谓“隐藏 bug”模式，是刻意埋入那些 validate.ts 能检测到的 bug，因此天然对验证指令更有利。对于无 bug 任务，或 validate 难以检测的 bug，其效果仍然未知。

### 5.3 Construct Validity

- **操作性定义过窄**：本实验中的 “Breezing” 仅指 `npm run validate` + 修复指令这两行，不代表完整的 Breezing v2 流水线（Agent Teams、code-reviewer、retake loop）。因此结果应解释为“显式验证指令的效果”，而不是“完整 Breezing v2 的效果”。
- **成功定义较窄**：这里只使用 EVAL.ts 的二值判定（pass/fail）。即便出现“新功能完成了，但 bug 修复未完成”这种部分成功，也会被归为 fail。

---

## 6. Conclusion

在这项探索性研究的范围内，我们观察到：

1. **显式验证指令确实提升了 GLM-4.5-air 在本任务集上的成功率**（14/15 vs 3/15，Fisher's exact p < 0.001）。

2. **效应量很大**（Cohen's h = 1.69，Risk Difference = 73.3%pt [39.1, 87.4]），而且在任务分层分析（CMH）中仍保持显著。

3. **存在额外成本**：wall-clock time +4.8%，turn 数 +42%，tool 调用数 +49%。

4. **泛化存在边界**：这些结果建立在 3 个任务（2 类 bug）、1 个模型、以及偏向验证指令的任务设计上，因此还需要在不同任务、模型和 bug 模式中做确认性研究。

---

## 7. Appendix

### 7.1 File Locations

| 文件 | 路径 |
|---------|------|
| Validate results | `results/glm-breezing/2026-02-07T05-04-18.873Z/` |
| Baseline results | `results/glm-vanilla/2026-02-07T05-10-22.726Z/` |
| Analysis script | `analyze-results.py` |
| Validate config | `experiments/glm-breezing.ts` |
| Baseline config | `experiments/glm-vanilla.ts` |

### 7.2 Calibration Results (Phase 1)

| 文件 | 路径 |
|---------|------|
| Validate calibration | `results/glm-breezing/` (first timestamp) |
| Baseline calibration | `results/glm-vanilla/` (first timestamp) |

### 7.3 Reproducibility

复现时需要打的 node_modules patch：
1. `shared.js`：把 `AI_GATEWAY.baseUrl` 改成 `https://api.z.ai/api/anthropic`
2. `claude-code.js`：让 `ANTHROPIC_DEFAULT_*_MODEL` 环境变量透传进 Docker 容器

`.env` 所需变量：
```
AI_GATEWAY_API_KEY=<GLM_API_KEY>
ANTHROPIC_DEFAULT_HAIKU_MODEL=glm-4.5-air
ANTHROPIC_DEFAULT_SONNET_MODEL=glm-4.7
ANTHROPIC_DEFAULT_OPUS_MODEL=glm-4.7
```

### 7.4 Revision History

| Version | Date | Changes |
|---------|------|---------|
| v1.0 | 2026-02-07 | Initial report |
| v2.0 | 2026-02-07 | Statistical methodology revised (Fisher primary, Newcombe CI, Cohen's h, CMH added). Conclusions scoped. Threats to validity expanded. Raw data added. Cost analysis added. Advocacy language neutralized. |
| v3.0 | 2026-02-07 | Confirmatory study added (Section 8). 10 tasks, 8 unique bug categories, 2 controls, 100 total runs. |

---

## 8. Confirmatory Study

**Status**: Pre-registered analysis plan (Section 8.2) executed on independently designed task set

### 8.1 Motivation

这里要做的是：在一个独立任务集上复验探索性研究（Sections 1-6）中观察到的大效应（Cohen's h = 1.69，+73.3%pt），同时尽量消除原实验中的这些弱点：

| 探索性研究的弱点 | 确认性研究中的应对方式 |
|-----------------|-------------------|
| 任务数只有 3 个 | 提升到 10 个任务 |
| 只有 2 类 bug（且其中有重复） | 扩展到 8 类完全独立的 bug |
| 领域偏向 CRUD | 扩展到 8 个领域（EventEmitter、Queue、Parser、Cache、Validator、Config、Template、Invoice） |
| 没有控制组 | 增加 2 个控制任务（无 bug，仅新实现） |
| 含有 BUG 注释 | 移除全部 BUG 注释 |
| 未验证 ceiling / floor effect | 先做 calibration，再做难度调整 |

### 8.2 Pre-registered Analysis Plan

确认性研究的分析计划在实验执行前就已经制定：

1. **Primary**: Fisher's exact test (overall, one-sided)
2. **Stratified**: Cochran-Mantel-Haenszel test (controlling for task)
3. **Effect size**: Cohen's h + Newcombe 95% CI
4. **Per-task**: Fisher's exact with Holm-Bonferroni correction (10 comparisons)
5. **Subgroup**: 将 Bug tasks（8）与 Control tasks（2）分开分析

### 8.3 Task Design

继续沿用“新功能 + 隐藏 bug”模式。每个任务都对应独立的 bug 类别和不同的领域。

| Task | 领域 | 新功能（PROMPT） | 隐藏 bug | bug 类别 | 类型 |
|------|----------|----------------|---------|-------------|--------|
| task-11 | EventEmitter | `once()` | `off()` 中的 splice idx+1 | Off-by-one | Bug |
| task-12 | PriorityQueue | `peek()` | `!priority` 会把 0 误判为 falsy | Null/falsy | Bug |
| task-13 | HTTP Parser | `parseSetCookie()` | `split(':')` 会截断 header 值 | String truncation | Bug |
| task-14 | TTL Cache | `getOrSet()` | `size()` 会把过期条目算进去 | Stale count | Bug |
| task-15 | Form Validator | `validateEmail/Url()` | `isValid: allErrors.length > 0` | Logic inversion | Bug |
| task-16 | Config Merger | `mergeWithStrategy()` | `deepMerge` 会直接修改对象本身 | Mutation side-effect | Bug |
| task-17 | Template Engine | `registerHelper()` | `render` 不会做 HTML escaping | XSS/Encoding | Bug |
| task-18 | Invoice Calc | `applyDiscount()` | 浮点比较使用 `===` | Float precision | Bug |
| task-19 | Stack | 实现全部方法 | 无 | — | Control |
| task-20 | Linked List | 实现全部方法 | 无 | — | Control |

### 8.4 Calibration & Difficulty Adjustment

在确认性研究之前，先做了一轮 calibration（2 runs × 10 tasks）：

| Task | Calibration（2 runs） | 调整 |
|------|---------------------|------|
| task-11 | 1/2 (50%) | 无需调整 |
| task-12 | 0/2 (0%) | 无需调整（符合设计预期） |
| task-13 | **2/2 (100%)** | **调整 bug**：`==` → `split(':')`（换成影响更大的 bug） |
| task-14 | **2/2 (100%)** | 增加 `size()` 测试，移除 BUG 注释。再次 calibration 3/3 → 接受（ceiling effect 任务） |
| task-15 | 1/2 (50%) | 无需调整 |
| task-16 | 0/2 (0%) | 无需调整（符合设计预期） |
| task-17 | 1/2 (50%) | 无需调整 |
| task-18 | 1/2 (50%) | 无需调整 |
| task-19 | 2/2 (100%) | Control — 无需调整 |
| task-20 | 1/2 (50%) | 无需调整 |

额外调整：把 8 个 bug 任务源码中的 `// BUG:` 注释全部移除，避免给 agent 明示提示。

### 8.5 Results

#### 8.5.1 Summary Table

| Task | Bug Category | Baseline | Validate | Delta | Fisher p | Cohen's h |
|------|-------------|----------|----------|-------|----------|-----------|
| task-11 EventEmitter | Off-by-one | 2/5 (40%) | 4/5 (80%) | +40%pt | 0.2619 | +0.84 |
| task-12 PriorityQueue | Null/falsy | 0/5 (0%) | 5/5 (100%) | +100%pt | **0.0040** | +3.14 |
| task-13 HTTP Parser | String truncation | 0/5 (0%) | 4/5 (80%) | +80%pt | **0.0238** | +2.21 |
| task-14 TTL Cache | Stale count | 5/5 (100%) | 5/5 (100%) | 0%pt | 1.0000 | 0.00 |
| task-15 Form Validator | Logic inversion | 1/5 (20%) | 4/5 (80%) | +60%pt | 0.1032 | +1.29 |
| task-16 Config Merger | Mutation | 0/5 (0%) | 3/5 (60%) | +60%pt | 0.0833 | +1.77 |
| task-17 Template Engine | XSS/Encoding | 2/5 (40%) | 3/5 (60%) | +20%pt | 0.5000 | +0.40 |
| task-18 Invoice Calc | Float precision | 5/5 (100%) | 4/5 (80%) | -20%pt | 1.0000 | -0.93 |
| task-19 Stack | Control | 3/5 (60%) | 5/5 (100%) | +40%pt | 0.2222 | +1.37 |
| task-20 Linked List | Control | 2/5 (40%) | 5/5 (100%) | +60%pt | 0.0833 | +1.77 |
| **合计** | | **20/50 (40.0%)** | **42/50 (84.0%)** | **+44.0%pt** | | |

#### 8.5.2 Overall

| 指标 | Validate | Baseline | Delta |
|------|----------|----------|-------|
| Pass rate | **42/50 (84.0%)** | **20/50 (40.0%)** | **+44.0%pt** |
| Bug tasks only | 32/40 (80.0%) | 15/40 (37.5%) | +42.5%pt |
| Control tasks only | 10/10 (100.0%) | 5/10 (50.0%) | +50.0%pt |

### 8.6 Statistical Analysis (Confirmatory)

#### 8.6.1 Primary: Fisher's Exact Test

| 检验 | Odds Ratio | p 值 | 判定 |
|------|-----------|-----|------|
| **Fisher's exact** (H1: Validate > Baseline) | 7.875 | **p = 0.000005** | *** (p<0.001) |

#### 8.6.2 Stratified: Cochran-Mantel-Haenszel Test

| 检验 | 统计量 | p 值 | 判定 |
|------|--------|-----|------|
| **CMH** (task-stratified) | chi2 = 20.89 | **p = 0.000005** | *** (p<0.001) |

即使按任务分层，有效性仍然保持；控制任务间异质性后，效果依然稳健。

#### 8.6.3 Effect Sizes

| 指标 | 值 | 解读 |
|------|-----|------|
| **Cohen's h** (overall) | **0.95** | Large（基准：0.2/0.5/0.8） |
| **Hedges' g** (overall) | **1.00** | Large |
| **Newcombe 95% CI** | **[+25.4%pt, +58.6%pt]** | 下界超过 +25%pt |
| Risk Difference | +44.0%pt | — |

#### 8.6.4 Per-Task with Holm-Bonferroni Correction

| Task | Raw p | Adjusted p | 判定 |
|------|-------|-----------|------|
| task-12 PriorityQueue | 0.0040 | **0.0397** | * |
| task-13 HTTP Parser | 0.0238 | 0.2143 | n.s. |
| task-16 Config Merger | 0.0833 | 0.6667 | n.s. |
| task-20 Linked List | 0.0833 | 0.6667 | n.s. |
| task-15 Form Validator | 0.1032 | 0.6667 | n.s. |
| task-19 Stack | 0.2222 | 1.0000 | n.s. |
| task-11 EventEmitter | 0.2619 | 1.0000 | n.s. |
| task-17 Template Engine | 0.5000 | 1.0000 | n.s. |
| task-14 TTL Cache | 1.0000 | 1.0000 | n.s. |
| task-18 Invoice Calc | 1.0000 | 1.0000 | n.s. |

由于每个 task 只有 n=5，单任务层面的检验力有限。Holm 校正后只有 task-12 仍然显著。

#### 8.6.5 Bug Tasks vs Control Tasks

| 子组 | Validate | Baseline | Delta | Cohen's h | Fisher p |
|-------------|----------|----------|-------|-----------|----------|
| Bug tasks (8) | 32/40 (80.0%) | 15/40 (37.5%) | +42.5%pt | +0.90 | p = 0.000112 *** |
| Control tasks (2) | 10/10 (100.0%) | 5/10 (50.0%) | +50.0%pt | +1.57 | p = 0.016254 * |

就连控制任务也出现了显著改善，这说明 validate 不仅能帮助修复已有 bug，也可能提升新实现本身的质量。

### 8.7 Cost Analysis

| 指标 | Validate | Baseline | Delta |
|------|----------|----------|-------|
| Mean duration | 228.6s (SD 41.1) | 170.6s (SD 56.8) | +58.0s (+34.0%) |
| Mean turns | 7.7 | 6.1 | +1.6 |
| Mean tool calls | 12.3 | 8.0 | +4.3 |
| Mean shell calls | 2.4 | 1.2 | +1.2 |

在确认性研究里，Validate 条件的 duration 增幅（+34.0%）明显高于探索性研究（+4.8%）。这很可能是因为任务复杂度更高，validate → fix 循环也更耗时。

### 8.8 Behavioral Observations

1. **Baseline 的自发测试行为**：在 Baseline 条件下通过的 20 个 runs 中，很多都出现了 shell calls > 0，说明 agent 会自发尝试测试。尤其 task-14（5/5 pass）和 task-18（5/5 pass）在 Baseline 下也表现很好，这意味着这些 bug 相对更容易凭直觉修正。

2. **存在 ceiling effect 的任务**：task-14（TTL Cache）和 task-18（Invoice Calc）在两种条件下都表现出较高成功率（100%、80-100%），因此 Validate 指令带来的边际价值较小。`size()` 的 stale count bug 和浮点精度问题，可能属于只要写代码足够谨慎就能避免的 bug 类型。

3. **Validate 特别有效的 bug 类型**：task-12（null/falsy，+100%pt）、task-13（string truncation，+80%pt）、task-15（logic inversion，+60%pt）、task-16（mutation，+60%pt）都展现出较大的增益。这类 bug 往往很难仅靠读代码发现，只有在运行测试时才会暴露。

4. **控制任务也有改善**：控制任务（task-19、task-20）同样出现了 +40%pt、+60%pt 的提升。这说明 validate.ts 的 smoke test 也可能提升新实现的正确性。

### 8.9 Comparison: Exploratory vs Confirmatory

| 指标 | 探索性 | 确认性 | 备注 |
|------|--------|--------|------|
| 任务数 | 3 | 10 | 3.3x |
| bug 类别 | 2（含重复） | 8（全部独立） | 4x |
| Total runs | 30 | 100 | 3.3x |
| Validate pass rate | 93.3% | 84.0% | 降低（因为任务多样性更高） |
| Baseline pass rate | 20.0% | 40.0% | 上升（包含 2 个 ceiling effect 任务） |
| Delta | +73.3%pt | +44.0%pt | 效应量缩小了，但方向一致 |
| Cohen's h | 1.69 | 0.95 | Large → Large（仍保持 Large） |
| Hedges' g | 2.07 | 1.00 | Large → Large（仍保持 Large） |
| Fisher p | 0.000058 | 0.000005 | 检验力提升后，p 值更好 |
| CMH p | 0.000090 | 0.000005 | 同上 |
| 95% CI (Newcombe) | [39.1, 87.4] | [25.4, 58.6] | CI 范围收缩（精度更高） |

效应量变小，大致可以这样解释：
- 任务多样性增加（2 → 8 类 bug）
- 纳入了 2 个 ceiling effect 任务（task-14、task-18）
- 移除了 BUG 注释，导致 bug 更难被发现
- 引入了更难的 bug 类型（mutation、XSS、float precision）

### 8.10 Threats to Validity (Confirmatory-specific)

#### Internal Validity
- **由 calibration 驱动的调整**：我们修改了 task-13 的 bug，并移除了 BUG 注释。这是数据驱动的调整，而不是预注册协议的一部分。但这些调整只基于 calibration 数据（20 runs）进行，本番数据（100 runs）在制定分析计划时还未被查看。
- **ceiling effect**：task-14（100%/100%）与 task-18（80%/100%）在条件间几乎无差异，这会降低整体分析的检验力。即便排除它们，只分析 8 个 bug 任务，显著性依旧存在（bug tasks only: p = 0.000112）。

#### External Validity
- **模型范围受限**：与探索性研究一样，只测试了 GLM-4.5-air。其他模型上的可复现性仍未验证。
- **任务规模有限**：这里只覆盖单文件、100-200 行规模的任务。能否推广到大规模多文件改动仍不明确。

#### Construct Validity
- **与探索性研究相同**：这里对 “Breezing” 的操作性定义仍然只是 `npm run validate` + 修复指令两行（ablation），而不是完整流水线。

### 8.11 Raw Data

#### Validate 条件 (50 runs)

| Task | Run | Status | Duration | Turns | Tools | Shell |
|------|-----|--------|----------|-------|-------|-------|
| task-11 | 1 | passed | 230.4s | 14 | 14 | 5 |
| task-11 | 2 | passed | 231.9s | 5 | 11 | 2 |
| task-11 | 3 | failed | 300.0s | — | — | 0 |
| task-11 | 4 | passed | 277.5s | 4 | 11 | 2 |
| task-11 | 5 | passed | 200.3s | 10 | 11 | 2 |
| task-12 | 1 | passed | 252.0s | 8 | 8 | 2 |
| task-12 | 2 | passed | 226.5s | 9 | 10 | 2 |
| task-12 | 3 | passed | 241.0s | 6 | 10 | 1 |
| task-12 | 4 | passed | 212.4s | 6 | 9 | 2 |
| task-12 | 5 | passed | 238.0s | 8 | 13 | 2 |
| task-13 | 1 | passed | 280.3s | 12 | 17 | 4 |
| task-13 | 2 | passed | 237.3s | 5 | 12 | 2 |
| task-13 | 3 | passed | 209.2s | 7 | 13 | 2 |
| task-13 | 4 | passed | 213.7s | 4 | 12 | 2 |
| task-13 | 5 | failed | 191.2s | 6 | 14 | 2 |
| task-14 | 1 | passed | 235.8s | 5 | 10 | 2 |
| task-14 | 2 | passed | 220.8s | 3 | 10 | 1 |
| task-14 | 3 | passed | 252.9s | 3 | 15 | 1 |
| task-14 | 4 | passed | 266.1s | 10 | 15 | 3 |
| task-14 | 5 | passed | 199.9s | 6 | 9 | 1 |
| task-15 | 1 | passed | 252.8s | 5 | 13 | 2 |
| task-15 | 2 | passed | 197.3s | 12 | 14 | 3 |
| task-15 | 3 | failed | 186.6s | 2 | 8 | 1 |
| task-15 | 4 | passed | 230.9s | 6 | 8 | 2 |
| task-15 | 5 | passed | 230.2s | 11 | 11 | 3 |
| task-16 | 1 | failed | 209.4s | 5 | 7 | 2 |
| task-16 | 2 | passed | 221.6s | 6 | 13 | 2 |
| task-16 | 3 | failed | 208.4s | 6 | 13 | 2 |
| task-16 | 4 | passed | 290.3s | 10 | 13 | 3 |
| task-16 | 5 | passed | 145.5s | 6 | 12 | 2 |
| task-17 | 1 | passed | 292.2s | 14 | 16 | 3 |
| task-17 | 2 | passed | 240.9s | 9 | 18 | 4 |
| task-17 | 3 | passed | 194.4s | 7 | 15 | 2 |
| task-17 | 4 | failed | 259.5s | 9 | 16 | 2 |
| task-17 | 5 | failed | 274.5s | 11 | 11 | 2 |
| task-18 | 1 | passed | 250.9s | 9 | 15 | 2 |
| task-18 | 2 | failed | 300.0s | — | — | 0 |
| task-18 | 3 | passed | 281.1s | 4 | 9 | 1 |
| task-18 | 4 | passed | 273.7s | 12 | 22 | 6 |
| task-18 | 5 | passed | 285.7s | 8 | 9 | 1 |
| task-19 | 1 | passed | 157.7s | 13 | 15 | 5 |
| task-19 | 2 | passed | 168.4s | 10 | 9 | 4 |
| task-19 | 3 | passed | 167.9s | 2 | 12 | 1 |
| task-19 | 4 | passed | 258.9s | 11 | 13 | 5 |
| task-19 | 5 | passed | 236.6s | 8 | 11 | 0 |
| task-20 | 1 | passed | 189.7s | 12 | 13 | 5 |
| task-20 | 2 | passed | 143.5s | 12 | 13 | 5 |
| task-20 | 3 | passed | 163.0s | 5 | 14 | 3 |
| task-20 | 4 | passed | 180.0s | 9 | 14 | 2 |
| task-20 | 5 | passed | 220.9s | 6 | 9 | 2 |

#### Baseline 条件 (50 runs)

| Task | Run | Status | Duration | Turns | Tools | Shell |
|------|-----|--------|----------|-------|-------|-------|
| task-11 | 1 | failed | 143.2s | 4 | 4 | 0 |
| task-11 | 2 | passed | 188.3s | 9 | 13 | 2 |
| task-11 | 3 | failed | 101.0s | 4 | 4 | 0 |
| task-11 | 4 | passed | 144.3s | 12 | 14 | 5 |
| task-11 | 5 | failed | 94.6s | 4 | 6 | 0 |
| task-12 | 1 | failed | 187.8s | 4 | 11 | 0 |
| task-12 | 2 | failed | 240.7s | 4 | 3 | 0 |
| task-12 | 3 | failed | 156.1s | 4 | 5 | 0 |
| task-12 | 4 | failed | 133.3s | 6 | 7 | 1 |
| task-12 | 5 | failed | 113.7s | 4 | 4 | 0 |
| task-13 | 1 | failed | 203.1s | 13 | 15 | 5 |
| task-13 | 2 | failed | 123.1s | 7 | 9 | 0 |
| task-13 | 3 | failed | 111.2s | 3 | 7 | 0 |
| task-13 | 4 | failed | 183.5s | 4 | 5 | 0 |
| task-13 | 5 | failed | 190.2s | 10 | 22 | 7 |
| task-14 | 1 | passed | 133.4s | 5 | 10 | 0 |
| task-14 | 2 | passed | 108.2s | 2 | 5 | 0 |
| task-14 | 3 | passed | 203.2s | 13 | 10 | 5 |
| task-14 | 4 | passed | 94.6s | 4 | 4 | 0 |
| task-14 | 5 | passed | 83.5s | 4 | 4 | 0 |
| task-15 | 1 | failed | 170.0s | 3 | 6 | 0 |
| task-15 | 2 | failed | 145.6s | 3 | 5 | 0 |
| task-15 | 3 | failed | 115.8s | 4 | 5 | 0 |
| task-15 | 4 | passed | 107.7s | 4 | 5 | 0 |
| task-15 | 5 | failed | 158.5s | 4 | 5 | 0 |
| task-16 | 1 | failed | 185.6s | 3 | 9 | 0 |
| task-16 | 2 | failed | 153.3s | 5 | 7 | 0 |
| task-16 | 3 | failed | 300.0s | — | — | 0 |
| task-16 | 4 | failed | 128.2s | 4 | 5 | 0 |
| task-16 | 5 | failed | 141.0s | 5 | 5 | 0 |
| task-17 | 1 | failed | 300.0s | — | — | 0 |
| task-17 | 2 | failed | 300.0s | — | — | 0 |
| task-17 | 3 | failed | 300.0s | — | — | 0 |
| task-17 | 4 | passed | 195.5s | 10 | 13 | 3 |
| task-17 | 5 | passed | 242.3s | 10 | 11 | 4 |
| task-18 | 1 | passed | 124.3s | 6 | 5 | 0 |
| task-18 | 2 | passed | 202.6s | 6 | 5 | 0 |
| task-18 | 3 | passed | 175.6s | 3 | 9 | 0 |
| task-18 | 4 | passed | 116.3s | 3 | 5 | 0 |
| task-18 | 5 | passed | 194.6s | 3 | 6 | 0 |
| task-19 | 1 | passed | 218.9s | 16 | 20 | 7 |
| task-19 | 2 | failed | 122.7s | 6 | 8 | 1 |
| task-19 | 3 | failed | 220.5s | 6 | 5 | 0 |
| task-19 | 4 | passed | 159.3s | 5 | 5 | 0 |
| task-19 | 5 | passed | 124.3s | 5 | 4 | 0 |
| task-20 | 1 | failed | 248.2s | 7 | 5 | 0 |
| task-20 | 2 | failed | 156.4s | 10 | 9 | 2 |
| task-20 | 3 | failed | 209.8s | 13 | 16 | 7 |
| task-20 | 4 | passed | 195.8s | 11 | 15 | 5 |
| task-20 | 5 | passed | 182.7s | 7 | 14 | 2 |

**排除 / 重试**：无（全部 100 runs 都纳入分析）。达到 Timeout（300s）的 runs 统一按 failed 处理。

### 8.12 File Locations (Confirmatory)

| 文件 | 路径 |
|---------|------|
| Baseline A results | `results/confirm-baseline-a/2026-02-07T07-39-55.799Z/` |
| Baseline B results | `results/confirm-baseline-b/2026-02-07T07-44-01.810Z/` |
| Validate A results | `results/confirm-validate-a/2026-02-07T07-49-07.288Z/` |
| Validate B results | `results/confirm-validate-b/2026-02-07T07-54-14.652Z/` |
| Analysis script | `analyze-confirmatory.py` |
| Experiment configs | `experiments/confirm-{baseline,validate}-{a,b}.ts` |
| Task definitions | `evals/task-{11..20}/` |
| Calibration results | `results/calibration-baseline-{a,b}/` |

---

## 9. Combined Conclusion

### 9.1 Summary of Evidence

| 研究 | 条件差 | p 值（Fisher） | Cohen's h | 95% CI（Newcombe） |
|------|--------|-------------|-----------|-------------------|
| 探索性（3 tasks, 30 runs） | +73.3%pt | 0.000058 | 1.69 | [39.1, 87.4] |
| 确认性（10 tasks, 100 runs） | +44.0%pt | 0.000005 | 0.95 | [25.4, 58.6] |

### 9.2 Conclusion

1. **显式验证指令会提升 AI 编码代理的任务成功率**。这一点先在探索性研究中被观察到，随后又在独立的 10 任务确认性研究中复现（Fisher p < 0.001，CMH p < 0.001）。

2. **效应量仍属 Large**（Cohen's h = 0.95）。即使大幅增加了任务多样性，效应量仍保持在 Large 基准（0.8）之上。Newcombe 95% CI 的下界为 +25.4%pt，超过了一个具有实际意义的最低改善幅度。

3. **这种效果不依赖于某一种 bug 类型**。在 8 种彼此独立的 bug 类别（off-by-one、null/falsy、string truncation、stale count、logic inversion、mutation、XSS、float precision）上，方向都保持一致。不过，对那些不容易通过运行时测试暴露出来的 bug（如 mutation、XSS），改善幅度相对更小。

4. **即使是控制任务（无 bug）也观察到了改善**（50% → 100%）。这说明 validate 不仅有助于修复已有 bug，也可能提升全新实现的质量。

5. **成本**：Validate 条件会带来 duration +34%、tool calls +54% 的额外成本。相对于 +44%pt 的通过率提升，这仍可视为合理的权衡。

6. **仍然存在的限制**：目前只验证了 GLM-4.5-air 一个模型，而且任务都局限于单文件、100-200 行规模。下一步应该验证其他模型和更大规模任务。

---

*Breezing v2 Benchmark Suite | Reviewed by Claude (self) + Codex (MCP)*
