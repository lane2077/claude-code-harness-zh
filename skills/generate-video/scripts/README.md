# Scripts Directory

用于自动生成和验证 JSON Schema 的脚本集合。

## Available Scripts

### generate-schemas.js

从 JSON Schema 自动生成 Zod Schema。

**Usage:**
```bash
npm run generate:schemas
```

**Input:**
- `schemas/*.schema.json` - JSON Schema 文件

**Output:**
- `src/schemas/*.ts` - Zod Schema 定义
- `src/schemas/index.ts` - barrel export

**Example:**
```bash
# Generate all schemas
node scripts/generate-schemas.js

# Or via npm script (recommended)
npm run generate:schemas
```

**Dependencies:**
- `json-schema-to-zod` - JSON Schema → Zod 转换
- `zod` - Runtime validation

---

## Setup

### Install Dependencies

安装生成 schema 所需的依赖：

```bash
npm install --save-dev json-schema-to-zod
npm install zod
```

### Add npm Script

在 `package.json` 中加入以下配置：

```json
{
  "scripts": {
    "generate:schemas": "node scripts/generate-schemas.js"
  }
}
```

### Pre-commit Hook (Optional)

在 schema 变更时自动生成：

```bash
# .husky/pre-commit
npm run generate:schemas
git add src/schemas/
```

---

## Schema Development Workflow

1. **创建 Schema**: 编写 `schemas/*.schema.json`
2. **执行生成**: `npm run generate:schemas`
3. **确认类型推导**: 在 `src/schemas/*.ts` 中确认 TypeScript 类型
4. **验证**: 使用生成后的 Zod Schema 进行校验

### Example

```typescript
// src/example.ts
import { AssetManifestSchema, type AssetManifest } from './schemas';

// Runtime validation
const data: unknown = { /* ... */ };
const result = AssetManifestSchema.safeParse(data);

if (result.success) {
  const manifest: AssetManifest = result.data;
  console.log('Valid manifest:', manifest);
} else {
  console.error('Validation errors:', result.error.errors);
}
```

---

## Schema Versioning

### 版本格式

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "version": "1.0.0",
  "title": "SchemaName",
  ...
}
```

### Breaking Changes

以下变更需要提升 major 版本：
- 增加 Required 字段
- 删除字段
- 修改字段类型

以下变更可以只提升 minor 版本：
- 增加 Optional 字段
- 增加 Enum 值
- 修改 Description

---

## Troubleshooting

### Schema Generation Errors

**Error**: `Cannot find module 'json-schema-to-zod'`
```bash
npm install --save-dev json-schema-to-zod
```

**Error**: `No .schema.json files found`
- 确认 `schemas/` 目录下是否存在 `*.schema.json` 文件

**Error**: `Invalid JSON`
- 检查 JSON Schema 的语法错误
- 用 [JSONLint](https://jsonlint.com/) 验证

### Zod Schema Issues

**Type inference not working**
```typescript
// ❌ Bad
const schema = AssetManifestSchema;

