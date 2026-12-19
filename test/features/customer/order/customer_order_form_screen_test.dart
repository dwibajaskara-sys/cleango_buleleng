import 'dart:io';

import 'package:cleango_buleleng/core/widgets/offline_banner.dart';
import 'package:cleango_buleleng/features/customer/order/customer_order_form_data.dart';
import 'package:cleango_buleleng/features/customer/order/customer_order_form_screen.dart';
import 'package:cleango_buleleng/features/customer/order/order_form_device_services.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_order_form_provider.dart';
import 'package:cleango_buleleng/models/draft_order.dart';
import 'package:cleango_buleleng/models/service.dart';
import 'package:cleango_buleleng/models/service_addon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeDataSource implements CustomerOrderFormDataSource {
  _FakeDataSource(this.initialData);

  final CustomerOrderFormInitialData initialData;
  final savedDrafts = <DraftOrder>[];

  @override
  Future<CustomerOrderFormInitialData> loadInitialData(
    String serviceId,
  ) async => initialData;

  @override
  Future<void> saveDraft(DraftOrder draft) async {
    savedDrafts.add(draft);
  }
}

class _FailingDataSource implements CustomerOrderFormDataSource {
  @override
  Future<CustomerOrderFormInitialData> loadInitialData(String serviceId) =>
      Future.error(StateError('network unavailable'));

  @override
  Future<void> saveDraft(DraftOrder draft) async {}
}

class _FakeConnectivityStatusSource implements ConnectivityStatusSource {
  _FakeConnectivityStatusSource(this.online);

  final bool online;

  @override
  Future<bool> currentStatus() async => online;

  @override
  Stream<bool> get statusChanges => const Stream<bool>.empty();
}

class _FakeLocationSource implements CurrentLocationSource {
  @override
  Future<({double latitude, double longitude})> currentPosition() async =>
      (latitude: -8.1167, longitude: 115.0908);

  @override
  Future<bool> openSettings(LocationSettingsTarget target) async => true;
}

class _FakePhotoSource implements OrderLocationPhotoSource {
  @override
  Future<String?> captureAndSave() async => null;

  @override
  Future<bool> exists(String filePath) async => true;

  @override
  Future<void> delete(String filePath) async {}
}

class _MemoryTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}

final _service = Service(
  id: 'service-1',
  nama: 'Bersih Rumah',
  tarifDasar: 100000,
  satuan: ServiceUnit.perOrder,
  aktif: true,
  createdAt: DateTime.utc(2026, 12, 1),
);

final _settings = CustomerOrderFormSettings(
  centerLatitude: -8.1167,
  centerLongitude: 115.0908,
  maximumRadiusKm: 10,
  minimumScheduleHours: 2,
  maximumScheduleDays: 7,
);

