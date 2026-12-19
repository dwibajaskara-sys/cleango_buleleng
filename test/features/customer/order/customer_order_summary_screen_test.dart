import 'package:cleango_buleleng/features/customer/order/customer_order_form_data.dart';
import 'package:cleango_buleleng/features/customer/order/customer_order_summary_data.dart';
import 'package:cleango_buleleng/features/customer/order/customer_order_summary_screen.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_order_summary_provider.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/service.dart';
import 'package:cleango_buleleng/models/service_addon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeDataSource implements CustomerOrderSummaryDataSource {
  _FakeDataSource(this.order);

  final Order order;
  var submitCount = 0;

  @override
  Future<CustomerOrderPriceSummary> loadPriceSummary(
    OrderFormSubmission submission,
  ) async => const CustomerOrderPriceSummary(
    hargaPokok: 60000,
    totalAddon: 30000,
    estimasiHarga: 90000,
    biayaJarakMaks: 20000,
    totalMaksimal: 110000,
  );

  @override
  Future<CustomerOrderSubmissionResult> submitOrder(
    OrderFormSubmission submission,
  ) async {
    submitCount++;
    return CustomerOrderSubmissionResult(order: order);
  }
}

final _now = DateTime.utc(2026, 12, 19);
final _service = Service(
  id: 'service-1',
  nama: 'Bersih Rumah',
  tarifDasar: 60000,
  satuan: ServiceUnit.perOrder,
  aktif: true,
  createdAt: _now,
);
const _addon = ServiceAddon(
  id: 'addon-1',
  nama: 'Pembersihan kaca',
  harga: 30000,
  aktif: true,
);

final _submission = OrderFormSubmission(
  service: _service,
  alamat: 'Jl. Udayana No. 1',
  kecamatan: 'Buleleng',
  lat: -8.1167,
  lng: 115.0908,
  fotoLokasiPath: 'C:\\orders\\lokasi.jpg',
  jadwal: DateTime.utc(2026, 12, 20, 2),
  catatan: null,
  faktorSatuan: 1,
  addons: const [_addon],
);

Order _order() => Order(
  id: 'order-1',
  kodeOrder: 'CG-2026-0001',
  pelangganId: 'customer-1',
  serviceId: _service.id,
  alamat: _submission.alamat,
  kecamatan: _submission.kecamatan,
  lat: _submission.lat,
  lng: _submission.lng,
  jarakPusatKm: 0,
  fotoLokasiUrl: 'customer-1/uuid/lokasi.jpg',
  jadwal: _submission.jadwal,
  faktorSatuan: 1,
  estimasiHarga: 90000,
  biayaJarak: 0,
  hargaFinal: 90000,
  biayaTambahan: 0,
  persetujuanBiaya: FeeApproval.tidakAda,
  status: OrderStatus.menungguMitra,
  createdAt: _now,
  updatedAt: _now,
);

void main() {
  testWidgets('shows maximum price and only submits after confirmation', (
    tester,
  ) async {
    final order = _order();
    final dataSource = _FakeDataSource(order);
    Order? timelineOrder;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerOrderSummaryProvider(dataSource),
        child: MaterialApp(
          home: CustomerOrderSummaryScreen(submission: _submission),
          onGenerateRoute: (settings) {
            timelineOrder = settings.arguments as Order;
            return MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Timeline order')),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rp90.000'), findsOneWidget);
    expect(find.text('Rp20.000'), findsOneWidget);
    expect(find.text('Rp110.000'), findsOneWidget);
    expect(find.text('Pembersihan kaca'), findsOneWidget);
    expect(dataSource.submitCount, 0);

    await tester.tap(find.text('Konfirmasi pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Ya, buat pesanan'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(dataSource.submitCount, 0);

    await tester.tap(find.text('Konfirmasi pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, buat pesanan'));
    await tester.pumpAndSettle();

    expect(dataSource.submitCount, 1);
    expect(timelineOrder?.id, order.id);
    expect(find.text('Timeline order'), findsOneWidget);
  });
}
