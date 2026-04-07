/**
 * @file visual-patterns.ts
 * @description Auto-generated Zod schema for Visual Patterns Schema
 * @version 1.0.0
 * @generated This file is auto-generated from schemas/visual-patterns.schema.json
 *           All $ref references are resolved during generation.
 *           DO NOT EDIT MANUALLY - run `npm run generate:schemas` instead
 */

import { z } from 'zod';

/**
 * 图片生成模式的 schema，定义比较图、概念图、流程图和强调图四种模式。
 */
export const VisualPatternsSchema = z.object({ "type": z.enum(["comparison","concept","flow","highlight"]).describe("图片模式类型"), "topic": z.string().min(1).max(200).describe("图片主题"), "style": z.enum(["minimalist","technical","modern","gradient","flat","3d"]).describe("视觉风格（可选）").default("modern"), "color_scheme": z.object({ "primary": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("主色（例如：#3B82F6）").optional(), "secondary": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("次色（例如：#10B981）").optional(), "accent": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("强调色（例如：#F59E0B）").optional(), "background": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("背景色（例如：#1F2937）").default("#1F2937") }).strict().describe("配色方案设置").optional(), "comparison": z.object({ "left_side": z.object({ "label": z.string().min(1).max(50).describe("标签（例如：Before、反例）"), "items": z.array(z.string().min(1).max(100)).min(1).max(5).describe("显示项列表"), "icon": z.enum(["x","warning","sad","slow","confused","broken"]).describe("图标类型（例如：x、warning、sad）").optional(), "sentiment": z.enum(["negative","neutral","caution"]).describe("情绪 / 印象").default("negative") }).strict().describe("左侧（Before / 反例）"), "right_side": z.object({ "label": z.string().min(1).max(50).describe("标签（例如：After、正例）"), "items": z.array(z.string().min(1).max(100)).min(1).max(5).describe("显示项列表"), "icon": z.enum(["check","star","happy","fast","clear","solid"]).describe("图标类型（例如：check、star、happy）").optional(), "sentiment": z.enum(["positive","neutral","success"]).describe("情绪 / 印象").default("positive") }).strict().describe("右侧（After / 正例）"), "divider": z.enum(["arrow","vs","line","gradient"]).describe("分隔线类型").default("arrow") }).strict().describe("comparison（比较图）模式设置").optional(), "concept": z.object({ "elements": z.array(z.object({ "id": z.string().regex(new RegExp("^[a-z0-9_-]+$")).describe("元素唯一 ID"), "label": z.string().min(1).max(50).describe("元素标签"), "description": z.string().max(200).describe("元素说明（可选）").optional(), "level": z.number().int().gte(0).lte(5).describe("层级（0 = 顶层）").default(0), "parent_id": z.string().regex(new RegExp("^[a-z0-9_-]+$")).describe("父元素 ID（用于表达层级结构）").optional(), "icon": z.enum(["box","circle","diamond","hexagon","cloud","gear","database","server","user","code"]).describe("图标类型").optional(), "emphasis": z.enum(["high","medium","low"]).describe("强调级别").default("medium") }).strict()).min(2).max(10).describe("概念元素列表"), "relationships": z.array(z.object({ "from": z.string().regex(new RegExp("^[a-z0-9_-]+$")).describe("关系起点元素 ID"), "to": z.string().regex(new RegExp("^[a-z0-9_-]+$")).describe("关系终点元素 ID"), "label": z.string().max(30).describe("关系标签（例如：包含、生成、依赖）").optional(), "type": z.enum(["hierarchy","flow","dependency","association"]).describe("关系类型").default("association"), "bidirectional": z.boolean().describe("是否为双向关系").default(false) }).strict()).describe("元素之间的关系").optional(), "layout": z.enum(["hierarchy","radial","grid","flow","circular"]).describe("布局类型").default("hierarchy") }).strict().describe("concept（概念图）模式设置").optional(), "flow": z.object({ "steps": z.array(z.object({ "id": z.string().regex(new RegExp("^[a-z0-9_-]+$")).describe("步骤唯一 ID"), "label": z.string().min(1).max(50).describe("步骤标签"), "description": z.string().max(150).describe("步骤详细说明").optional(), "order": z.number().int().gte(1).lte(20).describe("步骤顺序（从 1 开始）").optional(), "type": z.enum(["start","process","decision","end","parallel","subprocess"]).describe("步骤类型").default("process"), "icon": z.enum(["circle","square","diamond","rounded","hexagon"]).describe("图标类型").optional(), "duration": z.string().max(20).describe("预计耗时（例如：2 分钟、立即）").optional() }).strict()).min(2).max(10).describe("流程步骤"), "direction": z.enum(["horizontal","vertical","zigzag"]).describe("流程方向").default("horizontal"), "arrow_style": z.enum(["solid","dashed","dotted","thick","animated"]).describe("箭头样式").default("solid"), "show_numbers": z.boolean().describe("是否显示步骤编号").default(true) }).strict().describe("flow（流程图）模式设置").optional(), "highlight": z.object({ "main_text": z.string().min(1).max(100).describe("主文本（强调内容）"), "sub_text": z.string().max(150).describe("副文本（补充说明）").optional(), "icon": z.enum(["star","check","alert","info","trophy","rocket","fire","bolt","heart","none"]).describe("图标类型").default("none"), "position": z.enum(["center","top","bottom","left","right"]).describe("文本位置").default("center"), "effect": z.enum(["glow","shadow","gradient","outline","none"]).describe("视觉效果").default("glow"), "font_size": z.enum(["small","medium","large","xlarge"]).describe("字体大小").default("large"), "emphasis": z.enum(["high","medium","low"]).describe("强调级别").default("high") }).strict().describe("highlight（强调图）模式设置").optional(), "dimensions": z.object({ "width": z.number().int().gte(256).lte(2048).describe("宽度（像素）").default(1920), "height": z.number().int().gte(256).lte(2048).describe("高度（像素）").default(1080), "aspect_ratio": z.enum(["16:9","4:3","1:1","9:16"]).describe("宽高比").default("16:9") }).strict().describe("图片尺寸设置").optional(), "generation": z.object({ "seed": z.number().int().gte(0).describe("确定性种子值（用于复现）").optional(), "quality": z.enum(["draft","standard","high"]).describe("图片质量").default("standard"), "retries": z.number().int().gte(0).lte(5).describe("质量不合格时的最大重试次数").default(3) }).strict().describe("生成设置").optional(), "metadata": z.object({ "scene_id": z.string().describe("关联场景 ID").optional(), "purpose": z.string().max(50).describe("图片用途（例如：intro、demo、cta）").optional(), "tags": z.array(z.string().max(30)).max(10).describe("标签").optional() }).catchall(z.unknown()).describe("元数据（附加信息）").optional() }).strict().and(z.unknown().superRefine((x, ctx) => {
    const schemas = [z.object({ "type": z.literal("comparison").optional() }), z.object({ "type": z.literal("concept").optional() }), z.object({ "type": z.literal("flow").optional() }), z.object({ "type": z.literal("highlight").optional() })];
    const errors = schemas.reduce<z.ZodError[]>(
      (errors, schema) =>
        ((result) =>
          result.error ? [...errors, result.error] : errors)(
          schema.safeParse(x),
        ),
      [],
    );
    if (schemas.length - errors.length !== 1) {
      ctx.addIssue({
        path: ctx.path,
        code: "invalid_union",
        unionErrors: errors,
        message: "Invalid input: Should pass single schema",
      });
    }
  })).describe("图片生成模式的 schema，定义比较图、概念图、流程图和强调图四种模式。")

/**
 * Inferred TypeScript type from Zod schema
 */
export type VisualPatterns = z.infer<typeof VisualPatternsSchema>;

/**
 * Schema metadata
 */
export const VisualPatternsMeta = {
  version: '1.0.0',
  title: 'Visual Patterns Schema',
  description: '图片生成模式的 schema，定义比较图、概念图、流程图和强调图四种模式。',
} as const;
