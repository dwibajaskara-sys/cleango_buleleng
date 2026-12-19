import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/notif/notification_service.dart';
import 'package:cleango_buleleng/core/widgets/order_card.dart';
import 'package:cleango_buleleng/features/customer/home/customer_home_data.dart';
import 'package:cleango_buleleng/features/customer/home/customer_home_screen.dart';
import 'package:cleango_buleleng/features/customer/repository/customer_home_repository.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_home_provider.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'notifies only on active-order transitions after the baseline',
    () async {
      final service = _service();
      final dataSource = _FakeCustomerHomeDataSource(
        data: CustomerHomeData(
          services: [service],
          activeOrders: [_order()],
          serviceNames: {service.id: service.nama},
        ),
      );
      final notifications = <AppNotificationType>[];
      final provider = CustomerHomeProvider(
        dataSource,
        showNotification: (payload) async => notifications.add(payload.type),
        pollingInterval: const Duration(hours: 1),
      );

      await provider.load();
      expect(notifications, isEmpty);

      dataSource.data = CustomerHomeData(
        services: [service],
        activeOrders: [
          _order(
            status: OrderStatus.dikerjakan,
            feeApproval: FeeApproval.menunggu,
          ),
        ],
        serviceNames: {service.id: service.nama},
      );
      await provider.refresh();
      expect(notifications, [
        AppNotificationType.statusBerubah,
        AppNotificationType.persetujuanBiaya,
      ]);

      await provider.refresh();
      expect(notifications, [
        AppNotificationType.statusBerubah,
        AppNotificationType.persetujuanBiaya,
      ]);
      provider.dispose();
    },
  );

  testWidgets('loads service catalog and opens the selected service', (
    tester,
  ) async {
    final service = _service();
    final dataSource = _FakeCustomerHomeDataSource(
      data: CustomerHomeData(
        services: [service],
        activeOrders: const [],
        serviceNames: {service.id: service.nama},
      ),
    );
    String? openedServiceId;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerHomeProvider(dataSource),
        child: MaterialApp(
          home: const CustomerHomeScreen(),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.serviceDetail) {
              final selectedService = settings.arguments! as Service;
              openedServiceId = selectedService.id;
              return MaterialPageRoute<void>(
                builder: (_) => Text('Detail ${selectedService.nama}'),
              );
            }
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bersih Kost'), findsOneWidget);
    expect(find.text('Rp60.000 per layanan'), findsOneWidget);
    await tester.tap(find.text('Bersih Kost'));
    await tester.pumpAndSettle();

    expect(openedServiceId, service.id);
    expect(find.text('Detail Bersih Kost'), findsOneWidget);
  });

  testWidgets('shows active order and opens its timeline', (tester) async {
    final order = _order();
    final dataSource = _FakeCustomerHomeDataSource(
      data: CustomerHomeData(
        services: const [],
        activeOrders: [order],
        serviceNames: {order.serviceId: 'Bersih Kost'},
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerHomeProvider(dataSource),
        child: MaterialApp(
          home: const CustomerHomeScreen(),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.orderTimeline) {
              final selectedOrder = settings.arguments! as Order;
              return MaterialPageRoute<void>(
                builder: (_) => Text('Timeline ${selectedOrder.kodeOrder}'),
              );
            }
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesanan aktif'), findsOneWidget);
    expect(find.byType(OrderCard), findsOneWidget);
    await tester.tap(find.byType(OrderCard));
    await tester.pumpAndSettle();

    expect(find.text('Timeline ${order.kodeOrder}'), findsOneWidget);
  });

  testWidgets('shows load errors and retries the request', (tester) async {
    final service = _service();
    final dataSource = _FakeCustomerHomeDataSource(
      data: CustomerHomeData(
        services: [service],
        activeOrders: const [],
        serviceNames: {service.id: service.nama},
      ),
      failFirstLoad: true,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerHomeProvider(dataSource),
        child: const MaterialApp(home: CustomerHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Koneksi terputus'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(dataSource.loadCount, 2);
    expect(find.text('Bersih Kost'), findsOneWidget);
  });
}

class _FakeCustomerHomeDataSource implements CustomerHomeDataSource {
  _FakeCustomerHomeDataSource({required this.data, this.failFirstLoad = false});

  CustomerHomeData data;
  final bool failFirstLoad;
  int loadCount = 0;

  @override
  Future<CustomerHomeData> loadHome() async {
    loadCount++;
    if (failFirstLoad && loadCount == 1) {
      throw StateError('Koneksi terputus');
    }
    return data;
  }

  @override
  Future<List<Order>> loadTrackedOrders(Set<String> orderIds) async =>
      data.activeOrders.where((order) => orderIds.contains(order.id)).toList();
}

Service _service() => Service(
  id: 'service-1',
  nama: 'Bersih Kost',
  deskripsi: 'Pembersihan kamar kost.',
  tarifDasar: 60000,
  satuan: ServiceUnit.perOrder,
  aktif: true,
  createdAt: DateTime.utc(2026, 12, 18),
);

Order _order({
  OrderStatus status = OrderStatus.menungguMitra,
  FeeApproval feeApproval = FeeApproval.tidakAda,
}) => Order(
  id: 'order-1',
  kodeOrder: 'CG-2026-0001',
  pelangganId: 'customer-1',
  serviceId: 'service-1',
  alamat: 'Jl. Udayana No. 1',
  kecamatan: 'Buleleng',
  lat: -8.1167,
  lng: 115.0908,
  jarakPusatKm: 1.2,
  fotoLokasiUrl: 'customer/photo.jpg',
  jadwal: DateTime.utc(2026, 12, 19, 3),
  faktorSatuan: 1,
  estimasiHarga: 60000,
  biayaJarak: 0,
  hargaFinal: 60000,
  biayaTambahan: 0,
  persetujuanBiaya: feeApproval,
  status: status,
  createdAt: DateTime.utc(2026, 12, 18),
  updatedAt: DateTime.utc(2026, 12, 18),
);
