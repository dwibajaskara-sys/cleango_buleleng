import 'package:cleango_buleleng/features/customer/payment/customer_payment_data.dart';
import 'package:cleango_buleleng/features/customer/payment/customer_payment_proof_picker.dart';
import 'package:cleango_buleleng/features/customer/payment/customer_payment_screen.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_payment_provider.dart';
import 'package:cleango_buleleng/models/mitra_public.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/payment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class _FakePaymentDataSource implements CustomerPaymentDataSource {
  _FakePaymentDataSource(this.data);

  CustomerPaymentData data;
  final methods = <PaymentMethod>[];
  final proofPaths = <String?>[];

  @override
  Future<CustomerPaymentData> loadPayment(String orderId) async => data;

  @override
  Future<void> submitPayment(
    Order order, {
    required PaymentMethod method,
    String? proofPath,
  }) async {
    methods.add(method);
    proofPaths.add(proofPath);
    data = CustomerPaymentData(
      order: data.order,
      mitra: data.mitra,
      latestPayment: _payment(method: method),
    );
  }
}

class _FakePaymentProofPicker implements CustomerPaymentProofPicker {
  _FakePaymentProofPicker({this.result});

  final String? result;
  final sources = <ImageSource>[];

  @override
  Future<String?> pickImage(ImageSource source) async {
    sources.add(source);
    return result;
  }
}

class _FakePaymentConfirmationDataSource
    implements PaymentConfirmationDataSource {
  @override
  Future<Payment> confirmPayment({
    required String paymentId,
    required bool accept,
    String? rejectionReason,
  }) async => _payment();

  @override
  Future<Uri> createPaymentProofSignedUrl(String storagePath) async =>
      Uri.parse('https://example.test/$storagePath');
}

void main() {
  test('allows payment retries only when the latest payment was rejected', () {
    expect(_paymentData().canSubmitPayment, isTrue);
    expect(
      CustomerPaymentData(
        order: _order(),
        mitra: _mitra(),
        latestPayment: _payment(),
      ).canSubmitPayment,
      isFalse,
    );
    expect(
      CustomerPaymentData(
        order: _order(),
        mitra: _mitra(),
        latestPayment: _payment(status: PaymentStatus.ditolak),
      ).canSubmitPayment,
      isTrue,
    );
    expect(
      CustomerPaymentData(
        order: _order(status: OrderStatus.selesai),
        mitra: _mitra(),
      ).canSubmitPayment,
      isFalse,
    );
  });

  test('requires complete mitra bank details before offering transfer', () {
    expect(_paymentData().canTransfer, isTrue);
    expect(
      CustomerPaymentData(
        order: _order(),
        mitra: _mitra(withBank: false),
      ).canTransfer,
      isFalse,
    );
  });

  testWidgets('submits COD and displays its verification state', (
    tester,
  ) async {
    final dataSource = _FakePaymentDataSource(_paymentData());
    await tester.pumpWidget(_paymentApp(dataSource));
    await tester.pumpAndSettle();

    expect(find.text('Rp125.000'), findsOneWidget);
    expect(find.text('Kirim pembayaran COD'), findsOneWidget);

    await tester.tap(find.text('Kirim pembayaran COD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim pembayaran'));
    await tester.pumpAndSettle();

    expect(dataSource.methods, [PaymentMethod.cod]);
    expect(dataSource.proofPaths, [null]);
    expect(find.text('Menunggu verifikasi mitra'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows bank details and requires transfer proof', (tester) async {
    final dataSource = _FakePaymentDataSource(_paymentData());
    await tester.pumpWidget(_paymentApp(dataSource));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();

    expect(find.text('BCA · 1234567890'), findsOneWidget);
    expect(find.text('Atas nama Mitra CleanGo'), findsOneWidget);
    expect(find.text('Pilih bukti transfer'), findsOneWidget);

    await tester.tap(find.text('Kirim bukti transfer'));
    await tester.pumpAndSettle();

    expect(dataSource.methods, isEmpty);
    expect(find.text('Pilih bukti transfer terlebih dahulu.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uploads the selected transfer proof after confirmation', (
    tester,
  ) async {
    final dataSource = _FakePaymentDataSource(_paymentData());
    final picker = _FakePaymentProofPicker(result: 'proof.jpg');
    await tester.pumpWidget(_paymentApp(dataSource, picker: picker));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih bukti transfer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    expect(picker.sources, [ImageSource.gallery]);
    await tester.ensureVisible(find.text('Kirim bukti transfer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim bukti transfer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim pembayaran'));
    await tester.pumpAndSettle();

    expect(dataSource.methods, [PaymentMethod.transfer]);
    expect(dataSource.proofPaths, ['proof.jpg']);
    expect(find.text('Menunggu verifikasi mitra'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _paymentApp(
  _FakePaymentDataSource dataSource, {
  CustomerPaymentProofPicker? picker,
}) => ChangeNotifierProvider(
  create: (_) => CustomerPaymentProvider(
    dataSource: dataSource,
    confirmationDataSource: _FakePaymentConfirmationDataSource(),
    proofPicker: picker ?? _FakePaymentProofPicker(),
  ),
  child: MaterialApp(home: CustomerPaymentScreen(order: _order())),
);

CustomerPaymentData _paymentData() =>
    CustomerPaymentData(order: _order(), mitra: _mitra());

Order _order({OrderStatus status = OrderStatus.menungguPembayaran}) => Order(
  id: 'order-id',
  kodeOrder: 'CG-2026-0015',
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
  hargaFinal: 125000,
  biayaTambahan: 15000,
  persetujuanBiaya: FeeApproval.disetujui,
  status: status,
  createdAt: DateTime.utc(2026, 12, 18),
  updatedAt: DateTime.utc(2026, 12, 18),
);

MitraPublic _mitra({bool withBank = true}) => MitraPublic(
  id: 'mitra-id',
  nama: 'Mitra CleanGo',
  ratingRata: 4.8,
  rekeningBank: withBank ? 'BCA' : null,
  rekeningNo: withBank ? '1234567890' : null,
  rekeningNama: withBank ? 'Mitra CleanGo' : null,
);

Payment _payment({
  PaymentMethod method = PaymentMethod.cod,
  PaymentStatus status = PaymentStatus.menungguVerifikasi,
}) => Payment(
  id: 'payment-id',
  orderId: 'order-id',
  metode: method,
  nominal: 125000,
  buktiUrl: method == PaymentMethod.transfer ? 'proof.jpg' : null,
  status: status,
  createdAt: DateTime.utc(2026, 12, 19),
);
