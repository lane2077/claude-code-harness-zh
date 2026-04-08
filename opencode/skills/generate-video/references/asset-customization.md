# Asset Customization Guide

说明如何覆盖用户自定义素材（背景、音效、字体、图片），以及推荐做法。

---

## 概述

视频生成时会按以下优先级加载素材：

```
1. 用户素材（~/.harness/video/assets/）         ← 最高优先级
2. 技能默认素材（skills/generate-video/assets/） ← 回退来源
3. 内置默认值（硬编码）                            ← 最后手段
```

借助这套机制，你不需要改动技能本体，也能使用自己偏好的素材。

---

## 目录结构

### 用户素材目录

```
~/.harness/video/assets/
├── README.md                    # 使用说明（自动生成）
├── backgrounds/
│   ├── backgrounds.json         # 自定义背景定义
│   └── my-custom-bg.png         # 自定义背景图片（可选）
├── sounds/
│   ├── sounds.json              # 自定义音效定义
│   ├── impact.mp3               # 高强调音效
│   ├── pop.mp3                  # 中强调音效
│   ├── transition.mp3           # 转场音效
│   └── subtle.mp3               # 低强调音效
├── fonts/
│   ├── MyBrand-Bold.ttf
│   └── MyBrand-Regular.ttf
└── images/
    ├── logo.png
    └── icon.png
```

### 初始化

创建用户素材目录：

```bash
node scripts/load-assets.js init
```

或者手动创建：

```bash
mkdir -p ~/.harness/video/assets/{backgrounds,sounds,fonts,images}
```

---

## 自定义方法

### 1. 自定义背景

#### 步骤

1. **复制默认配置**:

```bash
cp skills/generate-video/assets/backgrounds/backgrounds.json \
   ~/.harness/video/assets/backgrounds/
```

2. **编辑配置**:

```json
{
  "version": "1.0.0",
  "backgrounds": [
    {
      "id": "my-brand",
      "name": "My Brand Background",
      "description": "Company brand colors",
      "type": "gradient",
      "colors": {
        "primary": "#1e3a8a",
        "secondary": "#3b82f6",
        "accent": "#60a5fa"
      },
      "gradient": {
        "type": "linear",
        "angle": 135,
        "stops": [
          { "color": "#1e3a8a", "position": 0 },
          { "color": "#3b82f6", "position": 50 },
          { "color": "#60a5fa", "position": 100 }
        ]
      },
      "usage": {
        "scenes": ["intro", "cta"],
        "recommended_for": "Brand-focused content"
      }
    }
  ]
}
```

3. **在视频生成中使用**:

```json
{
  "scene": {
    "background": "my-brand"
  }
}
```

#### 背景类型

| Type | Description | Fields |
|------|-------------|--------|
| `gradient` | 渐变背景 | `colors`, `gradient` |
| `pattern` | 图案背景（如网格） | `colors`, `gradient`, `pattern` |
| `solid` | 纯色背景 | `colors.primary` |
| `image` | 图片背景 | `file`（图片路径） |

#### 渐变类型

```json
// Linear gradient
"gradient": {
  "type": "linear",
  "angle": 135,
  "stops": [...]
}

// Radial gradient
"gradient": {
  "type": "radial",
  "stops": [...]
}
```

---

### 2. 自定义音效

#### 步骤

1. **复制默认配置**:

```bash
cp skills/generate-video/assets/sounds/sounds.json \
   ~/.harness/video/assets/sounds/
```

2. **放置音效文件**:

```bash
# 从 FreeSound 下载（推荐 CC0 许可证）
cp ~/Downloads/my-impact.mp3 ~/.harness/video/assets/sounds/impact.mp3
cp ~/Downloads/my-pop.mp3 ~/.harness/video/assets/sounds/pop.mp3
```

3. **编辑配置**:

```json
{
  "version": "1.0.0",
  "sounds": [
    {
      "id": "impact",
      "name": "Custom Impact",
      "type": "effect",
      "category": "emphasis",
      "emphasis_level": "high",
      "file": {
        "placeholder": "impact.mp3",
        "expected_duration": 0.5,
        "format": "mp3"
      },
      "volume": {
        "default": 0.7,
        "with_narration": 0.4,
        "with_bgm": 0.6
      }
    }
  ]
}
```

#### 推荐格式

