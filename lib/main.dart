import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Windows / Linux 桌面用 FFI 实现，API 仍是 sqflite 的 openDatabase/query/insert...
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(LocalStoreApp(prefs: prefs));
}

class LocalStoreApp extends StatefulWidget {
  const LocalStoreApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  State<LocalStoreApp> createState() => _LocalStoreAppState();
}

class _LocalStoreAppState extends State<LocalStoreApp> {
  late bool _darkMode = widget.prefs.getBool('darkMode') ?? false;

  Future<void> _toggleTheme() async {
    setState(() => _darkMode = !_darkMode);
    // 键值对持久化：重启后 MaterialApp 读取同一个键恢复主题。
    await widget.prefs.setBool('darkMode', _darkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'local_store',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: HomePage(darkMode: _darkMode, onToggleTheme: _toggleTheme),
    );
  }
}
