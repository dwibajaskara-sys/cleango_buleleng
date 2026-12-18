import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const _databaseName = 'cleango.db';
  static const _databaseVersion = 2;
  static const draftOrderKecamatanUpgradeSql =
      'ALTER TABLE draft_order ADD COLUMN kecamatan TEXT';

  /// SQLite UNIQUE permits multiple NULL values, so NOT NULL enforces one
  /// draft per user.
  static const draftOrderTableSql = '''
      CREATE TABLE draft_order (
        user_id TEXT NOT NULL UNIQUE,
        service_id TEXT,
        alamat TEXT,
        kecamatan TEXT,
        lat REAL,
        lng REAL,
        jadwal TEXT,
        catatan TEXT,
        faktor_satuan REAL,
        addon_ids TEXT,
        foto_lokasi_path TEXT,
        updated_at TEXT
      )
    ''';

  static const historyCacheTableSql = '''
      CREATE TABLE riwayat_cache (
        order_id TEXT PRIMARY KEY NOT NULL,
        user_id TEXT,
        kode_order TEXT,
        layanan_nama TEXT,
        status TEXT,
        jadwal TEXT,
        harga_final REAL,
        created_at TEXT,
        payload_json TEXT,
        cached_at TEXT
      )
    ''';

  Future<Database>? _databaseFuture;

  Future<Database> get database {
    final existingDatabase = _databaseFuture;
    if (existingDatabase != null) {
      return existingDatabase;
    }

    final openingDatabase = _openDatabase();
    _databaseFuture = openingDatabase.catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      _databaseFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
    return _databaseFuture!;
  }

  Future<Database> _openDatabase() async {
    final databaseDirectory = await getDatabasesPath();
    return openDatabase(
      join(databaseDirectory, _databaseName),
      version: _databaseVersion,
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
  }

  static Future<void> _createSchema(Database database, int version) async {
    await database.execute(draftOrderTableSql);
    await database.execute(historyCacheTableSql);
  }

  static Future<void> _upgradeSchema(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await database.execute(draftOrderKecamatanUpgradeSql);
    }
  }

  Future<void> close() async {
    final openingDatabase = _databaseFuture;
    if (openingDatabase == null) {
      return;
    }

    final database = await openingDatabase;
    await database.close();
    _databaseFuture = null;
  }
}
