# AGENTS.md

本文件供 AI 编码代理阅读，包含项目全貌、约定、当前进度与待办。

@docs/how-to-add-news.md

## 项目

YzwCraft 基岩版生存服务器宣传主页。纯静态 HTML：CSS/JS 全部内联在每个 .html 内，无框架、无构建工具、无 npm。浏览器直接打开 .html 即可预览，无需本地服务器。

托管于 GitHub Pages（`sijjjhvv23/yzw`）。本地修改网页后可通过 `tools/publish.cmd`（调用 `tools/publish.ps1`）一键安全发布：脚本会自动保护线上后台提交的 `data/pubg-data.json`、`data/mc-news.json`、`data/mc-history.json` 与 `data/mc-wiki.json`（先丢弃本地对已跟踪 JSON 的误改并执行 `git pull --rebase` 再推送，绝不使用 `--force`）。

## 文件清单与状态

| 文件 | 状态 | 说明 |
|------|------|------|
| index.html | 完成 | 大主页（分区入口）：包含 MC 区（mc.html）与 PUBG 区（pubg.html）选择按钮 |
| mc.html | 完成 | MC 区单屏主页（原 index.html），html/body overflow:hidden，全屏 Hero |
| pubg.html | 完成 | PUBG 区单屏主页（仿照 mc.html，全屏 Hero，大标题“欢迎来到 YzwPUBG”） |
| pubg-score.html | 完成 | PUBG 区得分统计页（顶部剩余总计得分 + 左侧年月日时间线“得分记录”，支持经典积分记录/自定义得分/积分清算三种机制） |
| pubg-rules.html | 完成 | PUBG 区积分规则页（经典积分规则 + 职业挑战赛规则） |
| pubg-gallery.html | 完成 | PUBG 区实用图册页（仿照 map.html，收录艾伦格/泰戈/维寒迪特殊物资点分布图） |
| pubg-laws.html | 完成 | PUBG 区“蓝洞定律”页面（收录玩家总结的 4 条搞笑游戏定律） |
| pubg-log.html | 完成 | PUBG 区“日志”页面（纵向纯文字卡片，读取 data/pubg-data.json，支持详情弹窗） |
| pubg-admin.html | 完成 | PUBG 区独立管理后台（PUBG 各页顶栏右上角提供入口）：管理员密码登录，统一编辑得分/日志/蓝洞定律/规则，支持 GitHub API 在线直推与 JSON 导入导出 |
| data/pubg-data.json | 数据 | PUBG 区统一数据源（得分、日志、蓝洞定律、规则），供四个 PUBG 前台页面实时读取 |
| news.html | 完成 | 新闻列表，内联 NEWS_LIST 兜底并自动读取 `data/mc-news.json` |
| news-detail.html | 完成 | 新闻详情，内联 NEWS_DATA 兜底并自动读取 `data/mc-news.json` |
| mc-admin.html | 完成 | MC 区统一管理后台（MC 各页顶栏右上角提供入口）：管理员密码登录，支持“新闻管理”“历史编年史”与“百科管理”三标签页，覆盖新闻排版、历史节点/时期/附录图与维基百科词条（Infobox/多模态正文/内链/参考资料）增删改、自动图片压缩、原版实时预览、GitHub API 在线直推与 JSON 导入导出 |
| data/mc-news.json | 数据 | MC 区新闻统一数据源，供 news.html 与 news-detail.html 实时读取 |
| data/mc-history.json | 数据 | MC 区历史编年史统一数据源（2023.08 — 2026.12 共 4 阶段 242 节点），供 history.html 实时读取 |
| data/mc-wiki.json | 数据 | MC 区服务器百科统一数据源（6 大分类与维基词条库），供 wiki.html 实时读取 |
| wiki.html | 完成 | MC 服务器维基百科（原“介绍”栏目升级）：6 大分类入口、实时词条检索、Wikipedia 风格左侧粘性目录与右侧悬浮 Infobox、表格/引用/插图灯箱与 `[[词条名]]` 交叉内链（未创建词条自动标红并直通后台创建） |
| intro.html | 跳转 | 历史兼容跳转页：访问旧链接 `intro.html` 自动重定向至 `wiki.html` |
| map.html | 完成 | 地图室：实时地图区块 + 3 张导览图，各带"下载原图"按钮 |
| faq.html | 完成 | 分类手风琴 FAQ（.faq-category > .faq-item，点击展开） |
| history.html | 完成 | MC 历史编年史（2023.08 — 2026.12），内联 ERAS/HISTORY_ENTRIES 兜底并自动读取 `data/mc-history.json`：4 时期总览切换 + 精选大事/完整年表/史料图集三视角 + 穿透搜索 + 桌面端左侧年月目录 + 28 张史料灯箱 |
| gallery.html | 占位符 | 仅"此页面尚未完成"，待建 |
| docs/how-to-add-news.md | 文档 | 添加新闻的标准流程，已在上方导入 |
| docs/news1.md ~ news6.md | 源稿 | 已发布新闻的原始 markdown |
| tools/publish.cmd / .ps1 | 工具 | 一键安全发布脚本（保护 GitHub 上的在线 `data/pubg-data.json`、`data/mc-news.json`、`data/mc-history.json` 与 `data/mc-wiki.json` 不被本地覆盖） |
| tools/sync-history.cmd / .ps1 | 工具 | 一键从线上服务器（GitHub 远端优先、HTTPS 兜底）拉取最新 `data/mc-history.json` 及缺失史料图到本地（含本地改动备份保护，可选 `-SyncHtml` 同步 `history.html` 内联数据） |
| images/ | 资源 | icons/ intro/ maps/ news/ history/ wiki/ pubg/ 子目录 |