| Format | Sample Rate | Bit Depth | Notes |
|--------|-------------|-----------|-------|
| MP3 | 44100 Hz | 16-bit | 推荐（兼容性高） |
| WAV | 44100 Hz | 16-bit | 高质量（文件较大） |
| OGG | 44100 Hz | - | 轻量（注意浏览器兼容性） |

#### 推荐音量

| Context | Volume Range | Notes |
|---------|--------------|-------|
| 有旁白 | 0.15 - 0.4 | 不干扰人声 |
| 有 BGM | 0.25 - 0.6 | 需要对 BGM 做 ducking |
| 无人声 | 0.3 - 1.0 | 可用全音量 |

---

### 3. 自定义字体

#### 步骤

1. **放置字体文件**:

```bash
cp ~/Downloads/MyFont-Bold.ttf ~/.harness/video/assets/fonts/
cp ~/Downloads/MyFont-Regular.ttf ~/.harness/video/assets/fonts/
```

2. **在场景配置中引用**:

```json
{
  "scene": {
    "text": {
      "content": "My Message",
      "font": {
        "family": "MyFont",
        "weight": "bold",
        "file": "~/.harness/video/assets/fonts/MyFont-Bold.ttf"
      }
    }
  }
}
```

#### 在 Remotion 中使用

```typescript
import { loadFont } from '@remotion/google-fonts/Inter';

// 加载自定义字体
const fontFamily = loadFont({
  src: '~/.harness/video/assets/fonts/MyFont-Bold.ttf',
  fontFamily: 'MyFont',
  fontWeight: 'bold',
});
```

#### 推荐格式

| Format | Web Safe | Notes |
|--------|----------|-------|
| TTF | ✅ Yes | 推荐（兼容性最好） |
| OTF | ✅ Yes | 可使用 OpenType 特性 |
| WOFF/WOFF2 | ✅ Yes | 针对 Web 优化（更轻量） |

---

### 4. 自定义图片

#### 步骤

1. **放置图片文件**:

```bash
cp ~/Downloads/logo.png ~/.harness/video/assets/images/
cp ~/Downloads/icon.png ~/.harness/video/assets/images/
```

2. **在场景配置中引用**:

```json
{
  "scene": {
    "image": {
      "src": "~/.harness/video/assets/images/logo.png",
      "width": 200,
      "height": 100
    }
  }
}
```

#### 推荐格式

| Format | Use Case | Notes |
|--------|----------|-------|
| PNG | Logo、图标 | 支持透明 |
| JPG | 照片、背景 | 压缩率高 |
| SVG | 矢量图形 | 放大后依然清晰 |
| WebP | 现代环境 | 轻量且高质量 |

#### 尺寸建议

| Asset Type | Recommended Size | Max Size |
|------------|------------------|----------|
| Logo | 500x500 px | 1000x1000 px |
| Icon | 128x128 px | 512x512 px |
| Background | 1920x1080 px | 3840x2160 px |
| Screenshot | 1920x1080 px | 2560x1440 px |

---

## 优先级细节

### 加载顺序

`scripts/load-assets.js` 会按以下顺序查找素材：

```javascript
// 1. 用户素材
const userPath = '~/.harness/video/assets/{category}/{file}';
if (exists(userPath)) return userPath;

// 2. 技能默认素材
const skillPath = 'skills/generate-video/assets/{category}/{file}';
if (exists(skillPath)) return skillPath;

// 3. 内置默认值
return getBuiltInDefault();
```

### 部分覆盖

你可以只覆盖其中一部分素材：

```bash
# 只自定义背景（音效仍使用默认值）
cp my-backgrounds.json ~/.harness/video/assets/backgrounds/backgrounds.json
```

### 在 JSON 中做局部覆盖

```json
// ~/.harness/video/assets/backgrounds/backgrounds.json
{
  "version": "1.0.0",
  "backgrounds": [
    {
      "id": "my-brand",
      "name": "My Brand"
      // ... 自定义配置
    }
    // 省略 "neutral"、"highlight" 等条目 → 将从默认配置中补齐
  ]
}
```

**注意**: 如果存在同名 `id`，优先使用用户配置。

---

## 验证方式

### 测试命令

```bash
# 测试素材加载
node scripts/load-assets.js test

# 显示背景配置
node scripts/load-assets.js backgrounds

# 显示音效配置
node scripts/load-assets.js sounds

# 显示搜索路径
node scripts/load-assets.js paths
```

### 预期输出

