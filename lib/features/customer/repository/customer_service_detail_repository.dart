import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/service_addon.dart';

abstract interface class CustomerServiceDetailDataSource {
  Future<List<ServiceAddon>> loadActiveAddons();
}

class CustomerServiceDetailRepository
    implements CustomerServiceDetailDataSource {
  CustomerServiceDetailRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ServiceAddon>> loadActiveAddons() async {
    final rows = await _client
        .from('service_addons')
        .select()
        .eq('aktif', true)
        .order('nama');

    return rows.map(ServiceAddon.fromJson).toList(growable: false);
  }
}
