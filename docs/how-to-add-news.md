# 添加新闻流程

本地可视化制作入口：`tools/news-editor.html`，详细步骤见 [本地新闻编辑器](news-editor.md)。工具导出兼容现有数据结构的发布 ZIP；下文仍适用于人工添加新闻。

用户提供 `.md` 文件 + 图片，你负责解析、搬移文件并同步修改 `news.html` 和 `news-detail.html`。

---

## 用户输入规范

用户提供以下文件（通常放在根目录）：

| 文件 | 命名 | 说明 |
|------|------|------|
| 正文 markdown | 任意，如 `news2.md` | 结构化内容，格式见下 |
| 标题图片 | 任意，如 `title-2.jpeg` | 列表页卡片缩略图 + 详情页头图 |
| 内嵌图片 | 任意，如 `content-2.jpeg` | 正文中插入的图片，可能有多张 |

用户用自然语言说明每张内嵌图片的插入位置（如"在小标题 X 前插入"）。

### Markdown 格式

```markdown
###### 新闻标题

<新闻标题>

###### 新闻类型

<维护 / 活动 / 成就>

###### 新闻日期

YYYY年M月D日

###### 新闻作者

<作者名，多人用逗号分隔>

##### 新闻正文

<正文内容，Markdown 的 ### 子标题对应 h3>
```

---

## 操作步骤

### 1. 确定 ID 与搬移文件

- 在 `news.html` 中查看 `NEWS_LIST`，取最大 `id` + 1
- 移动所有文件到正确目录：

```
新闻正文 .md   → docs/
标题图片       → images/news/
内嵌图片       → images/news/
```

### 2. 更新 news.html

在 `NEWS_LIST` 数组**最前面**追加一条（排序自动处理，放在最前确保可读）：

```javascript
{ id: <新ID>, date: 'YYYY-MM-DD', title: '<标题>', type: '<type>', typeLabel: '<类型名>', titleImage: 'images/news/title-<ID>.png' }
```

type 映射：

| Markdown 中文字 | `type` 值 | `typeLabel` |
|----------------|-----------|-------------|
| 维护 | `maintenance` | 维护 |
| 活动 | `event` | 活动 |
| 成就 | `achievement` | 成就 |

### 3. 更新 news-detail.html

在 `NEWS_DATA` 对象中追加一条。正文内容 `content` 数组从 markdown 解析：

| Markdown | content tag |
|----------|-------------|
| `### xxx` 子标题 | `{ tag: 'h3', text: 'xxx' }` |
| 普通段落 | `{ tag: 'p', text: 'xxx' }` |
| 内嵌图片 | `{ tag: 'img', src: 'images/news/xxx.jpeg', caption: '照片注释' }` |

**注意**：内嵌图片不带标题时可省略 `caption` 字段，渲染代码会自动处理。

每条新闻须包含以下顶层字段：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | number | 新闻编号，与 NEWS_LIST 一致 |
| `title` | string | 新闻标题 |
| `date` | string | 日期，格式 `YYYY-MM-DD` |
| `type` | string | `maintenance` / `event` / `achievement` |
| `typeLabel` | string | 中文类型名 |
| `author` | string | 作者名，多人用逗号分隔，从 markdown `###### 新闻作者` 提取 |
| `titleImage` | string | 头图路径；不显示头图可省略此字段 |
| `content` | array | 正文 content 数组 |

### 4. 验证

- 用浏览器打开 `news.html`，确认：
  - 新卡片出现在列表最上方
  - 类型标签颜色正确
  - 卡片图片正常加载
- 点击进入新闻详情页，确认：
  - 头图正常加载
  - 正文标题/段落格式正确
  - 内嵌图片和注释显示正确
  - 正文中所有引号均为中文弯引号 `""`，无 ASCII 直引号 `"`
  - 网格光晕没有覆盖在图片上方

---

## 常见 BUG 速查

| 症状 | 原因 | 修复 |
|------|------|------|
| 网格光晕盖在图片上 | `.page-content` 缺 `z-index` | 确保 `.page-content { position: relative; z-index: 1; }` |
| 列表卡片显示"新闻图片"文字 | `buildCard` 仍用占位 `<div>` | 改为 `<img class="news-image" src="images/news/xxx.jpeg">` |
| 详情页白屏 | `NEWS_DATA` 中 `id` 与 `NEWS_LIST` 不一致 | 确保两处 id 相同 |
| 内嵌图片不显示 | 旧版渲染未支持 `img` tag | 确保 `news-detail.html` 的 content.map 中有 `block.tag === 'img'` 分支 |
| 图片路径 404 | 文件未移动到 `images/news/` | 用 `ls images/news/` 确认 |
| 引号显示为英文直引号 | markdown 或手动输入时误用 ASCII `"` (`U+0022`) | 全部替换为中文弯引号 `""` (`U+201C` / `U+201D`)；正文中引用、称谓、专有名词等均应使用中文引号 |

---

## 完整示例

用户提供 `news-a.md`、`title-a.jpeg`、`photo-a.jpeg`，并说"在小标题'进展汇总'前插入 photo-a.jpeg，注释为'施工现场照片'"。

**1. 读取 `news-a.md`：**
- 标题：新版主城广场竣工
- 类型：成就
- 日期：2026-08-01
- 作者：sijjjhvv
- 正文：两段 p + 小标题"进展汇总" + 一段 p

**2. 确定 ID** 为 2，搬移文件。

**3. 在 `news.html` 的 NEWS_LIST 追加：**
```javascript
{ id: 2, date: '2026-08-01', title: '新版主城广场竣工', type: 'achievement', typeLabel: '成就', titleImage: 'images/news/title-a.jpeg' }
```

**4. 在 `news-detail.html` 的 NEWS_DATA 追加：**
```javascript
2: {
    id: 2,
    title: '新版主城广场竣工',
    date: '2026-08-01',
    type: 'achievement',
    typeLabel: '成就',
    author: 'sijjjhvv',
    titleImage: 'images/news/title-a.jpeg',
    content: [
        { tag: 'p', text: '第一段正文...' },
        { tag: 'p', text: '第二段正文...' },
        { tag: 'img', src: 'images/news/photo-a.jpeg', caption: '施工现场照片' },
        { tag: 'h3', text: '进展汇总' },
        { tag: 'p', text: '汇总内容...' }
    ]
}
```
