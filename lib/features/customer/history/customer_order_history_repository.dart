import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_db/history_cache_dao.dart';
import '../../../models/order_history_entry.dart';
import 'customer_order_history_data.dart';

class CustomerOrderHistoryRepository implements CustomerOrderHistoryDataSource {
  CustomerOrderHistoryRepository(
    this._client,
    this._cacheDao, {
    required this.currentConnectivityStatus,
    required this.connectivityChanges,
  });

  final SupabaseClient _client;
  final HistoryCacheDao _cacheDao;
  final Future<bool> Function() currentConnectivityStatus;
  @override
  final Stream<bool> connectivityChanges;

  @override
  Future<CustomerOrderHistoryData> loadHistory() async {
    final user = _requireSignedInUser();
    if (!await currentConnectivityStatus()) {
      if (kIsWeb) {
        throw StateError(
          'Riwayat offline belum tersedia di versi web. '
          'Sambungkan internet lalu coba lagi.',
        );
      }
      return CustomerOrderHistoryData(
        entries: await _cacheDao.getByUserId(user.id),
        isOffline: true,
      );
    }

    final List<dynamic> rows;
    try {
      rows = await _client
          .from('orders')
          .select('*, services(nama)')
          .eq('pelanggan_id', user.id)
          .order('created_at', ascending: false);
    } catch (error, stackTrace) {
      if (kIsWeb) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      final List<OrderHistoryEntry> cachedEntries;
      try {
        cachedEntries = await _cacheDao.getByUserId(user.id);
      } catch (cacheError) {
        throw StateError(
          'Gagal memuat riwayat dari server: $error. '
          'Cache lokal juga gagal dibaca: $cacheError',
        );
      }
      if (cachedEntries.isEmpty) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      return CustomerOrderHistoryData(
        entries: cachedEntries,
        isOffline: true,
        warning: error,
      );
    }

    final entries = rows
        .map(
          (row) => OrderHistoryEntry.fromSupabaseRow(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
    Object? cacheWarning;
    if (!kIsWeb) {
      try {
        await _cacheDao.replaceForUser(user.id, entries);
      } catch (error) {
        cacheWarning = error;
      }
    }
    return CustomerOrderHistoryData(
      entries: entries,
      isOffline: false,
      warning: cacheWarning,
    );
  }

  User _requireSignedInUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError(
        'Sesi pelanggan tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return user;
  }
}
