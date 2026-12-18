import '../../../models/draft_order.dart';
import '../../../models/service.dart';
import '../../../models/service_addon.dart';

class CustomerOrderFormSettings {
  const CustomerOrderFormSettings({
    required this.centerLatitude,
    required this.centerLongitude,
    required this.maximumRadiusKm,
    required this.minimumScheduleHours,
    required this.maximumScheduleDays,
  });

  final double centerLatitude;
  final double centerLongitude;
  final double maximumRadiusKm;
  final int minimumScheduleHours;
  final int maximumScheduleDays;
}

class CustomerOrderFormInitialData {
  const CustomerOrderFormInitialData({
    required this.userId,
    required this.settings,
    required this.addons,
    this.draft,
  });

  final String userId;
  final CustomerOrderFormSettings settings;
  final List<ServiceAddon> addons;
  final DraftOrder? draft;
}

abstract interface class CustomerOrderFormDataSource {
  Future<CustomerOrderFormInitialData> loadInitialData(String serviceId);

  Future<void> saveDraft(DraftOrder draft);
}

class OrderFormSubmission {
  const OrderFormSubmission({
    required this.service,
    required this.alamat,
    required this.kecamatan,
    required this.lat,
    required this.lng,
    required this.fotoLokasiPath,
    required this.jadwal,
    required this.catatan,
    required this.faktorSatuan,
    required this.addons,
  });

  final Service service;
  final String alamat;
  final String kecamatan;
  final double lat;
  final double lng;
  final String fotoLokasiPath;
  final DateTime jadwal;
  final String? catatan;
  final int faktorSatuan;
  final List<ServiceAddon> addons;

  List<String> get addonIds => addons.map((addon) => addon.id).toList();
}
