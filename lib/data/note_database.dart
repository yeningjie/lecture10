import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'note.dart';

/// 数据层：sqflite 建库建表 + 备忘录 CRUD + LIKE 条件查询 + JSON 导出。
class NoteDatabase {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'notes.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE notes(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  body TEXT,
  pinned INT DEFAULT 0,
  updatedAt TEXT
)
''');
        final now = DateTime.now();
        await db.insert('notes', {
          'title': 'Flutter 学习计划',
          'body': '完成阶段作业三：动画调试、本地存储、网络请求三课，并整理报告。',
          'pinned': 1,
          'updatedAt': now.toIso8601String(),
        });
        await db.insert('notes', {
          'title': '购物清单',
          'body': '牛奶、面包、水果；顺路取快递。',
          'pinned': 0,
          'updatedAt': now.subtract(const Duration(days: 1)).toIso8601String(),
        });
        await db.insert('notes', {
          'title': '读书笔记：状态管理',
          'body': '状态提升适合浅层共享，Provider 适合跨页共享；watch 订阅、read 只读。',
          'pinned': 0,
          'updatedAt': now.subtract(const Duration(days: 2)).toIso8601String(),
        });
      },
    );
    return _db!;
  }

  static Future<List<Note>> query({String keyword = ''}) async {
    final db = await database;
    final kw = keyword.trim();
    final rows = kw.isEmpty
        ? await db.query('notes', orderBy: 'pinned DESC, updatedAt DESC')
        : await db.query(
            'notes',
            where: 'title LIKE ? OR body LIKE ?',
            whereArgs: ['%$kw%', '%$kw%'],
            orderBy: 'pinned DESC, updatedAt DESC',
          );
    return rows.map(Note.fromMap).toList();
  }

  static Future<int> insert(Note note) async {
    final db = await database;
    return db.insert('notes', note.toMap()..remove('id'));
  }

  static Future<void> update(Note note) async {
    final db = await database;
    await db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  static Future<void> delete(int id) async {
    final db = await database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  static Future<String> databasePath() async {
    return p.join(await getDatabasesPath(), 'notes.db');
  }

  /// 把全部备忘录写到应用文档目录，演示“文件整体读写”与数据库同台。
  static Future<String> exportJson() async {
    final notes = await query();
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'notes_export.json'));
    final json = const JsonEncoder.withIndent('  ')
        .convert([for (final note in notes) note.toJson()]);
    await file.writeAsString(json);
    return file.path;
  }
}
