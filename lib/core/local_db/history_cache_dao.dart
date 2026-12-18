import 'package:sqflite/sqflite.dart';

import '../../models/order_history_entry.dart';
import 'database_helper.dart';

class HistoryCacheDao {
  HistoryCacheDao({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<List<OrderHistoryEntry>> getByUserId(String userId) async {
    final database = await _databaseHelper.database;
    final rows = await database.query(
      'riwayat_cache',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(OrderHistoryEntry.fromCacheRow).toList(growable: false);
  }

  Future<void> replaceForUser(
    String userId,
    List<OrderHistoryEntry> entries,
  ) async {
    final database = await _databaseHelper.database;
    final cachedAt = DateTime.now().toUtc();
    await database.transaction((transaction) async {
      await transaction.delete(
        'riwayat_cache',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      if (entries.isEmpty) {
        return;
      }

      final batch = transaction.batch();
      for (final entry in entries) {
        batch.insert(
          'riwayat_cache',
          entry.toCacheRow(userId: userId, cachedAt: cachedAt),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }
}
