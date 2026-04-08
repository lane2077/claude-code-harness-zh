/**
 * @file emphasis.ts
 * @description Auto-generated Zod schema for Emphasis Schema
 * @version 1.0.0
 * @generated This file is auto-generated from schemas/emphasis.schema.json
 *           All $ref references are resolved during generation.
 *           DO NOT EDIT MANUALLY - run `npm run generate:schemas` instead
 */

import { z } from 'zod';

/**
 * 强调表现的 schema，用于定义文本强调、音效、颜色和位置。
 */
export const EmphasisSchema = z.object({ "level": z.enum(["high","medium","low"]).describe("强调级别"), "text": z.array(z.object({ "content": z.string().describe("要强调的文本内容"), "start_ms": z.number().int().gte(0).describe("强调开始时间（相对场景位置，单位毫秒）").optional(), "duration_ms": z.number().int().gte(1).describe("强调显示时长（毫秒）").default(1000), "style": z.enum(["bold","glitch","underline","highlight","glow"]).describe("文本样式").default("bold") }).strict()).describe("需要强调的文本元素（关键词 / 短语）").default([]), "sound": z.object({ "type": z.enum(["none","pop","whoosh","chime","ding"]).describe("音效类型").default("none"), "volume": z.number().gte(0).lte(1).describe("音量（0.0-1.0）").default(0.5), "timing": z.enum(["start","end","peak"]).describe("音效触发时机").default("start"), "trigger_ms": z.number().int().gte(0).describe("音效触发时间（相对场景位置，单位毫秒）").default(0) }).strict().describe("音效设置").optional(), "color": z.object({ "primary": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("主色（HEX 格式）").default("#00F5FF"), "secondary": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("辅色（HEX 格式，用于渐变）").optional(), "glow": z.boolean().describe("是否启用 glow 效果").default(true), "glow_intensity": z.number().gte(0).lte(100).describe("glow 强度（模糊半径，像素）").default(20) }).strict().describe("强调颜色设置").optional(), "position": z.object({ "alignment": z.enum(["center","top","bottom","left","right","top_left","top_right","bottom_left","bottom_right"]).describe("位置对齐方式").default("center"), "offset": z.object({ "x": z.number().describe("X 轴偏移").default(0), "y": z.number().describe("Y 轴偏移").default(0) }).strict().describe("位置偏移（像素）").optional(), "padding": z.number().gte(0).describe("距离屏幕边缘的 padding（像素）").default(40) }).strict().describe("强调元素的位置设置").optional(), "animation": z.object({ "entry": z.enum(["none","fade_in","slide_in","zoom_in","bounce"]).describe("入场动画").default("fade_in"), "exit": z.enum(["none","fade_out","slide_out","zoom_out"]).describe("退场动画").default("fade_out"), "duration_ms": z.number().int().gte(1).lte(2000).describe("动画时长（毫秒）").default(500), "pulse": z.boolean().describe("是否启用脉冲效果（闪烁 / 缩放）").default(false), "pulse_speed": z.number().gte(0.1).lte(10).describe("脉冲速度（每秒循环次数）").default(1) }).strict().describe("强调显示的动画设置").optional(), "background": z.object({ "enabled": z.boolean().describe("是否显示背景").default(false), "color": z.string().describe("背景颜色（HEX 或 RGBA）").default("rgba(0, 0, 0, 0.8)"), "border_radius": z.number().gte(0).describe("圆角半径（像素）").default(8), "padding": z.object({ "top": z.number().gte(0).default(16), "right": z.number().gte(0).default(32), "bottom": z.number().gte(0).default(16), "left": z.number().gte(0).default(32) }).strict().describe("背景内边距（像素）").optional(), "border": z.object({ "enabled": z.boolean().default(false), "width": z.number().gte(0).default(2), "color": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("边框颜色（HEX 格式）").default("#00F5FF") }).strict().describe("边框设置").optional() }).strict().describe("强调元素的背景设置（如盒状展示）").optional(), "typography": z.object({ "font_size": z.number().gte(12).lte(200).describe("字体大小（像素）").default(48), "font_weight": z.union([z.literal(100), z.literal(200), z.literal(300), z.literal(400), z.literal(500), z.literal(600), z.literal(700), z.literal(800), z.literal(900), z.literal("normal"), z.literal("bold")]).describe("字体粗细").default(700), "font_family": z.string().describe("字体家族").default("sans-serif"), "line_height": z.number().gte(0.5).lte(3).describe("行高（倍率）").default(1.5), "letter_spacing": z.number().describe("字间距（像素）").default(0), "text_transform": z.enum(["none","uppercase","lowercase","capitalize"]).describe("文本转换").default("none") }).strict().describe("排版设置").optional() }).strict().describe("强调表现的 schema，用于定义文本强调、音效、颜色和位置。")

/**
 * Inferred TypeScript type from Zod schema
 */
export type Emphasis = z.infer<typeof EmphasisSchema>;

/**
 * Schema metadata
 */
export const EmphasisMeta = {
  version: '1.0.0',
  title: 'Emphasis Schema',
  description: '强调表现的 schema，用于定义文本强调、音效、颜色和位置。',
} as const;
