# local_store（课堂作业10 · 本地存储）

第 12 周作业：主题记忆（SharedPreferences）、备忘录 CRUD（sqflite）、关键词 LIKE 查询、JSON 导出（文件读写）。
运行目标：Windows 桌面 release（sqflite 用 `sqflite_common_ffi` 适配桌面，API 仍是 sqflite 的 `openDatabase/query/insert/update/delete`）。

## 三种存储与选型

- 主题/开关 → SharedPreferences，键 `darkMode`；`main()` 启动时读取，`setBool` 落盘，重启后保持。
- 备忘录 → sqflite 数据库 `notes.db`，结构化记录与条件查询。
- 导出 → 应用文档目录 `notes_export.json`，整体读写。

```sql
CREATE TABLE notes(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT,
  pinned INT DEFAULT 0,
  updatedAt TEXT
)
```

```dart
// 关键词条件查询：title 或 body 命中
await db.query(
  'notes',
  where: 'title LIKE ? OR body LIKE ?',
  whereArgs: ['%$kw%', '%$kw%'],
  orderBy: 'pinned DESC, updatedAt DESC',
);
```

## 功能

- 列表：置顶优先、更新时间倒序；置顶/编辑/删除（确认弹层）。
- 搜索：输入即查（300ms 防抖），空结果有友好提示与“清空搜索”。
- 新建/编辑：标题必填、最多 30 字（复用第 8 课 Form 校验）。
- 导出：写 JSON 到文档目录并在弹窗中显示完整路径。
- “存储说明”弹窗：展示三种方式、DDL 与数据库文件路径。

## 验证

- `dart analyze lib`：`No issues found!`
- 截图：`list.png`、`search_hit.png`（LIKE 命中 1 条）、`search_empty.png`、`storage_info.png`（DDL/路径）、`editor.png`、`added.png`（置顶新记录）、`dark_theme.png`、`dark_restart.png`（重启仍是深色）、`export_dialog.png`（真实导出路径）。

## 遇到的问题

- Windows 任务栏会盖住右下角 FAB，自动化点击落到系统托盘；因此在 AppBar 增加“新建/保存”入口，FAB 仍保留。同为真实可用性问题。

## AI 使用标注

TraeCode（DeepSeek-V4.1-Flash）按指南十辅助生成数据层与页面，本人核对 API、在 Windows release 实测并截图；桌面适配（ffi 初始化）与 AppBar 入口调整由本人根据实测结果决定。
