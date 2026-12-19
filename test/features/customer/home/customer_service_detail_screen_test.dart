import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/widgets/app_button.dart';
import 'package:cleango_buleleng/features/customer/home/customer_service_detail_screen.dart';
import 'package:cleango_buleleng/features/customer/repository/customer_service_detail_repository.dart';
import 'package:cleango_buleleng/features/customer/provider/customer_service_detail_provider.dart';
import 'package:cleango_buleleng/models/service.dart';
import 'package:cleango_buleleng/models/service_addon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows service details and active add-on prices', (tester) async {
    final service = _service();
    final dataSource = _FakeServiceDetailDataSource(addons: [_addon()]);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerServiceDetailProvider(dataSource),
        child: MaterialApp(home: CustomerServiceDetailScreen(service: service)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bersih Rumah'), findsOneWidget);
    expect(find.text('Layanan bersih rumah harian.'), findsOneWidget);
    expect(find.text('Rp40.000 per jam'), findsOneWidget);
    expect(find.text('Kulkas'), findsOneWidget);
    expect(find.text('+Rp30.000'), findsOneWidget);
  });

  testWidgets('passes selected service to the order form', (tester) async {
    final service = _service();

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerServiceDetailProvider(
          _FakeServiceDetailDataSource(addons: const []),
        ),
        child: MaterialApp(
          home: CustomerServiceDetailScreen(service: service),
          onGenerateRoute: (settings) {
            if (settings.name == AppRoutes.orderForm) {
              final selectedService = settings.arguments! as Service;
              return MaterialPageRoute<void>(
                builder: (_) => Text('Form ${selectedService.nama}'),
              );
            }
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada add-on'), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();

    expect(find.text('Form Bersih Rumah'), findsOneWidget);
  });

  testWidgets('shows add-on errors and retries loading', (tester) async {
    final dataSource = _FakeServiceDetailDataSource(
      addons: [_addon()],
      failFirstLoad: true,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerServiceDetailProvider(dataSource),
        child: MaterialApp(
          home: CustomerServiceDetailScreen(service: _service()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Koneksi terputus'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(dataSource.loadCount, 2);
    expect(find.text('Kulkas'), findsOneWidget);
  });

  testWidgets('keeps existing add-ons visible and reports refresh errors', (
    tester,
  ) async {
    final dataSource = _FakeServiceDetailDataSource(
      addons: [_addon()],
      failOnLoadNumbers: {2},
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CustomerServiceDetailProvider(dataSource),
        child: MaterialApp(
          home: CustomerServiceDetailScreen(service: _service()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kulkas'), findsOneWidget);
    await tester.tap(find.byTooltip('Segarkan'));
    await tester.pumpAndSettle();

    expect(dataSource.loadCount, 2);
    expect(find.text('Kulkas'), findsOneWidget);
    expect(find.textContaining('Gagal memperbarui add-on:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeServiceDetailDataSource implements CustomerServiceDetailDataSource {
  _FakeServiceDetailDataSource({
    required this.addons,
    this.failFirstLoad = false,
    this.failOnLoadNumbers = const {},
  });

  final List<ServiceAddon> addons;
  final bool failFirstLoad;
  final Set<int> failOnLoadNumbers;
  int loadCount = 0;

  @override
  Future<List<ServiceAddon>> loadActiveAddons() async {
    loadCount++;
    if ((failFirstLoad && loadCount == 1) ||
        failOnLoadNumbers.contains(loadCount)) {
      throw StateError('Koneksi terputus');
    }
    return addons;
  }
}

Service _service() => Service(
  id: 'service-2',
  nama: 'Bersih Rumah',
  deskripsi: 'Layanan bersih rumah harian.',
  tarifDasar: 40000,
  satuan: ServiceUnit.perJam,
  aktif: true,
  createdAt: DateTime.utc(2026, 12, 19),
);

ServiceAddon _addon() => const ServiceAddon(
  id: 'addon-1',
  nama: 'Kulkas',
  harga: 30000,
  aktif: true,
);
