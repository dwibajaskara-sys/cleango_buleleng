import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/features/customer/rating/customer_rating_data.dart';
import 'package:cleango_buleleng/features/customer/rating/customer_rating_screen.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_rating_provider.dart';
import 'package:cleango_buleleng/models/mitra_public.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/rating.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeRatingDataSource implements CustomerRatingDataSource {
  _FakeRatingDataSource(this.data);

  CustomerRatingData data;
  final starsSubmitted = <int>[];
  final commentsSubmitted = <String?>[];
  int loadCount = 0;

  @override
  Future<CustomerRatingData> loadRating(String orderId) async {
    loadCount++;
    return data;
  }

  @override
  Future<Rating> submitRating(
    String orderId, {
    required int stars,
    String? comment,
  }) async {
    starsSubmitted.add(stars);
    commentsSubmitted.add(comment);
    final rating = _rating(stars: stars, comment: comment);
    data = CustomerRatingData(
      order: data.order,
      rating: rating,
      mitra: data.mitra,
    );
    return rating;
  }
}

void main() {
  testWidgets('requires a star selection and submits an optional review', (
    tester,
  ) async {
    final dataSource = _FakeRatingDataSource(_ratingData());
    await tester.pumpWidget(_ratingApp(dataSource));
    await tester.pumpAndSettle();

    expect(find.text('Mitra: Mitra CleanGo'), findsOneWidget);
    expect(find.text('Kirim rating'), findsOneWidget);

    await tester.tap(find.text('Kirim rating'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih jumlah bintang terlebih dahulu.'), findsOneWidget);
    expect(dataSource.starsSubmitted, isEmpty);

    await tester.tap(find.byTooltip('Beri 4 bintang'));
    await tester.enterText(find.byType(TextField), '  Pelayanan baik  ');
    await tester.ensureVisible(find.text('Kirim rating'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim rating'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();

    expect(dataSource.starsSubmitted, [4]);
    expect(dataSource.commentsSubmitted, ['Pelayanan baik']);
    expect(find.text('Rating terkirim'), findsOneWidget);
    expect(find.text('Kirim rating'), findsNothing);
    await tester.ensureVisible(find.text('Lihat riwayat pesanan'));
    await tester.tap(find.text('Lihat riwayat pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman riwayat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an existing rating without an edit or resubmit action', (
    tester,
  ) async {
    final dataSource = _FakeRatingDataSource(
      _ratingData(rating: _rating(stars: 5, comment: 'Sangat baik')),
    );
    await tester.pumpWidget(_ratingApp(dataSource));
    await tester.pumpAndSettle();

    expect(find.text('Rating terkirim'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('Sangat baik'), findsOneWidget);
    expect(find.text('Kirim rating'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refreshes rating data from the app bar', (tester) async {
    final dataSource = _FakeRatingDataSource(_ratingData());
    await tester.pumpWidget(_ratingApp(dataSource));
    await tester.pumpAndSettle();

    expect(dataSource.loadCount, 1);
    await tester.tap(find.byTooltip('Segarkan'));
    await tester.pumpAndSettle();

    expect(dataSource.loadCount, 2);
  });

  test('allows rating only for completed, unrated orders with a mitra', () {
    expect(_ratingData().canSubmitRating, isTrue);
    expect(_ratingData(rating: _rating(stars: 4)).canSubmitRating, isFalse);
    expect(
      _ratingData(order: _order(status: OrderStatus.dikerjakan))
          .canSubmitRating,
      isFalse,
    );
    expect(
      _ratingData(order: _order(status: OrderStatus.selesai, withMitra: false))
          .canSubmitRating,
      isFalse,
    );
  });
}

Widget _ratingApp(_FakeRatingDataSource dataSource) => ChangeNotifierProvider(
  create: (_) => CustomerRatingProvider(dataSource),
  child: MaterialApp(
    routes: {
      AppRoutes.customerHistory: (_) =>
          const Scaffold(body: Text('Halaman riwayat')),
    },
    home: CustomerRatingScreen(order: _order()),
  ),
);

CustomerRatingData _ratingData({Order? order, Rating? rating}) =>
    CustomerRatingData(
      order: order ?? _order(),
      rating: rating,
      mitra: _mitra(),
    );

Order _order({
  OrderStatus status = OrderStatus.selesai,
  bool withMitra = true,
}) => Order(
  id: 'order-id',
  kodeOrder: 'CG-2026-0017',
  pelangganId: 'pelanggan-id',
  mitraId: withMitra ? 'mitra-id' : null,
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

MitraPublic _mitra() =>
    const MitraPublic(id: 'mitra-id', nama: 'Mitra CleanGo', ratingRata: 4.7);

Rating _rating({required int stars, String? comment}) => Rating(
  id: 'rating-id',
  orderId: 'order-id',
  pelangganId: 'pelanggan-id',
  mitraId: 'mitra-id',
  bintang: stars,
  ulasan: comment,
  createdAt: DateTime.utc(2026, 12, 19),
);