// ✅ Good
import { type AssetManifest } from './schemas';
const manifest: AssetManifest = { /* ... */ };
```

---

## Validation Scripts (Phase 2)

### validate-scene.js

对单个场景 JSON 按 `scene.schema.json` 进行校验。

**Usage:**
```bash
node scripts/validate-scene.js <scene-file.json>
```

**Example:**
```bash
node scripts/validate-scene.js schemas/examples/scene-example.json
```

**Output:**
```json
{
  "valid": true,
  "errors": []
}
```

**Exit Codes:**
- `0` - Validation successful
- `1` - Validation failed (schema errors)
- `2` - File not found or invalid JSON

---

### validate-scenario.js

对场景脚本 JSON 按 `scenario.schema.json` 进行校验。
同时执行语义检查：
- Section ID 的唯一性
- Section 顺序是否正确
- Duration 是否合理

**Usage:**
```bash
node scripts/validate-scenario.js <scenario-file.json>
```

**Example:**
```bash
node scripts/validate-scenario.js schemas/examples/scenario-example.json
```

**Semantic Checks:**
- ✅ Section ID uniqueness
- ✅ Section order sequence (0, 1, 2, ...)
- ✅ Duration estimates (negative, excessive values)

**Exit Codes:**
- `0` - Validation successful
- `1` - Validation failed (schema or semantic errors)
- `2` - File not found or invalid JSON

---

### validate-video.js

对完整视频脚本 JSON 做 E2E 校验。
Critical 错误会中止流程，Warning 只记录日志后继续。

**Usage:**
```bash
node scripts/validate-video.js <video-script-file.json>
```

**Example:**
```bash
node scripts/validate-video.js schemas/examples/video-script-example.json
```

**E2E Validation Checks:**
- ✅ Scene ID uniqueness (across all scenes)
- ✅ Scene order sequence (within each section)
- ✅ Total duration calculation
- ⚠️ Asset file existence
- ⚠️ Audio sync validation
- ⚠️ Resolution/aspect ratio

**Severity Levels:**
| Level | Behavior | Examples |
|-------|----------|----------|
| **Critical** | Stops validation, exit code 1 | Duplicate IDs, invalid schema |
| **Warning** | Logs warning, continues | Missing assets, unusual aspect ratio |

**Output:**
```json
{
  "valid": true,
  "errors": [],
  "warnings": [
    {
      "severity": "warning",
      "path": "/scenes/0/assets/0/source",
      "message": "Asset not found: \"assets/intro.png\"",
      "keyword": "asset-missing"
    }
  ]
}
```

---

## Asset Loading

支持读取资产（背景、音效、字体、图片），并允许用户覆写。

---

## Planned Scripts

后续计划追加的脚本：
- `merge-scenes.js` - 合并场景 JSON
- `optimize-assets.js` - 优化资产
- `generate-thumbnails.js` - 自动生成缩略图
- `render-video.js` - 渲染视频（Phase 8）

**Exit Codes:**
- `0` - Validation successful (warnings are ok)
- `1` - Validation failed (critical errors)
- `2` - File not found or invalid JSON

---

## Asset Management (Phase 7)

### load-assets.js

支持读取资产（背景、音效、字体、图片），并允许用户覆写。

**Priority System:**
1. 用户资产：`~/.harness/video/assets/`
2. 技能默认资产：`skills/generate-video/assets/`
3. 内建默认值：硬编码回退

**Usage:**
```bash
# 加载背景配置
node scripts/load-assets.js backgrounds

# 加载音效配置
node scripts/load-assets.js sounds

# 显示资产搜索路径
node scripts/load-assets.js paths

# 初始化用户资产目录
node scripts/load-assets.js init

# 测试全部加载函数
node scripts/load-assets.js test
```

**Programmatic Usage:**
```javascript
const { loadBackgrounds, loadSounds, loadAssetFile } = require('./scripts/load-assets.js');

// 加载配置
const backgrounds = loadBackgrounds();
// → { version: "1.0.0", backgrounds: [...] }

const sounds = loadSounds();
// → { version: "1.0.0", sounds: [...] }

// 加载特定资产文件
const assetPath = loadAssetFile('sounds', 'impact.mp3');
// → "/path/to/impact.mp3" or null
```

**Functions:**
- `loadBackgrounds()` - Load background configurations
- `loadSounds()` - Load sound effect configurations
- `loadAssetFile(category, filename)` - Load specific asset file
- `updateManifest(manifestPath, assets)` - Update asset manifest
- `getAssetPaths()` - Get asset search paths (debug)
- `initUserAssetDir()` - Initialize `~/.harness/video/assets/`

**Asset Types:**
- **backgrounds** - 5 types: neutral, highlight, dramatic, tech, warm
- **sounds** - 4 types: impact, pop, transition, subtle
- **fonts** - Custom font files (TTF, OTF, WOFF)
- **images** - Custom images (PNG, JPG, SVG, WebP)

**Customization:**
See [references/asset-customization.md](../references/asset-customization.md) for detailed customization guide.

**Test:**
```bash
npm test -- asset-loader.test.js
```

---

## Future Scripts (Phase 3+)

后续计划追加的脚本：

- `merge-scenes.js` - 合并场景 JSON
- `optimize-assets.js` - 优化资产
- `generate-thumbnails.js` - 自动生成缩略图
- `render-video.js` - 视频渲染（Phase 8）

---

## References

- [JSON Schema](https://json-schema.org/)
- [Zod Documentation](https://zod.dev/)
- [json-schema-to-zod](https://github.com/StefanTerdell/json-schema-to-zod)
- [Asset Customization Guide](../references/asset-customization.md)
