import 'package:cleango_buleleng/features/customer/order/customer_order_timeline_data.dart';
import 'package:cleango_buleleng/features/customer/order/customer_order_timeline_screen.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_order_timeline_provider.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/order_status_history.dart';
import 'package:cleango_buleleng/models/rating.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('renders the loaded customer order timeline', (tester) async {
    final order = _order();
    final timeline = _timeline(order);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) =>
            CustomerOrderTimelineProvider(_FakeTimelineDataSource(timeline)),
        child: MaterialApp(home: CustomerOrderTimelineScreen(order: order)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CG-2026-0001'), findsOneWidget);
    expect(find.text('Riwayat status'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('CustomerOrderTimelineData action availability', () {
    test('limits cancellation and fee decisions to eligible states', () {
      final waitingOrder = _order(
        status: OrderStatus.menungguMitra,
        feeApproval: FeeApproval.menunggu,
      );
      final activeOrder = _order(
        status: OrderStatus.dikerjakan,
        feeApproval: FeeApproval.tidakAda,
      );

      expect(_timeline(waitingOrder).canCancel, isTrue);
      expect(_timeline(waitingOrder).canDecideAdditionalFee, isTrue);
      expect(_timeline(activeOrder).canCancel, isFalse);
      expect(_timeline(activeOrder).canDecideAdditionalFee, isFalse);
    });

    test('allows rating only after completion and only once', () {
      final order = _order(status: OrderStatus.selesai, mitraId: 'mitra-id');

      expect(
        _timeline(
          order,
          history: [_history(OrderStatus.selesai, DateTime.now().toUtc())],
        ).canRate,
        isTrue,
      );
      expect(
        _timeline(
          order,
          history: [_history(OrderStatus.selesai, DateTime.now().toUtc())],
          ratingAlreadySubmitted: true,
        ).canRate,
        isFalse,
      );
      expect(
        _timeline(_order(status: OrderStatus.dikerjakan, mitraId: 'mitra-id'))
            .canRate,
        isFalse,
      );
    });

    test('limits completed-order complaints to the configured window', () {
      final completedOrder = _order(status: OrderStatus.selesai);

      expect(
        _timeline(
          completedOrder,
          history: [
            _history(
              OrderStatus.selesai,
              DateTime.now().toUtc().subtract(const Duration(days: 2)),
            ),
          ],
        ).canSubmitComplaint,
        isTrue,
      );
      expect(
        _timeline(
          completedOrder,
          history: [
            _history(
              OrderStatus.selesai,
              DateTime.now().toUtc().subtract(const Duration(days: 4)),
            ),
          ],
        ).canSubmitComplaint,
        isFalse,
      );
      expect(_timeline(completedOrder).canSubmitComplaint, isFalse);
    });
  });
}

CustomerOrderTimelineData _timeline(
  Order order, {
  List<OrderStatusHistory> history = const [],
  bool ratingAlreadySubmitted = false,
}) => CustomerOrderTimelineData(
  order: order,
  history: history,
  complaints: const [],
  komplainMaksHari: 3,
  rating: ratingAlreadySubmitted ? _rating() : null,
);

Order _order({
  OrderStatus status = OrderStatus.menungguMitra,
  FeeApproval feeApproval = FeeApproval.tidakAda,
  String? mitraId,
}) => Order(
  id: 'order-id',
  kodeOrder: 'CG-2026-0001',
  pelangganId: 'pelanggan-id',
  mitraId: mitraId,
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
  biayaJarak: 0,
  hargaFinal: 100000,
  biayaTambahan: 0,
  persetujuanBiaya: feeApproval,
  status: status,
  createdAt: DateTime.utc(2026, 12, 18),
  updatedAt: DateTime.utc(2026, 12, 18),
);

OrderStatusHistory _history(OrderStatus status, DateTime createdAt) =>
    OrderStatusHistory(
      id: 'history-id',
      orderId: 'order-id',
      status: status,
      createdAt: createdAt,
    );

Rating _rating() => Rating(
  id: 'rating-id',
  orderId: 'order-id',
  pelangganId: 'pelanggan-id',
  mitraId: 'mitra-id',
  bintang: 5,
  createdAt: DateTime.now().toUtc(),
);

class _FakeTimelineDataSource implements CustomerOrderTimelineDataSource {
  const _FakeTimelineDataSource(this.timeline);

  final CustomerOrderTimelineData timeline;

  @override
  Future<void> cancelOrder(String orderId) async {}

  @override
  Future<void> decideAdditionalFee(
    String orderId, {
    required bool approve,
  }) async {}

  @override
  Future<CustomerOrderTimelineData> loadTimeline(String orderId) async =>
      timeline;

  @override
  Future<void> submitComplaint(String orderId, String content) async {}
}
