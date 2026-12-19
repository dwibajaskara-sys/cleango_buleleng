import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/refresh_button.dart';
import '../../../models/mitra_document.dart';
import '../../../models/profile.dart';
import '../provider/admin_verify_mitra_provider.dart';
import '../widgets/admin_navigation_drawer.dart';
import 'admin_verify_item.dart';

/// Screen 19 - Admin: Verifikasi Mitra.
///
/// Menampilkan daftar pengajuan dokumen mitra (filter menunggu/approved/
/// rejected), detail dokumen (KTP, foto diri via signed URL), tombol
/// Setujui/Tolak (hanya untuk dokumen menunggu), dan tombol Suspend/Aktifkan
/// mitra.
///
/// Screen TIDAK memanggil Supabase; semua lewat Provider.
class AdminVerifyMitraScreen extends StatefulWidget {
  const AdminVerifyMitraScreen({super.key});

  @override
  State<AdminVerifyMitraScreen> createState() => _AdminVerifyMitraScreenState();
}

class _AdminVerifyMitraScreenState extends State<AdminVerifyMitraScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminVerifyMitraProvider>().load();
    });
  }

  Future<void> _onRefresh() async {
    final provider = context.read<AdminVerifyMitraProvider>();
    await provider.refresh();
    if (!mounted) return;
    final err = provider.errorMessage;
    if (err != null) AppSnackBar.showError(context, err);
  }

  Future<void> _onApprove(AdminVerifyItem item) async {
    final provider = context.read<AdminVerifyMitraProvider>();
    final ok = await AppDialog.show(
      context: context,
      title: 'Setujui Dokumen',
      message:
          'Setujui dokumen verifikasi ${item.mitra?.nama ?? 'mitra'}? '
          'Akun mitra akan terverifikasi dan dapat menerima order.',
      confirmLabel: 'Setujui',
    );
    if (!ok || !mounted) return;
    final success = await provider.approve(item.doc.id);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Dokumen disetujui.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menyetujui dokumen.',
      );
    }
  }

  Future<void> _onReject(AdminVerifyItem item) async {
    final alasan = await _promptRejectReason();
    if (alasan == null || !mounted) return;
    final provider = context.read<AdminVerifyMitraProvider>();
    final success = await provider.reject(item.doc.id, alasan);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Dokumen ditolak.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menolak dokumen.',
      );
    }
  }

  Future<String?> _promptRejectReason() async {
    final controller = TextEditingController();
    String? error;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tolak Dokumen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alasan penolakan wajib diisi dan akan ditampilkan '
                'kepada mitra.',
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: controller,
                maxLines: 3,
                maxLength: 200,
                onChanged: (_) => setDialogState(() => error = null),
                decoration: const InputDecoration(
                  hintText:
                      'Contoh: foto KTP buram, data rekening tidak sesuai',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  error!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Batal'),
            ),
            AppButton(
              label: 'Tolak',
              variant: AppButtonVariant.danger,
              onPressed: () {
                final text = controller.text.trim();
                if (Validators.requiredField(text) != null) {
                  setDialogState(() => error = 'Alasan penolakan wajib diisi.');
                  return;
                }
                Navigator.of(dialogContext).pop(text);
              },
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _onSuspend(Profile mitra) async {
    final provider = context.read<AdminVerifyMitraProvider>();
    final ok = await AppDialog.show(
      context: context,
      title: 'Tangguhkan Mitra',
      message:
          'Tangguhkan ${mitra.nama}? Mitra tidak dapat menerima order sampai '
          'diaktifkan kembali.',
      confirmLabel: 'Tangguhkan',
      isDanger: true,
    );
    if (!ok || !mounted) return;
    final success = await provider.suspendMitra(mitra.id);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Mitra ditangguhkan.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal menangguhkan mitra.',
      );
    }
  }

  Future<void> _onActivate(Profile mitra) async {
    final provider = context.read<AdminVerifyMitraProvider>();
    final ok = await AppDialog.show(
      context: context,
      title: 'Aktifkan Mitra',
      message: 'Aktifkan kembali ${mitra.nama}?',
      confirmLabel: 'Aktifkan',
    );
    if (!ok || !mounted) return;
    final success = await provider.activateMitra(mitra.id);
    if (!mounted) return;
    if (success) {
      AppSnackBar.showSuccess(context, 'Mitra diaktifkan kembali.');
    } else {
      AppSnackBar.showError(
        context,
        provider.errorMessage ?? 'Gagal mengaktifkan mitra.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminVerifyMitraProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Mitra'),
        actions: [
          RefreshButton(
            onPressed: _onRefresh,
            isLoading: provider.isRefreshing,
          ),
        ],
      ),
      drawer: const AdminNavigationDrawer(
        currentRoute: AppRoutes.adminVerifyMitra,
      ),
      body: SafeArea(child: _buildBody(provider)),
    );
  }

  Widget _buildBody(AdminVerifyMitraProvider provider) {
    if (provider.state == AdminVerifyMitraViewState.loading) {
      return const LoadingState(message: 'Memuat pengajuan mitra...');
    }
    if (provider.state == AdminVerifyMitraViewState.error) {
      return ErrorState(
        message:
            provider.errorMessage ??
            'Gagal memuat data verifikasi mitra. Periksa koneksi Anda.',
        onRetry: () => context.read<AdminVerifyMitraProvider>().load(),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: _AdminVerifyWelcomeCard(
            waitingCount: provider.countFor(AdminVerifyFilter.menunggu),
          ),
        ),
        _buildFilterTabs(provider),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _onRefresh,
            child: _buildList(provider),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterTabs(AdminVerifyMitraProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          _filterChip(provider, AdminVerifyFilter.menunggu, 'Menunggu'),
          const SizedBox(width: AppSpacing.sm),
          _filterChip(provider, AdminVerifyFilter.approved, 'Disetujui'),
          const SizedBox(width: AppSpacing.sm),
          _filterChip(provider, AdminVerifyFilter.rejected, 'Ditolak'),
        ],
      ),
    );
  }

  Widget _filterChip(
    AdminVerifyMitraProvider provider,
    AdminVerifyFilter f,
    String label,
  ) {
    final active = provider.filter == f;
    final count = provider.countFor(f);
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: () => provider.setFilter(f),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primaryAction.withValues(alpha: 0.12)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: active ? AppColors.primaryAction : AppColors.divider,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: active
                      ? AppColors.primaryAction
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: active
                      ? AppColors.primaryAction
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(AdminVerifyMitraProvider provider) {
    final items = provider.items;
    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          AspectRatio(
            aspectRatio: 1.2,
            child: EmptyState(
              icon: Icons.inbox_outlined,
              title: _emptyTitle(provider.filter),
              message: _emptyMessage(provider.filter),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) => _buildItemCard(provider, items[index]),
    );
  }

  String _emptyTitle(AdminVerifyFilter f) => switch (f) {
    AdminVerifyFilter.menunggu => 'Tidak Ada Pengajuan Menunggu',
    AdminVerifyFilter.approved => 'Belum Ada Dokumen Disetujui',
    AdminVerifyFilter.rejected => 'Belum Ada Dokumen Ditolak',
  };

  String _emptyMessage(AdminVerifyFilter f) => switch (f) {
    AdminVerifyFilter.menunggu =>
      'Semua pengajuan dokumen mitra sudah ditinjau.',
    AdminVerifyFilter.approved =>
      'Dokumen mitra yang disetujui akan tampil di sini.',
    AdminVerifyFilter.rejected =>
      'Dokumen mitra yang ditolak akan tampil di sini.',
  };

  Widget _buildItemCard(
    AdminVerifyMitraProvider provider,
    AdminVerifyItem item,
  ) {
    final doc = item.doc;
    final mitra = item.mitra;
    final isProcessingDoc = provider.processingDocId == doc.id;
    final isProcessingMitra =
        mitra != null && provider.processingMitraId == mitra.id;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _showDetailSheet(provider, item),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: AppColors.primaryAction,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mitra?.nama ?? 'Data mitra tidak tersedia',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Diajukan ${Formatters.dateTime(doc.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _docStatusBadge(doc.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (mitra != null) ...[
                Text(
                  mitra.areaLayanan == null || mitra.areaLayanan!.isEmpty
                      ? 'Area layanan belum diisi'
                      : 'Area: ${mitra.areaLayanan}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (doc.status == MitraDocumentStatus.rejected &&
                  doc.catatanAdmin != null &&
                  doc.catatanAdmin!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Alasan ditolak: ${doc.catatanAdmin}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.statusCancelled),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              // Tombol aksi dokumen (hanya untuk status menunggu)
              if (doc.status == MitraDocumentStatus.menunggu)
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Setujui',
                        variant: AppButtonVariant.primary,
                        onPressed: isProcessingDoc
                            ? null
                            : () => _onApprove(item),
                        isLoading: isProcessingDoc,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Tolak',
                        variant: AppButtonVariant.danger,
                        onPressed: isProcessingDoc
                            ? null
                            : () => _onReject(item),
                      ),
                    ),
                  ],
                ),
              // Tombol suspend/aktifkan mitra (kalau profil mitra ada)
              if (mitra != null) ...[
                const SizedBox(height: AppSpacing.sm),
                if (mitra.isSuspended)
                  AppButton(
                    label: 'Aktifkan Mitra',
                    variant: AppButtonVariant.secondary,
                    onPressed: isProcessingMitra
                        ? null
                        : () => _onActivate(mitra),
                    isLoading: isProcessingMitra,
                    fullWidth: true,
                  )
                else
                  AppButton(
                    label: 'Tangguhkan Mitra',
                    variant: AppButtonVariant.text,
                    onPressed: isProcessingMitra
                        ? null
                        : () => _onSuspend(mitra),
                    fullWidth: true,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _docStatusBadge(MitraDocumentStatus status) {
    final (label, color, bg) = switch (status) {
      MitraDocumentStatus.menunggu => (
        'Menunggu',
        AppColors.statusWaiting,
        AppColors.statusWaitingBackground,
      ),
      MitraDocumentStatus.approved => (
        'Disetujui',
        AppColors.statusSuccess,
        AppColors.statusSuccessBackground,
      ),
      MitraDocumentStatus.rejected => (
        'Ditolak',
        AppColors.statusCancelled,
        AppColors.statusCancelledBackground,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  Future<void> _showDetailSheet(
    AdminVerifyMitraProvider provider,
    AdminVerifyItem item,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _DetailSheet(item: item, provider: provider),
    );
  }
}

class _AdminVerifyWelcomeCard extends StatelessWidget {
  const _AdminVerifyWelcomeCard({required this.waitingCount});

  final int waitingCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryAction,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.primaryAction,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'PANEL ADMIN',
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Kelola pengajuan mitra',
            style: textTheme.headlineSmall?.copyWith(
              color: AppColors.background,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Tinjau dokumen dengan cermat untuk menjaga layanan tetap tepercaya.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.background),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Container(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColors.primaryAction,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Menunggu ditinjau',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
              Container(
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$waitingCount',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryAction,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet detail dokumen. Memuat signed URL KTP & foto diri lewat
/// Provider.
class _DetailSheet extends StatefulWidget {
  const _DetailSheet({required this.item, required this.provider});

  final AdminVerifyItem item;
  final AdminVerifyMitraProvider provider;

  @override
  State<_DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<_DetailSheet> {
  String? _ktpUrl;
  String? _diriUrl;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final urls = await widget.provider.loadDocumentUrls(widget.item.doc);
      if (!mounted) return;
      setState(() {
        _ktpUrl = urls.ktp;
        _diriUrl = urls.diri;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat dokumen. Periksa koneksi Anda.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.item.doc;
    final mitra = widget.item.mitra;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Detail Dokumen',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            _kv('Mitra', mitra?.nama ?? 'Data mitra tidak tersedia'),
            if (mitra?.noHp != null) _kv('No HP', mitra!.noHp!),
            if (mitra?.email != null) _kv('Email', mitra!.email!),
            if (mitra?.areaLayanan != null)
              _kv('Area layanan', mitra!.areaLayanan!),
            if (mitra?.rekeningBank != null)
              _kv(
                'Rekening',
                '${mitra!.rekeningBank} ${mitra.rekeningNo ?? ''} '
                    'a.n. ${mitra.rekeningNama ?? '-'}',
              ),
            if (doc.keahlian != null && doc.keahlian!.isNotEmpty)
              _kv('Keahlian', doc.keahlian!),
            _kv('Status', doc.status.toJson()),
            if (doc.catatanAdmin != null && doc.catatanAdmin!.isNotEmpty)
              _kv('Catatan admin', doc.catatanAdmin!),
            const SizedBox(height: AppSpacing.lg),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              ErrorState(message: _error!, onRetry: _load)
            else ...[
              Text('Foto KTP', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: AppSpacing.xs),
              _docImage(_ktpUrl),
              const SizedBox(height: AppSpacing.lg),
              Text('Foto Diri', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: AppSpacing.xs),
              _docImage(_diriUrl),
            ],
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _kv(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );

  Widget _docImage(String? url) {
    if (url == null) {
      return AspectRatio(
        aspectRatio: 4 / 3,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: const Text('Dokumen tidak tersedia'),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Image.network(
          url,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => ColoredBox(
            color: AppColors.surface,
            child: const Center(child: Text('Dokumen tidak dapat dimuat')),
          ),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const ColoredBox(
              color: AppColors.surface,
              child: Center(child: CircularProgressIndicator()),
            );
          },
        ),
      ),
    );
  }
}