```
🧪 Testing asset loader...

🎨 Loading backgrounds...
  ✅ Loaded user backgrounds from: ~/.harness/video/assets/backgrounds/backgrounds.json

🔊 Loading sounds...
  ✅ Loaded skill sounds from: skills/generate-video/assets/sounds/sounds.json

📂 Asset paths:
{
  "user": "~/.harness/video/assets",
  "skill": "skills/generate-video/assets"
}
```

---

## 故障排查

### 问题：素材没有被加载

**原因**: 文件路径写错了

**解决办法**:
```bash
# 检查路径
node scripts/load-assets.js paths

# 确认文件存在
ls -la ~/.harness/video/assets/backgrounds/
```

### 问题：JSON 解析错误

**原因**: JSON 格式不合法

**解决办法**:
```bash
# 检查 JSON 是否有效
cat ~/.harness/video/assets/backgrounds/backgrounds.json | jq .

# 查看错误信息
node scripts/load-assets.js test
```

### 问题：音效无法播放

**原因**: 文件格式不受支持

**解决办法**:
```bash
# 转换为 MP3
ffmpeg -i input.wav -codec:a libmp3lame -b:a 192k output.mp3

# 查看文件信息
ffprobe output.mp3
```

### 问题：字体无法显示

**原因**: 字体文件路径无法正确解析

**解决办法**:
```typescript
// 使用绝对路径
const fontPath = path.join(os.homedir(), '.harness/video/assets/fonts/MyFont.ttf');
```

---

## 最佳实践

### 1. 版本管理

如果你想把自定义素材纳入 Git 管理：

```bash
# 放在项目根目录
project-root/
├── .video-assets/
│   ├── backgrounds/
│   ├── sounds/
│   └── fonts/
└── .gitignore  # 排除 .harness/

# 创建符号链接
ln -s $(pwd)/.video-assets ~/.harness/video/assets
```

### 2. 团队共享

如果团队要共用一套素材：

```bash
# 共享仓库
git clone https://github.com/company/video-assets.git ~/.harness/video/assets
```

### 3. 按项目区分素材

如果每个项目需要不同的素材：

```bash
# 用环境变量切换
export VIDEO_ASSETS_DIR=/path/to/project-specific/assets

# 在 load-assets.js 中读取环境变量
const assetsDir = process.env.VIDEO_ASSETS_DIR || defaultPath;
```

### 4. 许可证管理

```
~/.harness/video/assets/
└── LICENSES.md    # 记录每个素材的许可证信息
```

```markdown
# Asset Licenses

## Sounds

- impact.mp3: CC0, from freesound.org/s/12345
- pop.mp3: CC BY 3.0, by Author Name

## Fonts

- MyFont-Bold.ttf: SIL Open Font License
```

---

## 示例集合

### 品牌色背景

```json
{
  "id": "brand-primary",
  "name": "Brand Primary",
  "type": "gradient",
  "colors": {
    "primary": "#your-brand-color",
    "secondary": "#your-secondary-color"
  },
  "gradient": {
    "type": "linear",
    "angle": 135,
    "stops": [
      { "color": "#your-brand-color", "position": 0 },
      { "color": "#your-secondary-color", "position": 100 }
    ]
  },
  "usage": {
    "scenes": ["intro", "outro", "cta"]
  }
}
```

### 自定义音效集

```json
{
  "id": "whoosh",
  "name": "Whoosh Transition",
  "type": "effect",
  "category": "transition",
  "file": {
    "placeholder": "whoosh.mp3",
    "expected_duration": 0.6
  },
  "volume": {
    "default": 0.5,
    "with_narration": 0.3
  },
  "timing": {
    "offset_before_visual": -0.1
  }
}
```

### 企业 Logo

```json
{
  "scene": {
    "image": {
      "src": "~/.harness/video/assets/images/company-logo.png",
      "width": 300,
      "height": 150,
      "position": "top-right"
    }
  }
}
```

---

## 参考

- **Asset Loader**: `scripts/load-assets.js`
- **Default Backgrounds**: `assets/backgrounds/backgrounds.json`
- **Default Sounds**: `assets/sounds/sounds.json`
- **BackgroundLayer Component**: `remotion/src/components/BackgroundLayer.tsx`
- **Plans.md**: Phase 7 - Asset Foundation

---

## 更新历史

- **2026-02-02**: 首版创建（Phase 7 实现）
