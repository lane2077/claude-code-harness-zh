# Social Content

这个目录用于存放面向外部发布内容（如 X）的正本。

## 放什么

- 发文正文
- 线程草稿
- 图片生成提示词
- alt 文本
- 发文备注

补充说明：
- `x-article` 生成过程中的 package 会统一放在 `out/social/<slug>/`
- 其中会包含 `article.md`、图片、质量报告和 API 响应
- `docs/social/` 用来存放已提升为公开正本的内容

## 不放什么

- 已生成的图片
- 候选渲染图
- 用于比较的派生图
- 临时输出

这些内容应放在 `out/social/`。

`out/x-post/`、`out/x-promo/` 等旧目录会为了兼容继续保留，但新的 social 类产物应优先写入 `out/social/`。

## 命名规则

- 更新介绍：`claude-code-<version>-harness-update.md`
- 一般公告：`harness-<topic>-x-post.md`
- 优先使用主题名，而不是流水号

## 运营规则

- 如果发文前需要改文案，就直接改这个目录下的正本
- 生成图片后的产物只追加到 `out/social/`
- 如果拿不准，就以 `docs/content-layout.md` 作为正本规则
