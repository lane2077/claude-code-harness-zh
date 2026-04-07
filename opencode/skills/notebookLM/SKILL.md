---
name: notebookLM
description: "生成 NotebookLM YAML 和幻灯片。用户提到 NotebookLM、YAML、幻灯片或演示材料时使用。不要用于：实现工作、代码修复、评审或部署。"
description-en: "Generate NotebookLM YAML and slides. Document craftsman shows skill. Use when user mentions NotebookLM, YAML, slides, or presentations. Do NOT load for: implementation work, code fixes, reviews, or deployments."
description-zh: "生成 NotebookLM YAML 和幻灯片。用户提到 NotebookLM、YAML、幻灯片或演示材料时使用。不要用于：实现工作、代码修复、评审或部署。"
description-ja: "生成 NotebookLM YAML 和幻灯片。用户提到 NotebookLM、YAML、幻灯片或演示材料时使用。不要用于：实现工作、代码修复、评审或部署。"
allowed-tools: ["Read", "Write", "Edit"]
argument-hint: "[yaml|slides]"
---

# NotebookLM Skill

这是一组负责文档生成的技能。

## 功能详情

| 功能 | 详情 |
|------|------|
| **NotebookLM YAML** | See [references/notebooklm-yaml.md](${CLAUDE_SKILL_DIR}/references/notebooklm-yaml.md) |
| **幻灯片 YAML** | See [references/notebooklm-slides.md](${CLAUDE_SKILL_DIR}/references/notebooklm-slides.md) |

## 执行步骤

1. 对用户请求进行分类
2. 从上面的“功能详情”中读取合适的参考文件
3. 按参考内容生成

---

## 🔧 PDF 页范围读取（Claude Code 2.1.49+）

这是一个用于高效处理大型 PDF 的功能。

### 按页范围读取

```javascript
// 读取指定页范围
Read({ file_path: "docs/spec.pdf", pages: "1-10" })

// 只查看目录
Read({ file_path: "docs/manual.pdf", pages: "1-3" })

// 只读特定章节
Read({ file_path: "docs/api-reference.pdf", pages: "25-45" })
```

### 按使用场景推荐的读取方式

| 场景 | 推荐读取方式 | 理由 |
|--------|----------------|------|
| **100 页以上的 PDF** | 先读目录(1-3) → 再读相关章节 | 最小化 token 消耗 |
| **规格书评审** | 按章节范围读取 | 只精读必要部分 |
| **API 文档** | 从端点目录开始 | 先掌握整体结构再读细节 |
| **学术论文** | Abstract + 结论 → 正文 | 先抓住重点 |
| **技术手册** | 目录 + 故障排查章节 | 优先读实用部分 |

### 生成 NotebookLM YAML 时的使用示例

```markdown
例如从大型 PDF（300 页技术规格书）生成 YAML：

1. **先读目录**（1-5 页）
   Read({ file_path: "spec.pdf", pages: "1-5" })
   → 理解章节结构

2. **读取各章开头**（每章前 2 页）
   Read({ file_path: "spec.pdf", pages: "10-11" })  // 第 1 章
   Read({ file_path: "spec.pdf", pages: "45-46" })  // 第 2 章
   → 掌握各章概要

3. **精读关键章节**
   Read({ file_path: "spec.pdf", pages: "78-95" })  // API Reference
   → 提取详细内容

通过这种方式，不需要把 300 页全部读完，也能高效生成 YAML。
```

### 最佳实践

| 原则 | 说明 |
|------|------|
| **分阶段读取** | 按“目录 → 概要 → 细节”的顺序读取 |
| **只读相关页** | 只指定任务需要的页面 |
| **节省 token** | 全页通读是最后手段 |
| **先理解结构** | 先通过目录掌握全貌，再读细节 |

### 与传统做法的比较

| 方法 | token 消耗 | 处理时间 | 精度 |
|------|------------|---------|------|
| **整份读取**（300 页） | ~150,000 | 长 | 高 |
| **按范围读取**（所需 30 页） | ~15,000 | 短 | 高 |

→ **可以减少约 90% token 消耗并缩短处理时间**
