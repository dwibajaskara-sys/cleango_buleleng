import 'package:flutter/material.dart';

import 'package:cleango_buleleng/core/config/env.dart';
import 'package:cleango_buleleng/core/local_db/database_helper.dart';
import 'package:cleango_buleleng/core/routing/app_router.dart';
import 'package:cleango_buleleng/core/theme/app_spacing.dart';
import 'package:cleango_buleleng/core/theme/app_theme.dart';
import 'package:cleango_buleleng/core/utils/formatters.dart';
import 'package:cleango_buleleng/core/utils/price_calculator.dart';
import 'package:cleango_buleleng/core/utils/validators.dart';
import 'package:cleango_buleleng/core/widgets/app_bottom_sheet.dart';
import 'package:cleango_buleleng/core/widgets/app_button.dart';
import 'package:cleango_buleleng/core/widgets/app_dialog.dart';
import 'package:cleango_buleleng/core/widgets/app_snackbar.dart';
import 'package:cleango_buleleng/core/widgets/app_text_field.dart';
import 'package:cleango_buleleng/core/widgets/empty_state.dart';
import 'package:cleango_buleleng/core/widgets/error_state.dart';
import 'package:cleango_buleleng/core/widgets/loading_state.dart';
import 'package:cleango_buleleng/core/widgets/offline_banner.dart';
import 'package:cleango_buleleng/core/widgets/order_card.dart';
import 'package:cleango_buleleng/core/widgets/refresh_button.dart';
import 'package:cleango_buleleng/core/widgets/role_badge.dart';
import 'package:cleango_buleleng/core/widgets/status_badge.dart';
import 'package:cleango_buleleng/models/order.dart';
import 'package:cleango_buleleng/models/profile.dart';
import 'package:cleango_buleleng/models/service.dart';
import 'package:cleango_buleleng/models/service_addon.dart';

void main() {
  runApp(const WidgetDemoApp());
}

class WidgetDemoApp extends StatelessWidget {
  const WidgetDemoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Demo Fondasi T04 CleanGo',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const T04DemoPage(),
  );
}

class T04DemoPage extends StatefulWidget {
  const T04DemoPage({super.key});

  @override
  State<T04DemoPage> createState() => _T04DemoPageState();
}

