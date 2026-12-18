import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/order.dart';
import '../../../models/service.dart';

abstract interface class CustomerHomeDataSource {
  Future<CustomerHomeData> loadHome();
}

class CustomerHomeData {
  const CustomerHomeData({
    required this.services,
    required this.activeOrders,
    required this.serviceNames,
  });

  final List<Service> services;
  final List<Order> activeOrders;
  final Map<String, String> serviceNames;
}

class CustomerHomeRepository implements CustomerHomeDataSource {
  CustomerHomeRepository(this._client);

  final SupabaseClient _client;

  static const _activeStatuses = [
    'menunggu_mitra',
    'diambil_mitra',
    'menuju_lokasi',
    'dikerjakan',
    'menunggu_pembayaran',
    'dispute',
  ];

  @override
  Future<CustomerHomeData> loadHome() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError(
        'Sesi pelanggan tidak ditemukan. Silakan masuk kembali.',
      );
    }

    final serviceRows = await _client.from('services').select().order('nama');
    final orderRows = await _client
        .from('orders')
        .select()
        .eq('pelanggan_id', user.id)
        .inFilter('status', _activeStatuses)
        .order('created_at', ascending: false);

    final allServices = serviceRows
        .map(Service.fromJson)
        .toList(growable: false);
    final orders = orderRows.map(Order.fromJson).toList(growable: false);
    final serviceNames = {
      for (final service in allServices) service.id: service.nama,
    };

    return CustomerHomeData(
      services: allServices.where((service) => service.aktif).toList(),
      activeOrders: orders,
      serviceNames: serviceNames,
    );
  }
}
