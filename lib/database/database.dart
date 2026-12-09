import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static Database? _db;

  static Future<Database> get instance async {
    return _db ??= await _open();
  }

  static Future<Database> _open() async {
    final dbDir = await getDatabasesPath();
    final dbPath = join(dbDir, 'database.db');

    // Copy from assets only if it isn't on the device yet
    if (!await File(dbPath).exists()) {
      await Directory(dbDir).create(recursive: true);
      final data = await rootBundle.load('assets/database.db');
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await File(dbPath).writeAsBytes(bytes, flush: true);
    }

    return openDatabase(dbPath, readOnly: true);
  }
}
