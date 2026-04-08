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
3. 按照参考文件的要求生成内容

---

## 🔧 PDF 页面范围读取（Claude Code 2.1.49+）

用于高效处理大型 PDF。

### 按页面范围读取

```javascript
// 按页面范围读取
Read({ file_path: "docs/spec.pdf", pages: "1-10" })

// 只查看目录
Read({ file_path: "docs/manual.pdf", pages: "1-3" })

// 只读取指定章节
Read({ file_path: "docs/api-reference.pdf", pages: "25-45" })
```

### 各类场景的推荐做法

| 场景 | 推荐读取方式 | 原因 |
|--------|----------------|------|
| **100 页以上 PDF** | 目录（1-3 页）→ 只读相关章节 | 最小化 token 消耗 |
| **规格书评审** | 按章节指定范围 | 只精读必要部分 |
| **API 文档** | 从接口目录（目录页）开始 | 先理解整体结构再看细节 |
| **学术论文** | Abstract + 结论 → 正文 | 先抓重点 |
| **技术手册** | 目录 + 故障排查章节 | 优先看更实用的内容 |

### 生成 NotebookLM YAML 时的用法示例

```markdown
如果要从大型 PDF（300 页技术规格书）中生成 YAML：

1. **先读目录**（1-5 页）
   Read({ file_path: "spec.pdf", pages: "1-5" })
   → 了解章节结构

2. **读各章开头**（每章前 2 页）
   Read({ file_path: "spec.pdf", pages: "10-11" })  // 第1章
   Read({ file_path: "spec.pdf", pages: "45-46" })  // 第2章
   → 了解各章概要

3. **精读重点章节**
   Read({ file_path: "spec.pdf", pages: "78-95" })  // API 参考文档
   → 提取详细内容

用这种方式，不必读完整个 300 页，也能高效生成 YAML。
```

### 最佳实践

| 原则 | 说明 |
|------|------|
| **分阶段读取** | 按“目录 → 概要 → 细节”的顺序阅读 |
| **只读相关页面** | 只指定任务真正需要的页面 |
| **节省 token** | 全页读取应作为最后手段 |
| **优先理解结构** | 先通过目录把握整体，再进入细节 |

### 与传统方法对比

| 方法 | Token 消耗 | 处理时间 | 精度 |
|------|------------|---------|------|
| **读取全部页面**（300 页） | ~150,000 | 长 | 高 |
| **按范围读取**（需要的 30 页） | ~15,000 | 短 | 高 |

→ **可节省约 90% 的 token，并显著缩短处理时间**
