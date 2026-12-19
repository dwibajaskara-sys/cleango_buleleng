import 'package:cleango_buleleng/features/customer/history/customer_order_history_data.dart';
import 'package:cleango_buleleng/features/customer/history/customer_order_history_screen.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_order_history_provider.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/order_history_entry.dart';
import 'package:cleango_buleleng/core/widgets/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeHistoryDataSource implements CustomerOrderHistoryDataSource {
  _FakeHistoryDataSource(this.data);

  CustomerOrderHistoryData data;

  @override
  Stream<bool> get connectivityChanges => const Stream<bool>.empty();

  @override
  Future<CustomerOrderHistoryData> loadHistory() async => data;
}

void main() {
  testWidgets('filters history entries by order status', (tester) async {
    final dataSource = _FakeHistoryDataSource(
      CustomerOrderHistoryData(
        entries: [
          OrderHistoryEntry(
            order: _order('done', OrderStatus.selesai),
            serviceName: 'Bersih Rumah',
          ),
          OrderHistoryEntry(
            order: _order('cancelled', OrderStatus.dibatalkanPelanggan),
            serviceName: 'Bersih Kantor',
          ),
        ],
        isOffline: false,
      ),
    );
    await tester.pumpWidget(_historyApp(dataSource));
    await tester.pumpAndSettle();

    expect(find.text('Bersih Rumah'), findsOneWidget);
    expect(find.text('Bersih Kantor'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai').last);
    await tester.pumpAndSettle();

    expect(find.text('Bersih Rumah'), findsOneWidget);
    expect(find.text('Bersih Kantor'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows cached orders with an offline banner', (tester) async {
    final dataSource = _FakeHistoryDataSource(
      CustomerOrderHistoryData(
        entries: [
          OrderHistoryEntry(
            order: _order('cached', OrderStatus.selesai),
            serviceName: 'Bersih Rumah',
          ),
        ],
        isOffline: true,
      ),
    );
    await tester.pumpWidget(_historyApp(dataSource));
    await tester.pumpAndSettle();

    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.text('Bersih Rumah'), findsOneWidget);
    expect(find.text('Anda sedang offline'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens the selected order timeline while online', (tester) async {
    final dataSource = _FakeHistoryDataSource(
      CustomerOrderHistoryData(
        entries: [
          OrderHistoryEntry(
            order: _order('route', OrderStatus.selesai),
            serviceName: 'Bersih Rumah',
          ),
        ],
        isOffline: false,
      ),
    );
    Order? routedOrder;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerOrderHistoryProvider(dataSource),
        child: MaterialApp(
          home: const CustomerOrderHistoryScreen(),
          onGenerateRoute: (settings) {
            routedOrder = settings.arguments as Order;
            return MaterialPageRoute<void>(
              builder: (_) =>
                  const Scaffold(body: Text('Order timeline route')),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bersih Rumah'));
    await tester.pumpAndSettle();

    expect(routedOrder?.id, 'route');
    expect(find.text('Order timeline route'), findsOneWidget);
  });
}

Widget _historyApp(_FakeHistoryDataSource dataSource) => ChangeNotifierProvider(
  create: (_) => CustomerOrderHistoryProvider(dataSource),
  child: const MaterialApp(home: CustomerOrderHistoryScreen()),
);

Order _order(String id, OrderStatus status) => Order(
  id: id,
  kodeOrder: 'CG-$id',
  pelangganId: 'pelanggan-id',
  mitraId: 'mitra-id',
  serviceId: 'service-id',
  alamat: 'Alamat pelanggan',
  kecamatan: 'Buleleng',
  lat: -8.1,
  lng: 115.1,
  jarakPusatKm: 1,
  fotoLokasiUrl: 'foto.jpg',
  jadwal: DateTime.utc(2026, 12, 20),
  faktorSatuan: 1,
  estimasiHarga: 100000,
  biayaJarak: 10000,
  hargaFinal: 110000,
  biayaTambahan: 0,
  persetujuanBiaya: FeeApproval.tidakAda,
  status: status,
  createdAt: DateTime.utc(2026, 12, 18),
  updatedAt: DateTime.utc(2026, 12, 19),
);
