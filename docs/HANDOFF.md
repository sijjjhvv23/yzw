# 项目交接记录

- 交接日期：2026-11-20
- 交接对象：Codex（或其他 AI 编码代理）
- 常驻说明文件：根目录 AGENTS.md（Codex 自动加载，含全部约定与待办）

## 这是什么项目

YzwCraft 基岩版生存服务器宣传主页。纯静态 HTML，无框架、无构建工具、无 npm，浏览器直接打开 .html 即可预览。所有 CSS/JS 内联在各 .html 文件中，页面间共享的样式（CSS 变量、导航、光晕）是手工复制的，没有组件化。

## 各页面当前状态

| 文件 | 状态 | 备注 |
|------|------|------|
| index.html | 完成 | 单屏主页，全屏 Hero，含"纯生存·基岩版·插件服"徽章 |
| news.html | 完成 | 数据驱动列表；NEWS_LIST 已收录 id 1~5 共 5 条新闻；按日期降序，前 2 条为 feature 卡 |
| news-detail.html | 完成 | 数据驱动详情；NEWS_DATA 已收录全部 5 条新闻正文 |
| intro.html | 完成 | 6 张卡片（工业/建筑/交通/区域/插件/文化），指向未创建的子页 |
| map.html | 完成 | 实时地图区块 + 3 张导览图（区域/工业/轨道交通）各带下载按钮 |
| faq.html | 完成 | 分类手风琴 |
| history.html | 占位符 | 待建 |
| gallery.html | 占位符 | 待建 |
| news-old.html | 废弃 | 旧版静态新闻页，保留仅供对比，勿修改 |

## 已定型的设计决策

1. 新闻改为数据驱动：news.html 的 NEWS_LIST + news-detail.html 的 NEWS_DATA，避免每发一条新闻都写整页 HTML。旧的静态实现保留为 news-old.html，已废弃。
2. 新闻列表按日期自动降序（NEWS_LIST.sort），前 2 条为 feature 卡。
3. 新闻详情正文用 content 数组渲染，支持 h3 / p / img（img 带可选 caption）三种 tag。
4. 设计 token 统一为 :root CSS 变量（见 AGENTS.md 变量表），但因无构建工具，需逐文件手动同步。
5. 网格光晕用 mask-image + CSS 变量实现，由 JS mousemove 更新 --mouse-x/--mouse-y。
6. 占位页统一 .placeholder 结构（"此页面尚未完成 / Coming Soon"）。
7. 内容规则：禁 emoji、占位文本、图片双层背景渐变兜底（详见 AGENTS.md）。

## 待办与建议优先级

| 优先级 | 事项 | 说明 |
|--------|------|------|
| P0 | 创建 6 个 intro-*.html 子页面 | 当前全站导航下拉菜单均指向死链；可复用 intro.html 卡片样式与 images/intro/ 现有 6 张图 |
| P1 | history.html、gallery.html 正式化 | 现为占位符，骨架可参考 faq.html |
| P2 | git init + 基线提交 | 当前无版本控制，任何误改无法回滚 |
| P3 | 清理 news-old.html | 确认无用后删除 |

## 资源清单

- images/icons/：新闻类型图标 3 个（type-achievement / type-event / type-maintenance）
- images/intro/：介绍卡片背景 6 张（build / culture / industry / plugin / region / transport）
- images/maps/：导览图 3 张（mid-1.1.png 区域、nind-v1.1.png 工业、metro-v4.4.jpg 轨道交通）
- images/news/：新闻标题图 title-*.{png,jpeg} 与内嵌图 content-*.{png,jpeg}
- docs/news1.md ~ news5.md：已发布的 5 条新闻源稿（对应新闻 id 1~5，均已录入 NEWS_LIST 与 NEWS_DATA）

## 已知风险

- 无版本控制：建议第一时间 git init。
- 样式漂移：CSS 变量与导航在每个文件重复，改一处容易漏改其余页面。
- 死链：intro-*.html 六个文件尚未创建。
- 新闻两处数据（NEWS_LIST 与 NEWS_DATA）id 必须一致，否则详情页白屏；其余常见 BUG 见 docs/how-to-add-news.md 的速查表。

## 交接文件说明

- AGENTS.md：Codex 自动加载的常驻说明（全部约定 + 当前待办）。
- CLAUDE.md：Claude Code 的等价说明，供 Claude 会话使用；与 AGENTS.md 内容需同步维护。
- docs/how-to-add-news.md：添加新闻的完整操作流程与常见 BUG 速查。
- .claude/settings.local.json：上一任（Claude Code）本机权限快照，与项目无关，无需移交、不要提交。