class _T04DemoPageState extends State<T04DemoPage> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _emailController = TextEditingController();
  final _noteController = TextEditingController();
  final _areaController = TextEditingController();
  final _durationController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String _selectedRoute = AppRoutes.customerHome;

  @override
  void dispose() {
    _addressController.dispose();
    _emailController.dispose();
    _noteController.dispose();
    _areaController.dispose();
    _durationController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    return MediaQuery(
      data: mediaQuery.copyWith(textScaler: const TextScaler.linear(1.3)),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Showcase Fondasi T04'),
          actions: [
            RefreshButton(onPressed: _simulateLoading, isLoading: _isLoading),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const OfflineBanner(),
            const SizedBox(height: AppSpacing.lg),
            _section('Status dan peran', [
              Text(
                'Sembilan status tersimpan, fallback, dan badge peran.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  ...OrderStatus.values.map(
                    (status) => StatusBadge(status: status),
                  ),
                  const StatusBadge.unknown(),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  RoleBadge(role: ProfileRole.mitra),
                  RoleBadge(role: ProfileRole.admin),
                  RoleBadge(role: ProfileRole.pelanggan),
                ],
              ),
            ]),
            _section('Kartu pesanan', [
              OrderCard(
                status: OrderStatus.menungguMitra,
                formattedDate: Formatters.dateTime(
                  DateTime.utc(2026, 12, 18, 9),
                ),
                serviceName:
                    'Layanan kebersihan dengan nama panjang untuk menguji '
                    'ellipsis pada layar sempit',
                formattedPrice: Formatters.rupiah(60000),
                showDistance: true,
                formattedDistance: Formatters.distance(2.4),
                onTap: () => AppSnackBar.showSuccess(
                  context,
                  'Kartu dengan jarak dipilih.',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              OrderCard(
                status: OrderStatus.selesai,
                formattedDate: Formatters.date(DateTime.utc(2026, 12, 18)),
                serviceName: 'Kartu pelanggan tanpa jarak',
                formattedPrice: Formatters.rupiah(90000),
                showDistance: false,
                onTap: () => AppSnackBar.showSuccess(
                  context,
                  'Kartu tanpa jarak dipilih.',
                ),
              ),
            ]),
            _section('Tombol dan state', [
              if (_isLoading)
                const SizedBox(
                  height: 160,
                  child: LoadingState(message: 'Simulasi memuat data...'),
                ),
              AppButton(
                label: 'Simulasikan loading',
                icon: Icons.refresh,
                fullWidth: true,
                isLoading: _isLoading,
                onPressed: _simulateLoading,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Tombol disabled',
                fullWidth: true,
                onPressed: null,
              ),
              const SizedBox(height: AppSpacing.md),
              EmptyState(
                icon: Icons.inbox_outlined,
                title: 'Belum ada pesanan',
                message: 'Contoh tampilan saat data masih kosong.',
                actionLabel: 'Muat ulang',
                onAction: _simulateLoading,
              ),
              ErrorState(
                message: 'Contoh pesan gagal memuat data.',
                onRetry: _simulateLoading,
              ),
            ]),
            _section('Validasi form', [
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Alamat (10–200 karakter)',
                      hintText: 'Masukkan alamat lengkap',
                      controller: _addressController,
                      validator: Validators.address,
                      keyboardType: TextInputType.streetAddress,
                      textInputAction: TextInputAction.next,
                      maxLength: 201,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Email',
                      hintText: 'nama@contoh.id',
                      controller: _emailController,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      maxLength: 254,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Catatan (maksimal 200 karakter)',
                      hintText: 'Opsional',
                      controller: _noteController,
                      validator: Validators.optionalNote,
                      maxLength: 201,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Luas (1–500 m²)',
                      hintText: 'Contoh: 20',
                      controller: _areaController,
                      validator: (value) => Validators.integerInRange(
                        value,
                        minimum: 1,
                        maximum: 500,
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 3,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Durasi (1–8 jam)',
                      hintText: 'Contoh: 3',
                      controller: _durationController,
                      validator: (value) => Validators.integerInRange(
                        value,
                        minimum: 1,
                        maximum: 8,
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      label: 'Contoh kata sandi',
                      hintText: 'Teks disamarkan',
                      controller: _passwordController,
                      obscureText: true,
                      maxLength: 32,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _scheduleExamples(),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Validasi form',
                      fullWidth: true,
                      onPressed: _validateForm,
                    ),
                  ],
                ),
              ),
            ]),
            _section('Format waktu dan kalkulasi harga', [
              _infoRow(
                'Tanggal dan waktu WITA',
                Formatters.dateTime(DateTime.utc(2026, 12, 18, 9)),
              ),
              _infoRow('Jarak', Formatters.distance(2.4)),
              const Divider(),
              _priceExample('Per order', _service(ServiceUnit.perOrder, 90000)),
              _priceExample(
                'Per m² (20 m²)',
                _service(ServiceUnit.perM2, 5000),
                luasM2: 20,
              ),
              _priceExample(
                'Per jam (3 jam)',
                _service(ServiceUnit.perJam, 40000),
                durasiJam: 3,
              ),
              _priceExample(
                'Per order + add-on Rp10.000',
                _service(ServiceUnit.perOrder, 90000),
                addOns: const [
                  ServiceAddon(
                    id: 'addon-demo',
                    nama: 'Add-on demo',
                    harga: 10000,
                    aktif: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppButton(
                    label: 'Tes luas 0',
                    variant: AppButtonVariant.secondary,
                    onPressed: () =>
                        _testInvalidPrice(unit: ServiceUnit.perM2, luasM2: 0),
                  ),
                  AppButton(
                    label: 'Tes durasi 9',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _testInvalidPrice(
                      unit: ServiceUnit.perJam,
                      durasiJam: 9,
                    ),
                  ),
                ],
              ),
            ]),
            _section('Model dan konfigurasi', [
              _infoRow(
                'Service.fromJson',
                '${_serviceFromJson().nama} · '
                    '${Formatters.rupiah(_serviceFromJson().tarifDasar)} · '
                    '${_serviceFromJson().satuan.toJson()}',
              ),
              _infoRow(
                'Enum OrderStatus',
                OrderStatus.fromJson('menunggu_mitra').toJson(),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Tes status tidak dikenal',
                variant: AppButtonVariant.secondary,
                onPressed: _testUnknownStatus,
              ),
              const SizedBox(height: AppSpacing.md),
              _infoRow(
                'SUPABASE_URL tersedia',
                Env.supabaseUrl.trim().isNotEmpty ? 'Ya' : 'Belum',
              ),
              _infoRow(
                'SUPABASE_ANON_KEY tersedia',
                Env.supabaseAnonKey.trim().isNotEmpty ? 'Ya' : 'Belum',
              ),
              const SizedBox(height: AppSpacing.sm),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Skema SQLite (teks saja)'),
                children: [
                  SelectableText(DatabaseHelper.draftOrderTableSql.trim()),
                  const SizedBox(height: AppSpacing.md),
                  SelectableText(DatabaseHelper.historyCacheTableSql.trim()),
                ],
              ),
            ]),
            _section('Dialog, bottom sheet, snackbar', [
              AppButton(
                label: 'Buka dialog danger',
                variant: AppButtonVariant.danger,
                fullWidth: true,
                onPressed: _showCancelDialog,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Buka bottom sheet',
                variant: AppButtonVariant.secondary,
                fullWidth: true,
                onPressed: _showBottomSheet,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppButton(
                    label: 'Snackbar sukses',
                    onPressed: () => AppSnackBar.showSuccess(
                      context,
                      'Perubahan berhasil disimpan.',
                    ),
                  ),
                  AppButton(
                    label: 'Snackbar gagal',
                    variant: AppButtonVariant.danger,
                    onPressed: () => AppSnackBar.showError(
                      context,
                      'Data belum berhasil disimpan.',
                    ),
                  ),
                ],
              ),
            ]),
            _section('Named route dan role guard', [
              Text(
                'Pilih salah satu dari 22 placeholder route untuk '
                'memeriksa navigasi dan tombol kembali.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppButton(
                    label: 'Role pelanggan',
                    variant: AppButtonVariant.text,
                    onPressed: () => _openRoleHome(ProfileRole.pelanggan),
                  ),
                  AppButton(
                    label: 'Role mitra',
                    variant: AppButtonVariant.text,
                    onPressed: () => _openRoleHome(ProfileRole.mitra),
                  ),
                  AppButton(
                    label: 'Role admin',
                    variant: AppButtonVariant.text,
                    onPressed: () => _openRoleHome(ProfileRole.admin),
                  ),
                  AppButton(
                    label: 'Profil kosong',
                    variant: AppButtonVariant.text,
                    onPressed: () => _openRoleHome(null),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButton<String>(
                value: _selectedRoute,
                isExpanded: true,
                items: AppRouter.routes.keys
                    .map(
                      (route) => DropdownMenuItem(
                        value: route,
                        child: Text(
                          route,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (route) {
                  if (route != null) {
                    setState(() => _selectedRoute = route);
                  }
                },
              ),
              AppButton(
                label: 'Buka route terpilih',
                fullWidth: true,
                onPressed: () =>
                    Navigator.of(context).pushNamed(_selectedRoute),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Tes route tidak dikenal',
                variant: AppButtonVariant.secondary,
                fullWidth: true,
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamed('/route-demo-tidak-dikenal'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    ),
  );

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(value, textAlign: TextAlign.end)),
      ],
    ),
  );

  Widget _priceExample(
    String label,
    Service service, {
    int? luasM2,
    int? durasiJam,
    Iterable<ServiceAddon> addOns = const [],
  }) {
    final price = PriceCalculator.calculate(
      service: service,
      luasM2: luasM2,
      durasiJam: durasiJam,
      addOns: addOns,
      biayaJarakMaks: 20000,
    );
    return _infoRow(
      label,
      '${Formatters.rupiah(price.estimasiHarga)} · '
      'maks. ${Formatters.rupiah(price.totalMaksimal)}',
    );
  }

  Widget _scheduleExamples() {
    final now = DateTime(2026, 12, 18, 12);
    String result(DateTime value) =>
        Validators.scheduledAt(
              value,
              now: now,
              minimumHours: 3,
              maximumDays: 5,
            ) ==
            null
        ? 'Diterima'
        : 'Ditolak';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Jadwal contoh (parameter: minimum 3 jam, maksimum 5 hari)',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        _infoRow(
          'Batas bawah tepat 3 jam',
          result(now.add(const Duration(hours: 3))),
        ),
        _infoRow(
          'Kurang dari batas bawah',
          result(now.add(const Duration(hours: 2, minutes: 59))),
        ),
        _infoRow(
          'Batas atas tepat 5 hari',
          result(now.add(const Duration(days: 5))),
        ),
        _infoRow(
          'Melewati batas atas',
          result(now.add(const Duration(days: 5, minutes: 1))),
        ),
      ],
    );
  }

  Service _service(ServiceUnit unit, int tariff) => Service(
    id: 'service-demo-${unit.name}',
    nama: 'Layanan demo',
    tarifDasar: tariff,
    satuan: unit,
    aktif: true,
    createdAt: DateTime.utc(2026, 12, 18),
  );

  Service _serviceFromJson() => Service.fromJson({
    'id': 'service-demo',
    'nama': 'Bersih Rumah',
    'tarif_dasar': 90000.0,
    'satuan': 'per_order',
    'aktif': true,
    'created_at': '2026-12-18T09:00:00Z',
  });

  Future<void> _simulateLoading() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _isLoading = false);
    AppSnackBar.showSuccess(context, 'Simulasi selesai.');
  }

  void _validateForm() {
    final valid = _formKey.currentState?.validate() ?? false;
    if (valid) {
      AppSnackBar.showSuccess(context, 'Semua input valid.');
    } else {
      AppSnackBar.showError(context, 'Periksa kembali input yang ditandai.');
    }
  }

  void _testInvalidPrice({
    required ServiceUnit unit,
    int? luasM2,
    int? durasiJam,
  }) {
    try {
      PriceCalculator.calculate(
        service: _service(unit, 5000),
        luasM2: luasM2,
        durasiJam: durasiJam,
        biayaJarakMaks: 20000,
      );
      AppSnackBar.showSuccess(context, 'Input diterima.');
    } on ArgumentError {
      AppSnackBar.showError(context, 'Input tidak valid berhasil ditolak.');
    }
  }

  void _testUnknownStatus() {
    try {
      OrderStatus.fromJson('status-demo-tidak-dikenal');
      AppSnackBar.showSuccess(context, 'Status diterima.');
    } on FormatException {
      AppSnackBar.showError(context, 'Parser menolak status tak dikenal.');
    }
  }

  void _openRoleHome(ProfileRole? role) {
    final profile = role == null
        ? null
        : Profile(
            id: 'profile-demo',
            role: role,
            nama: 'Pengguna demo',
            isVerified: true,
            isOnline: false,
            isSuspended: false,
            ratingRata: 0,
            createdAt: DateTime.utc(2026, 12, 18),
          );
    Navigator.of(context).pushNamed(AppRouter.homeRouteForProfile(profile));
  }

  Future<void> _showCancelDialog() async {
    final confirmed = await AppDialog.show(
      context: context,
      title: 'Batalkan pesanan demo?',
      message: 'Ini hanya dialog contoh; tidak ada pesanan yang diubah.',
      confirmLabel: 'Ya, batalkan',
      isDanger: true,
    );
    if (!mounted) return;
    AppSnackBar.showSuccess(
      context,
      confirmed ? 'Konfirmasi dipilih.' : 'Aksi dibatalkan.',
    );
  }

  Future<void> _showBottomSheet() async {
    await AppBottomSheet.show<void>(
      context: context,
      title: 'Konten demo',
      child: const Text('Bottom sheet dapat menampung konten bebas.'),
    );
  }
}