**旧死链已清零**：原 `intro-*.html` 六个未创建死链已统一替换为 `wiki.html?cat=industry`、`wiki.html?cat=build`、`wiki.html?cat=transport`、`wiki.html?cat=region`、`wiki.html?cat=plugin`、`wiki.html?cat=culture`。

## 页面类型

- 大主页：index.html，MC 区与 PUBG 区双分区选择入口，无 MC 顶部导航栏。
- MC 单屏主页：mc.html，overflow:hidden 全屏 Hero。
- 内容页：max-width:1200px，侧边栏 + 主内容（news / faq / map）。
- 占位页：gallery.html 目前是 .placeholder 结构。建正式页时以 faq.html 为骨架参考（导航 + grid-glow + 内容 + 汉堡菜单脚本）。

## 导航

MC 区 8 个主项：主站（返回 index.html）·首页（mc.html）·新闻·百科·地图室·历史·图册·常见问题，并在 MC 各页顶栏右上角提供 `.nav-admin` 管理后台入口（指向 `mc-admin.html`）。每个 HTML 各自内联一份完整导航（没有共享组件）。**新增页面时必须同步修改所有文件中 .nav-links 的 href 和 class="active"**。

"百科"在桌面端有悬停下拉菜单（6 子分类：`wiki.html?cat=industry` 等），移动端隐藏（dropdown-menu 设 display:none!important）。

响应式断点：主页 768px、FAQ 900px 以下切换汉堡菜单（.hamburger 按钮切换 .nav-links.open）。

## 设计系统

所有页面共享同一组 CSS 变量，定义在各页 :root 中。无构建工具，改动必须**逐文件手动同步**：

| 变量 | 值 |
|------|-----|
| --bg-dark | #1a1a2e |
| --bg-nav | rgba(15,15,30,0.95) |
| --bg-card | #16213e |
| --accent | #4ecca3 |
| --accent-hover | #3db88e |
| --text | #e0e0e0 |
| --text-muted | #a0a0b8 |
| --border | rgba(255,255,255,0.08) |

背景：body 上 32px 网格纹理；每页放一个 .grid-glow 元素实现鼠标跟随绿色网格光晕（CSS mask-image + --mouse-x/--mouse-y 变量，由 JS mousemove 更新）。内容容器必须 position:relative; z-index:1，否则光晕会盖在图片上。

按钮：小面积按钮为纯文字 + 下划线，无背景无边框；默认 --text-muted，悬停 #fff + --accent 下划线。

新闻类型徽章：.type-maintenance / .type-event / .type-achievement 三个 CSS 类，图标在 images/icons/。

## 内容规则

1. 页面内容禁止 emoji。
2. 未提供真实素材时用"示例文本"等占位符，禁止编造真实内容。
3. 图片统一放 images/ 子目录；CSS 背景图必须用双层 background-image 以渐变兜底：`background-image: url(images/...), linear-gradient(...);`

## 新闻体系（高频任务）

