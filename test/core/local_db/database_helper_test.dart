import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/local_db/database_helper.dart';

List<String> _columnNames(String sql) => RegExp(
  r'^\s*([a-z_]+)\s+(?:TEXT|REAL)\b',
  multiLine: true,
).allMatches(sql).map((match) => match.group(1)!).toList();

void main() {
  group('DatabaseHelper schema', () {
    test('draft_order has the documented table and columns', () {
      expect(
        DatabaseHelper.draftOrderTableSql,
        contains('CREATE TABLE draft_order'),
      );
      expect(
        _columnNames(DatabaseHelper.draftOrderTableSql),
        orderedEquals([
          'user_id',
          'service_id',
          'alamat',
          'kecamatan',
          'lat',
          'lng',
          'jadwal',
          'catatan',
          'faktor_satuan',
          'addon_ids',
          'foto_lokasi_path',
          'updated_at',
        ]),
      );
      expect(
        DatabaseHelper.draftOrderTableSql,
        contains('user_id TEXT NOT NULL UNIQUE'),
      );
    });

    test('draft_order upgrade adds kecamatan for existing drafts', () {
      expect(
        DatabaseHelper.draftOrderKecamatanUpgradeSql,
        'ALTER TABLE draft_order ADD COLUMN kecamatan TEXT',
      );
    });

    test('riwayat_cache has the documented table and columns', () {
      expect(
        DatabaseHelper.historyCacheTableSql,
        contains('CREATE TABLE riwayat_cache'),
      );
      expect(
        _columnNames(DatabaseHelper.historyCacheTableSql),
        orderedEquals([
          'order_id',
          'user_id',
          'kode_order',
          'layanan_nama',
          'status',
          'jadwal',
          'harga_final',
          'created_at',
          'payload_json',
          'cached_at',
        ]),
      );
      expect(
        DatabaseHelper.historyCacheTableSql,
        contains('order_id TEXT PRIMARY KEY NOT NULL'),
      );
    });
  });
}
