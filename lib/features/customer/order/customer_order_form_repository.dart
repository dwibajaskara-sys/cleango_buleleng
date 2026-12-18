import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_db/draft_dao.dart';
import '../../../models/app_setting.dart';
import '../../../models/draft_order.dart';
import '../../../models/service_addon.dart';
import 'customer_order_form_data.dart';

class CustomerOrderFormRepository implements CustomerOrderFormDataSource {
  CustomerOrderFormRepository(this._client, this._draftDao);

  final SupabaseClient _client;
  final DraftDao _draftDao;

  static const _requiredSettingKeys = {
    'titik_pusat_lat',
    'titik_pusat_lng',
    'radius_max_km',
    'jadwal_min_jam',
    'jadwal_maks_hari',
  };

  @override
  Future<CustomerOrderFormInitialData> loadInitialData(
    String serviceId,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError(
        'Sesi pelanggan tidak ditemukan. Silakan masuk kembali.',
      );
    }

    final settingsFuture = _client
        .from('app_settings')
        .select()
        .inFilter('key', _requiredSettingKeys.toList());
    final addonsFuture = _client
        .from('service_addons')
        .select()
        .eq('aktif', true)
        .order('nama');
    final draftFuture = _draftDao.getByUserId(user.id);

    final settingsRows = await settingsFuture;
    final addonRows = await addonsFuture;
    final draft = await draftFuture;
    final settings = _parseSettings(
      settingsRows.map(AppSetting.fromJson).toList(growable: false),
    );

    return CustomerOrderFormInitialData(
      userId: user.id,
      settings: settings,
      addons: addonRows
          .map(ServiceAddon.fromJson)
          .toList(growable: false),
      draft: draft?.serviceId == serviceId ? draft : null,
    );
  }

  @override
  Future<void> saveDraft(DraftOrder draft) => _draftDao.save(draft);

  CustomerOrderFormSettings _parseSettings(List<AppSetting> settings) {
    final values = {for (final setting in settings) setting.key: setting.value};
    final missingKeys = _requiredSettingKeys.difference(values.keys.toSet());
    if (missingKeys.isNotEmpty) {
      throw FormatException(
        'Pengaturan form order tidak lengkap: ${missingKeys.join(', ')}.',
      );
    }

    final latitude = _requiredDouble(values, 'titik_pusat_lat');
    final longitude = _requiredDouble(values, 'titik_pusat_lng');
    final radius = _requiredDouble(values, 'radius_max_km');
    final minimumHours = _requiredInt(values, 'jadwal_min_jam');
    final maximumDays = _requiredInt(values, 'jadwal_maks_hari');

    if (latitude < -90 || latitude > 90) {
      throw const FormatException('Latitude titik pusat tidak valid.');
    }
    if (longitude < -180 || longitude > 180) {
      throw const FormatException('Longitude titik pusat tidak valid.');
    }
    if (radius <= 0 || minimumHours <= 0 || maximumDays <= 0) {
      throw const FormatException(
        'Batas radius dan jadwal form order harus lebih besar dari nol.',
      );
    }

    return CustomerOrderFormSettings(
      centerLatitude: latitude,
      centerLongitude: longitude,
      maximumRadiusKm: radius,
      minimumScheduleHours: minimumHours,
      maximumScheduleDays: maximumDays,
    );
  }

  double _requiredDouble(Map<String, String> values, String key) {
    final value = double.tryParse(values[key]!);
    if (value == null || !value.isFinite) {
      throw FormatException('Pengaturan "$key" bukan angka yang valid.');
    }
    return value;
  }

  int _requiredInt(Map<String, String> values, String key) {
    final value = int.tryParse(values[key]!);
    if (value == null) {
      throw FormatException('Pengaturan "$key" bukan bilangan bulat.');
    }
    return value;
  }
}
