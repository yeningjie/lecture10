import 'package:flutter/material.dart';

import '../data/note.dart';
import '../data/note_database.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.darkMode,
    required this.onToggleTheme,
  });

  final bool darkMode;
  final Future<void> Function() onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  List<Note> _notes = [];
  bool _loading = true;
  bool _searching = false;
  String _keyword = '';
  bool _searchPending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final notes = await NoteDatabase.query(keyword: _keyword);
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loading = false;
      _searchPending = false;
    });
  }

  void _onSearchChanged(String value) {
    setState(() => _searchPending = true);
    _keyword = value;
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (!mounted || _keyword != value) return;
      _load();
    });
  }

  Future<void> _openEditor([Note? note]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
    );
    if (changed == true) {
      await _load();
    }
  }

  Future<void> _togglePin(Note note) async {
    await NoteDatabase.update(
      Note(
        id: note.id,
        title: note.title,
        body: note.body,
        pinned: !note.pinned,
        updatedAt: DateTime.now(),
      ),
    );
    await _load();
  }

  Future<void> _delete(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除备忘录？'),
        content: Text('「${note.title}」删除后不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await NoteDatabase.delete(note.id);
      await _load();
    }
  }

  Future<void> _exportJson() async {
    final path = await NoteDatabase.exportJson();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('导出成功'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('全部备忘录已写入应用文档目录：'),
            const SizedBox(height: 8),
            SelectableText(path, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            const Text('只导出数据库中的记录，JSON 结构可直接用文本编辑器查看。'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  Future<void> _showStorageInfo() async {
    final dbPath = await NoteDatabase.databasePath();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('三种存储方式与选型'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('主题/开关 → SharedPreferences（键 darkMode）'),
              const SizedBox(height: 6),
              const Text('备忘录 → sqflite（结构化记录、条件查询）'),
              const SizedBox(height: 6),
              const Text('导出 → 应用文档目录 notes_export.json（整体读写）'),
              const SizedBox(height: 12),
              const Text('建表 DDL：'),
              const SizedBox(height: 4),
              const SelectableText(
                'CREATE TABLE notes(\n'
                '  id INTEGER PRIMARY KEY AUTOINCREMENT,\n'
                '  title TEXT NOT NULL,\n'
                '  body TEXT,\n'
                '  pinned INT DEFAULT 0,\n'
                '  updatedAt TEXT\n'
                ')',
                style: TextStyle(fontFamily: 'Consolas', fontSize: 12),
              ),
              const SizedBox(height: 12),
              const Text('数据库文件：'),
              SelectableText(dbPath, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('local_store · 备忘录'),
        actions: [
          IconButton(
            tooltip: '新建备忘录',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: '搜索',
            onPressed: () {
              setState(() {
                _searching = !_searching;
                if (!_searching) {
                  _searchController.clear();
                  _keyword = '';
                  _load();
                }
              });
            },
            icon: Icon(_searching ? Icons.search_off : Icons.search),
          ),
          IconButton(
            tooltip: '导出 JSON',
            onPressed: _exportJson,
            icon: const Icon(Icons.ios_share),
          ),
          IconButton(
            tooltip: '存储说明',
            onPressed: _showStorageInfo,
            icon: const Icon(Icons.info_outline),
          ),
          IconButton(
            tooltip: widget.darkMode ? '切换浅色' : '切换深色',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.darkMode ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _keyword.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                  hintText: '按关键词搜索标题/正文（LIKE 条件查询）',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Icon(Icons.storage, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _keyword.isEmpty
                        ? '共 ${_notes.length} 条 · 置顶优先，按更新时间倒序'
                        : '关键词「$_keyword」命中 ${_notes.length} 条'
                              '${_searchPending ? '（查询中…）' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildList(theme)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('新建备忘录'),
      ),
    );
  }

  Widget _buildList(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_notes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sticky_note_2_outlined,
              size: 56,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              _keyword.isEmpty
                  ? '还没有备忘录，点右下角「新建备忘录」。'
                  : '没有找到与「$_keyword」相关的备忘录。',
              style: theme.textTheme.titleMedium,
            ),
            if (_keyword.isNotEmpty) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
                icon: const Icon(Icons.clear),
                label: const Text('清空搜索'),
              ),
            ],
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: _notes.length,
      itemBuilder: (context, index) {
        final note = _notes[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ListTile(
            leading: Icon(
              note.pinned ? Icons.push_pin : Icons.sticky_note_2_outlined,
              color: note.pinned
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
            ),
            title: Text(note.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note.body.isNotEmpty)
                  Text(note.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  '更新于 ${_formatTime(note.updatedAt)}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
            isThreeLine: note.body.isNotEmpty,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: note.pinned ? '取消置顶' : '置顶',
                  onPressed: () => _togglePin(note),
                  icon: Icon(
                    note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                  ),
                ),
                IconButton(
                  tooltip: '编辑',
                  onPressed: () => _openEditor(note),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: '删除',
                  onPressed: () => _delete(note),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}';
  }
}

/// 新建 / 编辑备忘录：表单校验复用第 8 课的 Form + GlobalKey + validator。
class NoteEditorPage extends StatefulWidget {
  const NoteEditorPage({super.key, this.note});

  final Note? note;

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController = TextEditingController(
    text: widget.note?.title ?? '',
  );
  late final TextEditingController _bodyController = TextEditingController(
    text: widget.note?.body ?? '',
  );
  late bool _pinned = widget.note?.pinned ?? false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final note = Note(
      id: widget.note?.id ?? 0,
      title: _titleController.text.trim(),
      body: _bodyController.text.trim(),
      pinned: _pinned,
      updatedAt: DateTime.now(),
    );
    if (widget.note == null) {
      await NoteDatabase.insert(note);
    } else {
      await NoteDatabase.update(note);
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.note != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? '编辑备忘录' : '新建备忘录'),
        actions: [
          IconButton(
            tooltip: '保存',
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: '标题',
                  hintText: '必填，最多 30 字',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return '标题不能为空';
                  if (v.length > 30) return '标题最多 30 字';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyController,
                minLines: 6,
                maxLines: 10,
                decoration: const InputDecoration(
                  labelText: '正文',
                  hintText: '可空',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _pinned,
                onChanged: (value) => setState(() => _pinned = value),
                title: const Text('置顶'),
                subtitle: const Text('置顶记录在列表最前（ORDER BY pinned DESC）'),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text('保存到 sqflite'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
