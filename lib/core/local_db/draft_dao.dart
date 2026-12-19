import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';

import '../../models/draft_order.dart';
import 'database_helper.dart';

class DraftDao {
  DraftDao({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<DraftOrder?> getByUserId(String userId) async {
    if (kIsWeb) return null;

    final database = await _databaseHelper.database;
    final rows = await database.query(
      'draft_order',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : DraftOrder.fromDatabaseRow(rows.single);
  }

  Future<void> save(DraftOrder draft) async {
    if (kIsWeb) return;

    final database = await _databaseHelper.database;
    await database.insert(
      'draft_order',
      draft.toDatabaseRow(savedAt: DateTime.now().toUtc()),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteForUser(String userId) async {
    if (kIsWeb) return;

    final database = await _databaseHelper.database;
    await database.delete(
      'draft_order',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