void main() {
  late Directory photoDirectory;
  late String photoPath;

  setUp(() async {
    photoDirectory = await Directory.systemTemp.createTemp('cleango-order-');
    photoPath = '${photoDirectory.path}${Platform.pathSeparator}photo.jpg';
    await File(photoPath).writeAsBytes([1, 2, 3]);
  });

  tearDown(() async {
    if (await photoDirectory.exists()) {
      await photoDirectory.delete(recursive: true);
    }
  });

  testWidgets('shows offline banner and disables continue while offline', (
    tester,
  ) async {
    final dataSource = _FakeDataSource(
      CustomerOrderFormInitialData(
        userId: 'customer-1',
        settings: _settings,
        addons: const [],
      ),
    );

    await tester.pumpWidget(
      _formApp(
        dataSource: dataSource,
        connectivitySource: _FakeConnectivityStatusSource(false),
        tileProvider: _MemoryTileProvider(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OfflineBanner), findsOneWidget);
    final continueButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Lanjutkan'),
    );
    expect(continueButton.onPressed, isNull);
    expect(dataSource.savedDrafts, isEmpty);
  });

  testWidgets('shows offline banner when initial data cannot load offline', (
    tester,
  ) async {
    await tester.pumpWidget(
      _formApp(
        dataSource: _FailingDataSource(),
        connectivitySource: _FakeConnectivityStatusSource(false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(
      find.textContaining('Gagal memuat data form order:'),
      findsOneWidget,
    );
    expect(find.text('Lanjutkan'), findsNothing);
  });

  testWidgets('blocks continuing when the selected pin exceeds the radius', (
    tester,
  ) async {
    final dataSource = _FakeDataSource(
      CustomerOrderFormInitialData(
        userId: 'customer-1',
        settings: _settings,
        addons: const [],
        draft: DraftOrder(
          userId: 'customer-1',
          serviceId: _service.id,
          alamat: 'Jl. Udayana No. 1',
          kecamatan: 'Buleleng',
          lat: _settings.centerLatitude + 0.2,
          lng: _settings.centerLongitude,
          jadwal: DateTime.now().add(const Duration(hours: 4)),
          fotoLokasiPath: photoPath,
        ),
      ),
    );

    await tester.pumpWidget(
      _formApp(
        dataSource: dataSource,
        connectivitySource: _FakeConnectivityStatusSource(true),
        tileProvider: _MemoryTileProvider(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Lokasi di luar jangkauan layanan.'),
      findsOneWidget,
    );
    expect(dataSource.savedDrafts, isEmpty);
  });

  testWidgets('persists and forwards a valid form including kecamatan', (
    tester,
  ) async {
    final addon = const ServiceAddon(
      id: 'addon-1',
      nama: 'Pembersihan kaca',
      harga: 25000,
      aktif: true,
    );
    final dataSource = _FakeDataSource(
      CustomerOrderFormInitialData(
        userId: 'customer-1',
        settings: _settings,
        addons: [addon],
        draft: DraftOrder(
          userId: 'customer-1',
          serviceId: _service.id,
          alamat: 'Jl. Udayana No. 1',
          kecamatan: 'Buleleng',
          lat: _settings.centerLatitude,
          lng: _settings.centerLongitude,
          jadwal: DateTime.now().add(const Duration(hours: 4)),
          addonIds: const ['addon-1'],
          fotoLokasiPath: photoPath,
        ),
      ),
    );
    OrderFormSubmission? submission;

    await tester.pumpWidget(
      _formApp(
        dataSource: dataSource,
        connectivitySource: _FakeConnectivityStatusSource(true),
        tileProvider: _MemoryTileProvider(),
        onGenerateRoute: (settings) {
          submission = settings.arguments as OrderFormSubmission;
          return MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Ringkasan order')),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Foto tersimpan: photo.jpg'), findsOneWidget);
    expect(find.textContaining('Jarak dari titik pusat:'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Lanjutkan'),
          )
          .onPressed,
      isNotNull,
    );
    expect(tester.state<FormState>(find.byType(Form)).validate(), isTrue);
    final continueButton = find.widgetWithText(ElevatedButton, 'Lanjutkan');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(dataSource.savedDrafts, hasLength(1));
    expect(submission, isNotNull);
    expect(find.text('Ringkasan order'), findsOneWidget);
    expect(submission, isNotNull);
    expect(submission!.alamat, 'Jl. Udayana No. 1');
    expect(submission!.kecamatan, 'Buleleng');
    expect(submission!.lat, _settings.centerLatitude);
    expect(submission!.lng, _settings.centerLongitude);
    expect(submission!.fotoLokasiPath, photoPath);
    expect(submission!.addons, [addon]);
    expect(dataSource.savedDrafts.single.kecamatan, 'Buleleng');
  });
}

Widget _formApp({
  required CustomerOrderFormDataSource dataSource,
  required ConnectivityStatusSource connectivitySource,
  TileProvider? tileProvider,
  RouteFactory? onGenerateRoute,
}) => ChangeNotifierProvider(
  create: (_) => CustomerOrderFormProvider(
    dataSource: dataSource,
    connectivitySource: connectivitySource,
    locationSource: _FakeLocationSource(),
    photoSource: _FakePhotoSource(),
  ),
  child: MaterialApp(
    home: CustomerOrderFormScreen(
      service: _service,
      tileProvider: tileProvider,
    ),
    onGenerateRoute: onGenerateRoute,
  ),
);
