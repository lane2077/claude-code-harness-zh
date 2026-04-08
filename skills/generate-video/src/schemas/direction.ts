/**
 * @file direction.ts
 * @description Auto-generated Zod schema for Direction Schema
 * @version 1.0.0
 * @generated This file is auto-generated from schemas/direction.schema.json
 *           All $ref references are resolved during generation.
 *           DO NOT EDIT MANUALLY - run `npm run generate:schemas` instead
 */

import { z } from 'zod';

/**
 * 演出系统的 schema，用于定义每个场景的演出参数（转场、强调、背景、时序）。
 */
export const DirectionSchema = z.object({ "scene_id": z.string().regex(new RegExp("^[a-zA-Z0-9_-]+$")).describe("目标场景的 ID（必须与 scenario 中的场景一致）"), "transition": z.object({ "type": z.enum(["fade","slide_in","zoom","cut"]).describe("转场类型"), "duration_ms": z.number().int().gte(0).lte(2000).describe("转场时长（毫秒）").default(500), "easing": z.enum(["linear","easeIn","easeOut","easeInOut"]).describe("缓动函数").default("easeInOut"), "direction": z.enum(["left","right","top","bottom"]).describe("滑入方向（仅用于 slide_in）").default("right") }).strict().describe("进入当前场景时的转场设置"), "emphasis": z.object({ "level": z.enum(["high","medium","low"]).describe("强调级别"), "text": z.array(z.string()).describe("需要强调的文本元素（关键词 / 短语）").default([]), "sound": z.enum(["none","pop","whoosh","chime","ding"]).describe("音效类型").default("none"), "color": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("强调颜色（HEX 格式）").default("#00F5FF"), "position": z.enum(["center","top","bottom","left","right"]).describe("强调元素的位置").default("center") }).strict().describe("场景内的强调表现"), "background": z.object({ "type": z.enum(["cyberpunk","corporate","minimal","gradient","particles"]).describe("背景类型"), "primary_color": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("主色（HEX 格式）").optional(), "secondary_color": z.string().regex(new RegExp("^#[0-9A-Fa-f]{6}$")).describe("辅色（HEX 格式）").optional(), "opacity": z.number().gte(0).lte(1).describe("背景不透明度").default(1), "blur": z.boolean().describe("是否对背景应用模糊").default(false) }).strict().describe("背景设置"), "timing": z.object({ "delay_before_ms": z.number().int().gte(0).describe("场景开始前的等待时间（毫秒）").default(0), "delay_after_ms": z.number().int().gte(0).describe("场景结束后的等待时间（毫秒）").default(0), "audio_start_offset_ms": z.number().int().describe("音频起始偏移（毫秒，正数=延后，负数=提前）").default(1000) }).strict().describe("场景内的时序调整") }).strict().describe("演出系统的 schema，用于定义每个场景的演出参数（转场、强调、背景、时序）。")

/**
 * Inferred TypeScript type from Zod schema
 */
export type Direction = z.infer<typeof DirectionSchema>;

/**
 * Schema metadata
 */
export const DirectionMeta = {
  version: '1.0.0',
  title: 'Direction Schema',
  description: '演出系统的 schema，用于定义每个场景的演出参数（转场、强调、背景、时序）。',
} as const;