新闻优先通过 MC 新闻管理后台（`mc-admin.html`）读写 `data/mc-news.json`：支持新增与编辑任意排版的新闻（日期、类型、作者、封面大图与详情页显示开关，以及 `p` 段落 / `h3` 小标题 / `img` 插图与图注的自由混排）。列表页 `news.html` 与详情页 `news-detail.html` 仍保留内联 `NEWS_LIST` / `NEWS_DATA` 作为首屏瞬时兜底，加载后会自动从 `data/mc-news.json` 同步最新新闻。列表按日期自动降序排列，前 2 条作为 feature 卡展示。

添加新闻的标准流程见 docs/how-to-add-news.md（若导入未生效请直接阅读该文件），要点：md 源稿存 docs/、图片存 images/news/、两处数据结构的 id 必须一致。

## 当前待办

1. 在 `mc-admin.html` 中持续扩充 `data/mc-wiki.json` 词条内容。
2. 将 gallery.html 从占位符建成正式页面。

## 工程约束与高频避坑

- **线上 JSON 保护**：禁止在做纯界面/代码修改时顺带改动本地 `data/pubg-data.json`、`data/mc-news.json`、`data/mc-history.json` 或 `data/mc-wiki.json`；若本次确实从本地修改了上述 JSON（如初始化/新增数据），须提醒用户运行 `tools/publish.cmd` 时在交互提示处输入 `K` 保留该 JSON 改动。
- **新闻安全与环境兼容**：列表与详情文本必须通过 `escapeHTML` 渲染，避免纯文字被当作 HTML；`news-detail.html` 异步拉取 `data/mc-news.json` 须守卫 `typeof fetch === 'function'` 与协议 `['http:', 'https:', 'file:']`，并为本地 `file://` 预览提供 GitHub Raw 图片回退监听（置于 `const NEWS_DATA` 之前）。
- **Windows PowerShell 5.1 规范**：包含中文的 `.ps1` 文件（如 `tools/publish.ps1`）必须带 UTF-8 BOM（`EF BB BF`）保存；检测 Git 跟踪状态避免在 `$ErrorActionPreference = 'Stop'` 下使用会输出 stderr 的 `--error-unmatch`；Node 多行内联脚本用 here-string 通过标准输入 `| node -` 执行。
- **UI 与图片性能护栏**：管理后台禁止在 `input` 事件中重渲染当前输入框 DOM（防止丢焦点）；宽表格用 `table-layout: auto` 配横向滚动容器；MC 顶栏 8 项导航在 `769px–960px` 须避让右上角 `.nav-admin`；卡片信息优先精简展示，不重复堆叠标签；非原图下载场景按展示尺寸封顶压缩图片（不透明截图优先转 `.jpg`），超大导览图保留原图作下载，页面内联轻量 `*-preview.jpg`。
- **线上后台推送冲突无损合并**：若线上后台直推导致 `tools/publish.cmd` 的 `git pull --rebase` 冲突中止，严禁 `--force` 或覆盖远端；须先用 `git diff <base>..origin/main -- data/<file>.json` 提取远端有效改动合入本地并同步对应前台内联 HTML，再于沙盒外执行 `git reset --mixed origin/main` 对齐基线（保留合并后工作区），校验通过后提示用户重跑 `tools/publish.cmd` 并输入 `K`。
- **批量审阅与选图交互**：向用户提交大批条目审阅或删改清单时，仅罗列拟改动项（分必删 / 建议整条删 / 建议删子句），禁止将上百条未改动条目全量刷屏；批量选图时先生成带编号的缩略图拼版供用户按编号勾选或剔除。
- **高密度长内容页设计**：面对上百条历史记录等长列表内容，避免堆叠整页高卡片；采用“顶层少而准的分期总览 + 默认精选/全量/图集切换 + 穿透搜索 + 左侧目录 + 去卡片化紧凑条目”的分层阅读结构。
- **内置浏览器本地核验约束**：内置 `browser` 子代理禁止访问 `file://` URL；进行本地页面视觉与交互核验时，须在沙盒外启动临时本地静态 HTTP 服务（如 `127.0.0.1:4173`），完成桌面与移动端检查后立即终止该临时服务。

## 验证方式

无自动化测试。浏览器直接打开对应 .html 检查：导航 active 高亮、悬停下拉菜单、移动端（<768px，FAQ <900px）汉堡菜单、新闻列表/详情渲染、地图图片、FAQ 展开收起、网格光晕不遮挡图片与文字。新增页面后逐一打开所有页面确认导航一致。

## 其他

- 文档用中文书写，遵循与页面相同的内容规则（禁 emoji）。
