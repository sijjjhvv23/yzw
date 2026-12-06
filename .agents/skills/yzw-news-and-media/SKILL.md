---
name: yzw-news-and-media
description: >-
  Standard workflow for publishing YzwCraft MC news (including multi-option cover
  image generation, text verification, 4-target sync, and rendering checks)
  and optimizing static website images for fast loading. Use when adding/editing
  MC news, generating replacement news covers, or resizing/compressing images in
  this repository.
---

# YzwCraft 新闻发布与图片优化流程

## 1. 新闻封面与视觉方案流程

当需要为新闻生成或替换封面图时：

1. **对齐全站风格**：先审视 `images/news/` 现有封面的 16:9 构图、光线与深色背景（`#1a1a2e` / `#4ecca3` / `#f0a500`）调性。
2. **多方案对比**：先生成 3 套差异化候选方案展示给用户选择，不要直接覆盖线上封面图。
3. **文字核验**：若方案中含 IP、端口或域名等文字，展示前及压缩后均需逐字核对确认无拼写错误、数字错误或压缩伪影。

## 2. 安全图片缩放与重编码（Windows `.NET System.Drawing`）

在不借助外部 CLI（如无 Python/ImageMagick/ffmpeg）时，使用 PowerShell + `.NET System.Drawing` 处理图片，必须遵循以下两项防护：

- **防文件锁死**：使用 `[System.IO.File]::ReadAllBytes` 读入 `MemoryStream` 解码，编码写入另一 `MemoryStream` 并 `Dispose()` 后再写盘。
- **防边缘黑边与质量保障**：缩放绘制时启用 `HighQualityBicubic`、`SmoothingMode.HighQuality`、`PixelOffsetMode.HighQuality`、`CompositingQuality.HighQuality`，并设置 `ImageAttributes.SetWrapMode(WrapMode.TileFlipXY)`；JPEG 质量建议封面/插图 `82–85`、地图预览 `85–88`。
- **分辨率与格式准则**：
  - 介绍卡背景（`images/intro/`）：宽封顶 `1120px`。
  - 新闻列表封面（仅列表用）：宽 `1200px`；正文插图及详情头图：宽封顶 `1472px`。确认无透明像素的 `.png` 截图转为 `.jpg`；保留透明通道图或低于 `20 KB` 的小图不强转。
  - 超高分导览图（`images/maps/`）：保留原图供“下载原图”，内联预览使用宽 `1744px` 的 `*-preview.jpg`，并给 `<img>` 补充 `width`、`height` 与 `decoding="async"`（非首屏加 `loading="lazy"`）。
  - 窗口截图预处理与批量复核：来自桌面窗口的截图须先检测边界裁去 Windows 标题栏与任务栏后再缩放；单次处理超过 2 张图片时，委派 `flash` 只读子代理做视觉复核并返回文本结论。

## 3. 新闻同步发布四联清单与验证

确认用户选定方案、作者及排版后，按以下顺序同步：

1. 将封面压缩保存至 `images/news/title-<id>.jpg`（若替换旧格式则清理不再引用的旧文件）。
2. 新建或更新源稿 `docs/news<id>.md`（禁 emoji，正文纯文本不要出现未转义直引号干扰编辑器校验）。
3. 同步更新三处数据（保持 `id`、日期、作者、标题、`showCoverInDetail` 与 `content` 一致）：
   - `news.html` 的 `NEWS_LIST`
   - `news-detail.html` 的 `NEWS_DATA`
   - `data/mc-news.json` 的 `articles`
4. **必做校验**：
   - 用 `here-string | node -` 验证 `news.html` / `news-detail.html` 脚本语法、`data/mc-news.json` 解析、详情页渲染结果及全文件无 emoji，并确认未误改 `data/pubg-data.json`。
5. **发布提醒**：提示用户双击 `tools/publish.cmd` 时若脚本询问本地 `data/mc-news.json` 改动，输入 `K` 保留本次改动一并推送。
