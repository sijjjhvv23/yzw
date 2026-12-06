---
name: yzw-history-chronicle
description: >-
  Standard workflow for compiling, editing, pruning, segmenting, syncing, and
  verifying the YzwCraft MC history chronicle (data/mc-history.json,
  history.html, mc-admin.html, and images/history/), including privacy
  anonymization, numbered contact-sheet photo selection, screenshot cropping,
  and lossless recovery from online-admin Git rebase conflicts. Use when adding,
  pruning, re-segmenting, illustrating, or syncing MC history chronicle entries.
---

# YzwCraft MC 历史编年史维护流程

## 1. 隐私脱敏与命名统一

1. **严格禁止真实姓名**：公开编年史条目、图注、时期说明与文档中绝不出现玩家现实姓名，统一使用代称（如 `lxy`、`xyb`、`1c39f49769`、`icu`、`fbw`、`fish`、`jizai`、`丰豪`、`老郝`、`Dream`、`xr`、`gudman`）。
2. **统一历史别名与地名**：
   - 玩家称呼：`瓜哥` -> `icu`、`海蜇` -> `xyb`。
   - 地名与工程名：`西岗新城` -> `西港新城`、`农业中枢` -> `农耕控制枢纽`、`古曼寺` -> `古漫寺`、`潘多拉区` -> `潘多拉城`、`微软广场（市集广场）`。

## 2. 收录口径与批量审阅规范

1. **主生存服边界**：仅收录主生存服相关历史，排除跑酷、起床战争、速通等小游戏或非主服活动；成员入群与退群事件均收录。
2. **保留开工与竣工双节点**：同一工程同时有开工与竣工记录时均予保留，不以“重复”为由删减；精简清理聚焦于无实质建设的日常闲聊、零散小修、个人逛图、反复改公告等噪音。
3. **不收录考证过程**：切勿把“事后翻查聊天记录考证某事日期”本身写成一条编年史事件。
4. **差异化审阅清单**：向用户提交大批条目审阅或删改建议时，只罗列拟改动项（分“必删 / 建议整条删 / 建议删子句”并保留序号），不要把未改动条目全量刷屏；待用户按序号确认后再改数据。

## 3. 史料选图、窗口裁剪与视觉复核

1. **编号拼版选图**：候选历史图较多时，先按时期生成带编号（如 `P01`、`P02`）的缩略图拼版交给用户按编号剔除或点选。
2. **精准去边与压缩**：
   - 从聊天记录导出的窗口截图，先检测像素边界精准裁去 Windows 标题栏与 Win11 任务栏，避免残留桌面界面。
   - 按 `yzw-news-and-media` 的 `.NET System.Drawing` 防锁死规范重编码为 `.jpg`：普通史料图宽封顶 `1472px`（JPEG 质量 `82`），文字或线路密集的地图/交通图宽封顶 `1600px`（JPEG 质量 `84`），存放于 `images/history/`。
3. **轻量视觉复核**：处理完 3 张以上图片后，委派 `flash` 模型只读子代理批量检查裁剪干净度、清晰度与图意匹配，仅返回文本结论，避免将大量图片读入主会话导致上下文与响应变慢。

## 4. 三处数据确定性同步与验证

修改编年史时期划分、条目或配图后，按顺序同步三处并校验：

1. **唯一数据源先行**：更新 `data/mc-history.json`（确认 `eras` 顺序、`era` ID 引用、`date` 格式及 `images` 路径均合法）。
2. **脚本注入前台兜底**：使用 `here-string | node -` 读取 `data/mc-history.json` 并自动回写 `history.html` 中的内联 `ERAS` 与 `HISTORY_ENTRIES`，避免手动粘贴失步。
3. **同步后台默认配置**：若新增、重命名或调整时期划分，同步更新 `mc-admin.html` 的 `DEFAULT_ERAS` 及默认回退时期 ID（当前最新期为 `era-4`）。
4. **必做验证链**：
   - 数据一致性校验：用 `here-string | node -` 检查 JSON 可解析、无孤立引用图片、各时期计数准确、全文件无 emoji 且无现实姓名。
   - 脚本沙箱校验：用 Node `vm` 运行 `history.html` 与 `mc-admin.html` 内联脚本（补齐 `querySelector` / `querySelectorAll` / `structuredClone` / `sessionStorage` stub），验证筛选、搜索、灯箱及后台校验函数无运行时异常。
   - 浏览器实测（页面结构或样式改动时）：在沙盒外起临时本地静态 HTTP 服务（如 `127.0.0.1:4173`）供 `browser` 子代理核验桌面与移动端视图，核验完毕立即关闭临时服务。

## 5. 线上后台推送冲突无损修复清单

当线上管理后台已向 `origin/main` 提交新记录，导致本地运行 `tools/publish.cmd` 时 `git pull --rebase` 冲突中止：

1. 严禁使用 `git push --force` 或盲目覆盖远端 JSON。
2. 执行 `git fetch origin`，用 `git log --oneline <base>..origin/main` 与 `git diff <base>..origin/main -- data/mc-history.json` 查清远端新增或修改的真实线上条目。
3. 将远端有效条目合入本地 `data/mc-history.json`，并重新运行脚本同步 `history.html` 内联兜底数据。
4. 在沙盒外执行 `git reset --mixed origin/main`（将 HEAD 与暂存区对齐远端，同时完整保留已合并的工作区文件）。
5. 复跑第 4 节校验链，确认未误改 `data/mc-news.json` 与 `data/pubg-data.json` 后，提示用户重新运行 `tools/publish.cmd` 并在提示处输入 `K` 保留合并后的 `data/mc-history.json`。
