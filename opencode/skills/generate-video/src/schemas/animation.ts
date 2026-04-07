/**
 * @file animation.ts
 * @description Auto-generated Zod schema for Animation Schema
 * @version 1.0.0
 * @generated This file is auto-generated from schemas/animation.schema.json
 *           All $ref references are resolved during generation.
 *           DO NOT EDIT MANUALLY - run `npm run generate:schemas` instead
 */

import { z } from 'zod';

/**
 * 动画配置的 schema，定义转场、缓动和弹簧物理参数。
 */
export const AnimationSchema = z.object({ "type": z.enum(["fade","slide_in","zoom","cut","spring","rotate","scale"]).describe("动画类型"), "duration_ms": z.number().int().gte(0).lte(10000).describe("动画时长（毫秒）"), "easing": z.enum(["linear","easeIn","easeOut","easeInOut","easeInQuad","easeOutQuad","easeInOutQuad","easeInCubic","easeOutCubic","easeInOutCubic"]).describe("缓动函数（type 为 spring 时忽略）").default("easeInOut"), "spring": z.object({ "damping": z.number().gte(1).lte(500).describe("阻尼系数，值越大停止越快").default(200), "stiffness": z.number().gte(1).lte(500).describe("弹簧刚度，值越大反弹越强").default(100), "mass": z.number().gte(0.1).lte(10).describe("质量，值越大运动越沉").default(1), "overshoot_clamping": z.boolean().describe("是否抑制过冲").default(false) }).strict().describe("弹簧物理参数，仅在 type 为 spring 时生效").optional(), "delay_ms": z.number().int().gte(0).describe("动画开始前延迟（毫秒）").default(0), "from": z.object({ "opacity": z.number().gte(0).lte(1).optional(), "x": z.number().describe("X 坐标偏移（像素）").optional(), "y": z.number().describe("Y 坐标偏移（像素）").optional(), "scale": z.number().gte(0).describe("缩放值").optional(), "rotate": z.number().describe("旋转角度（度）").optional() }).strict().describe("动画起始值").optional(), "to": z.object({ "opacity": z.number().gte(0).lte(1).optional(), "x": z.number().describe("X 坐标偏移（像素）").optional(), "y": z.number().describe("Y 坐标偏移（像素）").optional(), "scale": z.number().gte(0).describe("缩放值").optional(), "rotate": z.number().describe("旋转角度（度）").optional() }).strict().describe("动画结束值").optional(), "interpolate": z.object({ "input_range": z.array(z.number()).min(2).describe("输入范围（帧数组）").optional(), "output_range": z.array(z.number()).min(2).describe("输出范围（数值数组）").optional(), "extrapolate_left": z.enum(["clamp","extend","identity"]).describe("超出范围时左侧的外推方式").default("clamp"), "extrapolate_right": z.enum(["clamp","extend","identity"]).describe("超出范围时右侧的外推方式").default("clamp") }).strict().describe("Remotion interpolate 函数的详细配置").optional(), "loop": z.object({ "enabled": z.boolean().describe("是否启用循环").default(false), "count": z.number().int().gte(0).describe("循环次数（0 表示无限循环）").default(0), "reverse": z.boolean().describe("是否使用往返循环（前进→后退）").default(false) }).strict().describe("循环设置（可选）").optional() }).strict().describe("动画配置的 schema，定义转场、缓动和弹簧物理参数。")

/**
 * Inferred TypeScript type from Zod schema
 */
export type Animation = z.infer<typeof AnimationSchema>;

/**
 * Schema metadata
 */
export const AnimationMeta = {
  version: '1.0.0',
  title: 'Animation Schema',
  description: '动画配置的 schema，定义转场、缓动和弹簧物理参数。',
} as const;
