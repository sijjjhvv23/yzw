# CLAUDE.md

## 本地新闻制作与一键发布工具

`tools/news-editor.html` 为本地无依赖编辑器，支持项目文件夹读取、段落/小标题/图片区块排序、图片注释、原版详情模板预览、完整 JSON 草稿与发布 ZIP 导出。使用流程见 `docs/news-editor.md`。新源稿保存为 `docs/news<ID>-editor.json`，人工流程仍可保留 Markdown。新闻数据保留内联兜底（兼顾 `news-editor.html` 离线工作台），线上同时支持通过 MC 管理后台 `mc-admin.html` 在线创建/编辑并直推 `data/mc-news.json`。维护检查：`node tools/test-news-editor.cjs`。修改新闻模板时必须验证编辑器兼容性。列表与详情文本必须通过 `escapeHTML` 渲染，避免纯文字被当作 HTML。工具不加入公开导航。本地修改网页后可双击 `tools/publish.cmd`（调用 `tools/publish.ps1`）一键安全发布到 GitHub Pages，自动通过 `git pull --rebase` 保留线上 `data/pubg-data.json` 与 `data/mc-news.json` 最新数据。

## Project

YzwCraft 基岩版生存服务器宣传主页。纯静态 HTML，CSS/JS 全部内联，无框架无构建工具。浏览器直接打开 `.html` 文件预览。

## Architecture

**页面类型**：大主页（`index.html`，MC/PUBG 分区入口）+ 单屏主页（`mc.html` 与 `pubg.html`，`overflow:hidden`，全屏 Hero）+ 可滚动内容页（`max-width:1200px`，侧边栏+主内容，含 `pubg-score.html` 得分统计页）。

**导航**：MC 区 8 项（主站·首页·新闻·介绍·地图室·历史·图册·常见问题，其中“主站”返回 `index.html`，“首页”指向 `mc.html`）并在顶栏右上角提供 `mc-admin.html` 新闻管理后台入口；PUBG 区 7 项（主站·首页·得分·规则·图册·蓝洞定律·日志，其中“首页”指向 `pubg.html`、“得分”指向 `pubg-score.html`）并在顶栏右上角提供 `pubg-admin.html` 管理后台入口，每个 HTML 各自独立维护。新增页面需同步修改同区所有文件中 `.nav-links` 的 `href` 和 `class="active"`。MC 新闻后台统一读写 `data/mc-news.json`，PUBG 后台统一读写 `data/pubg-data.json`。

"介绍"有桌面端悬停下拉菜单（6 子项），移动端隐藏（`display:none!important`）。响应式：768px（主页）/ 900px（FAQ）切换汉堡菜单。

## Design System

| 变量 | 值 |
|------|-----|
| `--bg-dark` | `#1a1a2e` |
| `--bg-nav` | `rgba(15,15,30,0.95)` |
| `--bg-card` | `#16213e` |
| `--accent` | `#4ecca3` |
| `--accent-hover` | `#3db88e` |
| `--text` | `#e0e0e0` |
| `--text-muted` | `#a0a0b8` |
| `--border` | `rgba(255,255,255,0.08)` |

背景：32px 网格纹理 + 鼠标跟随绿色网格光晕层（`grid-glow`，CSS `mask-image` 实现）。所有页面共享以上变量，手动保持同步。

**按钮**：小面积按钮纯文字+下划线，无背景/边框。默认 `--text-muted`，悬停 `#fff` + `--accent` 下划线。

## Content Rules

1. 禁止 emoji
2. 所有文字用"示例文本"等占位符，禁止编造真实内容
3. 图片链到 `images/` 目录，CSS 双层背景以渐变兜底：
   ```css
   background-image: url(images/...), linear-gradient(...);
   ```
