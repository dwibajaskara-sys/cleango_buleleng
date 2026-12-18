import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../models/draft_order.dart';
import '../../../models/service.dart';
import '../../../models/service_addon.dart';
import 'customer_order_form_data.dart';
import 'order_form_device_services.dart';

class CustomerOrderFormScreen extends StatefulWidget {
  const CustomerOrderFormScreen({
    super.key,
    required this.service,
    required this.dataSource,
    required this.connectivitySource,
    required this.locationSource,
    required this.photoSource,
    this.tileProvider,
  });

  final Service service;
  final CustomerOrderFormDataSource dataSource;
  final ConnectivityStatusSource connectivitySource;
  final CurrentLocationSource locationSource;
  final OrderLocationPhotoSource photoSource;
  final TileProvider? tileProvider;

  @override
  State<CustomerOrderFormScreen> createState() =>
      _CustomerOrderFormScreenState();
}

class _CustomerOrderFormScreenState extends State<CustomerOrderFormScreen> {
  late Future<CustomerOrderFormInitialData> _initialData;
  StreamSubscription<bool>? _connectivitySubscription;
  bool? _isOnline;
  String? _connectivityError;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _connectivitySubscription = widget.connectivitySource.statusChanges.listen(
      _updateConnectivity,
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) {
          return;
        }
        setState(() {
          _connectivityError = 'Gagal memantau koneksi: $error';
          _isOnline = null;
        });
      },
    );
    unawaited(_refreshConnectivity());
  }

  @override
  void dispose() {
    unawaited(_connectivitySubscription?.cancel());
    super.dispose();
  }

  void _loadInitialData() {
    _initialData = widget.dataSource.loadInitialData(widget.service.id);
  }

  void _retryLoading() {
    setState(_loadInitialData);
  }

  Future<void> _refreshConnectivity() async {
    try {
      _updateConnectivity(await widget.connectivitySource.currentStatus());
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _connectivityError = 'Gagal memeriksa koneksi: $error';
        _isOnline = null;
      });
    }
  }

  void _updateConnectivity(bool isOnline) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isOnline = isOnline;
      _connectivityError = null;
    });
  }

  Widget _buildLoadState(Widget content) {
    return Scaffold(
      appBar: const _OrderFormAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            if (_isOnline == false) const OfflineBanner(),
            if (_connectivityError != null)
              MaterialBanner(
                content: Text(_connectivityError!),
                actions: [
                  TextButton(
                    onPressed: _refreshConnectivity,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CustomerOrderFormInitialData>(
      future: _initialData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadState(
            const LoadingState(message: 'Memuat data form order...'),
          );
        }
        if (snapshot.hasError) {
          return _buildLoadState(
            ErrorState(
              message: 'Gagal memuat data form order: ${snapshot.error}',
              onRetry: _retryLoading,
            ),
          );
        }
        if (!snapshot.hasData) {
          return _buildLoadState(
            ErrorState(
              message: 'Data form order tidak tersedia.',
              onRetry: _retryLoading,
            ),
          );
        }

        return _LoadedCustomerOrderForm(
          service: widget.service,
          initialData: snapshot.data!,
          dataSource: widget.dataSource,
          connectivitySource: widget.connectivitySource,
          locationSource: widget.locationSource,
          photoSource: widget.photoSource,
          tileProvider: widget.tileProvider,
        );
      },
    );
  }
}

class _LoadedCustomerOrderForm extends StatefulWidget {
  const _LoadedCustomerOrderForm({
    required this.service,
    required this.initialData,
    required this.dataSource,
    required this.connectivitySource,
    required this.locationSource,
    required this.photoSource,
    required this.tileProvider,
  });

  final Service service;
  final CustomerOrderFormInitialData initialData;
  final CustomerOrderFormDataSource dataSource;
  final ConnectivityStatusSource connectivitySource;
  final CurrentLocationSource locationSource;
  final OrderLocationPhotoSource photoSource;
  final TileProvider? tileProvider;

  @override
  State<_LoadedCustomerOrderForm> createState() =>
      _LoadedCustomerOrderFormState();
}

class _LoadedCustomerOrderFormState extends State<_LoadedCustomerOrderForm> {
  final _formKey = GlobalKey<FormState>();
  final _scheduleFieldKey = GlobalKey<FormFieldState<DateTime>>();
  final _mapController = MapController();
  final _addressController = TextEditingController();
  final _districtController = TextEditingController();
  final _noteController = TextEditingController();
  final _factorController = TextEditingController();
  final Set<String> _selectedAddonIds = {};
  final Set<String> _obsoletePhotoPaths = {};

  StreamSubscription<bool>? _connectivitySubscription;
  Future<void> _draftSaveQueue = Future<void>.value();
  Timer? _draftSaveTimer;
  LatLng? _selectedPoint;
  DateTime? _schedule;
  String? _photoPath;
  String? _draftError;
  String? _photoError;
  String? _locationError;
  String? _connectivityError;
  bool? _isOnline;
  bool _isCapturingPhoto = false;
  bool _isGettingLocation = false;
  bool _isSubmitting = false;

  CustomerOrderFormSettings get _settings => widget.initialData.settings;

  @override
  void initState() {
    super.initState();
    final draft = widget.initialData.draft;
    _addressController.text = draft?.alamat ?? '';
    _districtController.text = draft?.kecamatan ?? '';
    _noteController.text = draft?.catatan ?? '';
    _factorController.text = draft?.faktorSatuan?.toString() ?? '';
    _schedule = draft?.jadwal?.toLocal();
    _photoPath = draft?.fotoLokasiPath;
    final availableAddonIds = widget.initialData.addons
        .map((addon) => addon.id)
        .toSet();
    _selectedAddonIds.addAll(
      (draft?.addonIds ?? const []).where(availableAddonIds.contains),
    );

    final latitude = draft?.lat;
    final longitude = draft?.lng;
    if (latitude != null &&
        longitude != null &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180) {
      _selectedPoint = LatLng(latitude, longitude);
    } else if (latitude != null || longitude != null) {
      _locationError = 'Lokasi di draft tidak valid. Pilih pin lokasi lagi.';
    }

    _connectivitySubscription = widget.connectivitySource.statusChanges.listen(
      _updateConnectivity,
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) {
          return;
        }
        setState(() {
          _connectivityError = 'Gagal memantau koneksi: $error';
          _isOnline = null;
        });
      },
    );
    unawaited(_refreshConnectivity());
    unawaited(_checkRestoredPhoto());
  }

  @override
  void dispose() {
    if (_draftSaveTimer?.isActive ?? false) {
      _draftSaveTimer?.cancel();
      unawaited(_saveDraft(_buildDraft()));
    }
    unawaited(_connectivitySubscription?.cancel());
    _addressController.dispose();
    _districtController.dispose();
    _noteController.dispose();
    _factorController.dispose();
    super.dispose();
  }

  Future<void> _refreshConnectivity() async {
    try {
      final isOnline = await widget.connectivitySource.currentStatus();
      _updateConnectivity(isOnline);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _connectivityError = 'Gagal memeriksa koneksi: $error';
        _isOnline = null;
      });
    }
  }

  void _updateConnectivity(bool isOnline) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isOnline = isOnline;
      _connectivityError = null;
    });
  }

  Future<void> _checkRestoredPhoto() async {
    final restoredPath = _photoPath;
    if (restoredPath == null) {
      return;
    }

    try {
      if (await widget.photoSource.exists(restoredPath) || !mounted) {
        return;
      }
      setState(() {
        _photoPath = null;
        _photoError = 'Foto di draft tidak ditemukan. Silakan ambil ulang.';
      });
      _scheduleDraftSave();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _photoError = 'Gagal memeriksa foto draft: $error';
      });
    }
  }

  DraftOrder _buildDraft() {
    return DraftOrder(
      userId: widget.initialData.userId,
      serviceId: widget.service.id,
      alamat: _addressController.text,
      kecamatan: _districtController.text,
      lat: _selectedPoint?.latitude,
      lng: _selectedPoint?.longitude,
      jadwal: _schedule,
      catatan: _noteController.text,
      faktorSatuan: double.tryParse(_factorController.text),
      addonIds: _selectedAddonIds.toList(growable: false),
      fotoLokasiPath: _photoPath,
    );
  }

  void _scheduleDraftSave() {
    final draft = _buildDraft();
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_saveDraft(draft));
    });
  }

  Future<bool> _saveDraft(DraftOrder draft) async {
    final save = _draftSaveQueue.then(
      (_) => widget.dataSource.saveDraft(draft),
    );
    _draftSaveQueue = save.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    try {
      await save;
      if (!mounted) {
        return false;
      }
      setState(() => _draftError = null);
      for (final obsoletePath in _obsoletePhotoPaths.toList()) {
        if (obsoletePath == draft.fotoLokasiPath) {
          continue;
        }
        await widget.photoSource.delete(obsoletePath);
        _obsoletePhotoPaths.remove(obsoletePath);
      }
      return true;
    } catch (error, stackTrace) {
      if (!mounted) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'customer order form',
            context: ErrorDescription(
              'while saving an order draft after the form was closed',
            ),
          ),
        );
        return false;
      }
      setState(() => _draftError = 'Gagal menyimpan draft: $error');
      return false;
    }
  }

  Future<void> _capturePhoto() async {
    setState(() {
      _isCapturingPhoto = true;
      _photoError = null;
    });
    try {
      final capturedPath = await widget.photoSource.captureAndSave();
      if (!mounted || capturedPath == null) {
        return;
      }
      final previousPath = _photoPath;
      setState(() => _photoPath = capturedPath);
      if (previousPath != null && previousPath != capturedPath) {
        _obsoletePhotoPaths.add(previousPath);
      }
      _scheduleDraftSave();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _photoError = 'Gagal mengambil foto lokasi: $error');
    } finally {
      if (mounted) {
        setState(() => _isCapturingPhoto = false);
      }
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
      _locationError = null;
    });
    try {
      final position = await widget.locationSource.currentPosition();
      if (!mounted) {
        return;
      }
      final point = LatLng(position.latitude, position.longitude);
      setState(() => _selectedPoint = point);
      _mapController.move(point, 15);
      _scheduleDraftSave();
    } on LocationAccessException catch (error) {
      if (!mounted) {
        return;
      }
      await _showLocationSettingsDialog(error.reason);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _locationError = 'Gagal mengambil lokasi: $error');
    } finally {
      if (mounted) {
        setState(() => _isGettingLocation = false);
      }
    }
  }

  Future<void> _showLocationSettingsDialog(LocationFailureReason reason) async {
    final target = reason == LocationFailureReason.serviceDisabled
        ? LocationSettingsTarget.device
        : LocationSettingsTarget.app;
    final message = switch (reason) {
      LocationFailureReason.serviceDisabled =>
        'Layanan lokasi perangkat belum aktif. Aktifkan lokasi atau pilih '
            'pin secara manual di peta.',
      LocationFailureReason.permissionDenied =>
        'Izin lokasi ditolak. Atur izin aplikasi atau pilih pin secara '
            'manual di peta.',
      LocationFailureReason.permissionPermanentlyDenied =>
        'Izin lokasi ditolak permanen. Ubah izin melalui pengaturan aplikasi '
            'atau pilih pin secara manual di peta.',
    };
    final shouldOpenSettings = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Akses lokasi diperlukan'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Pilih manual'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buka pengaturan'),
          ),
        ],
      ),
    );
    if (shouldOpenSettings != true || !mounted) {
      return;
    }

    try {
      final opened = await widget.locationSource.openSettings(target);
      if (!opened && mounted) {
        setState(() {
          _locationError = 'Pengaturan lokasi tidak dapat dibuka.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _locationError = 'Gagal membuka pengaturan lokasi: $error',
        );
      }
    }
  }

  void _selectMapPoint(LatLng point) {
    setState(() {
      _selectedPoint = point;
      _locationError = null;
    });
    _scheduleDraftSave();
  }

  Future<void> _chooseSchedule() async {
    final now = DateTime.now();
    final earliest = now.add(Duration(hours: _settings.minimumScheduleHours));
    final lastDate = now.add(Duration(days: _settings.maximumScheduleDays));
    final firstDate = DateTime(now.year, now.month, now.day);
    final initialDate = _schedule ?? earliest;
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(lastDate)
          ? lastDate
          : initialDate.isBefore(firstDate)
          ? firstDate
          : initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (selectedDate == null || !mounted) {
      return;
    }

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _schedule == null
          ? TimeOfDay.fromDateTime(earliest)
          : TimeOfDay.fromDateTime(_schedule!),
    );
    if (selectedTime == null || !mounted) {
      return;
    }

    final schedule = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );
    setState(() => _schedule = schedule);
    _scheduleFieldKey.currentState?.didChange(schedule);
    _scheduleDraftSave();
  }

  Future<void> _continue() async {
    if (_isOnline != true || _isSubmitting) {
      return;
    }
    final isValid = _formKey.currentState?.validate() ?? false;
    final point = _selectedPoint;
    final photoPath = _photoPath;
    if (!isValid) {
      return;
    }
    if (point == null) {
      setState(() => _locationError = 'Tentukan pin lokasi pada peta.');
      return;
    }
    final distanceKm = _distanceFromCenter(point);
    if (distanceKm > _settings.maximumRadiusKm) {
      setState(() {
        _locationError =
            'Lokasi di luar jangkauan layanan. Maksimal '
            '${Formatters.distance(_settings.maximumRadiusKm)} dari titik pusat.';
      });
      return;
    }
    if (photoPath == null) {
      setState(() => _photoError = 'Foto lokasi wajib diambil.');
      return;
    }
    try {
      if (!await widget.photoSource.exists(photoPath)) {
        if (mounted) {
          setState(() {
            _photoPath = null;
            _photoError = 'Foto lokasi tidak ditemukan. Silakan ambil ulang.';
          });
        }
        return;
      }
    } catch (error) {
      if (mounted) {
        setState(() => _photoError = 'Gagal memeriksa foto lokasi: $error');
      }
      return;
    }
    if (!mounted) {
      return;
    }

    final draft = _buildDraft();
    _draftSaveTimer?.cancel();
    setState(() => _isSubmitting = true);
    try {
      if (!await _saveDraft(draft)) {
        return;
      }
      if (!mounted) {
        return;
      }
      await Navigator.of(context).pushNamed<void>(
        AppRoutes.priceSummary,
        arguments: OrderFormSubmission(
          service: widget.service,
          alamat: _addressController.text.trim(),
          kecamatan: _districtController.text.trim(),
          lat: point.latitude,
          lng: point.longitude,
          fotoLokasiPath: photoPath,
          jadwal: _schedule!,
          catatan: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          faktorSatuan: _factorValue,
          addons: _selectedAddons,
        ),
      );
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal melanjutkan order: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  int get _factorValue => switch (widget.service.satuan) {
    ServiceUnit.perOrder => 1,
    ServiceUnit.perM2 ||
    ServiceUnit.perJam => int.parse(_factorController.text.trim()),
  };

  List<ServiceAddon> get _selectedAddons => widget.initialData.addons
      .where((addon) => _selectedAddonIds.contains(addon.id))
      .toList(growable: false);

  double _distanceFromCenter(LatLng point) =>
      Geolocator.distanceBetween(
        _settings.centerLatitude,
        _settings.centerLongitude,
        point.latitude,
        point.longitude,
      ) /
      1000;

  Future<void> _openMapAttribution() async {
    try {
      final opened = await launchUrl(
        Uri.parse('https://www.openstreetmap.org/copyright'),
      );
      if (!opened && mounted) {
        AppSnackBar.showError(
          context,
          'Halaman atribusi peta tidak dapat dibuka.',
        );
      }
    } catch (error) {
      if (mounted) {
        AppSnackBar.showError(context, 'Gagal membuka atribusi peta: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const _OrderFormAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            if (_isOnline == false) const OfflineBanner(),
            if (_connectivityError != null)
              MaterialBanner(
                content: Text(_connectivityError!),
                actions: [
                  TextButton(
                    onPressed: _refreshConnectivity,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.service.nama,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Alamat lengkap',
                        hintText: 'Masukkan alamat lokasi layanan',
                        controller: _addressController,
                        maxLength: 200,
                        maxLines: 3,
                        textInputAction: TextInputAction.next,
                        validator: Validators.address,
                        onChanged: (_) => _scheduleDraftSave(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Kecamatan',
                        hintText: 'Masukkan kecamatan lokasi layanan',
                        controller: _districtController,
                        textInputAction: TextInputAction.next,
                        validator: Validators.requiredField,
                        onChanged: (_) => _scheduleDraftSave(),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _buildScheduleField(context),
                      if (widget.service.satuan != ServiceUnit.perOrder) ...[
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          label: widget.service.satuan == ServiceUnit.perM2
                              ? 'Luas area (m²)'
                              : 'Durasi (jam)',
                          hintText: widget.service.satuan == ServiceUnit.perM2
                              ? '1–500'
                              : '1–8',
                          controller: _factorController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: (value) => Validators.integerInRange(
                            value,
                            minimum: 1,
                            maximum: widget.service.satuan == ServiceUnit.perM2
                                ? 500
                                : 8,
                          ),
                          onChanged: (_) => _scheduleDraftSave(),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      _buildAddons(context),
                      const SizedBox(height: AppSpacing.xl),
                      AppTextField(
                        label: 'Catatan (opsional)',
                        hintText:
                            'Catatan untuk petugas, maksimal 200 karakter',
                        controller: _noteController,
                        maxLength: 200,
                        maxLines: 3,
                        validator: Validators.optionalNote,
                        onChanged: (_) => _scheduleDraftSave(),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _buildLocationPicker(context),
                      const SizedBox(height: AppSpacing.xl),
                      _buildPhotoPicker(context),
                      if (_draftError != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          _draftError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppButton(
            label: 'Lanjutkan',
            icon: Icons.arrow_forward,
            fullWidth: true,
            isLoading: _isSubmitting,
            onPressed: _isOnline == true ? _continue : null,
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleField(BuildContext context) {
    return FormField<DateTime>(
      key: _scheduleFieldKey,
      initialValue: _schedule,
      validator: (value) => Validators.scheduledAt(
        value,
        minimumHours: _settings.minimumScheduleHours,
        maximumDays: _settings.maximumScheduleDays,
      ),
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Jadwal layanan', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _chooseSchedule,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              field.value == null
                  ? 'Pilih jadwal'
                  : Formatters.dateTime(field.value!),
            ),
          ),
          if (field.errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAddons(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Add-on opsional', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (widget.initialData.addons.isEmpty)
          const Text('Tidak ada add-on yang tersedia saat ini.')
        else
          for (final addon in widget.initialData.addons)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(addon.nama),
              subtitle: Text('+${Formatters.rupiah(addon.harga)}'),
              value: _selectedAddonIds.contains(addon.id),
              onChanged: (selected) {
                setState(() {
                  if (selected == true) {
                    _selectedAddonIds.add(addon.id);
                  } else {
                    _selectedAddonIds.remove(addon.id);
                  }
                });
                _scheduleDraftSave();
              },
            ),
      ],
    );
  }

  Widget _buildLocationPicker(BuildContext context) {
    final center = LatLng(_settings.centerLatitude, _settings.centerLongitude);
    final point = _selectedPoint;
    final distanceKm = point == null ? null : _distanceFromCenter(point);
    final isOutsideRadius =
        distanceKm != null && distanceKm > _settings.maximumRadiusKm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pin lokasi layanan',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Gunakan GPS atau ketuk peta untuk memilih titik. Batas layanan '
          '${Formatters.distance(_settings.maximumRadiusKm)} dari titik pusat.',
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            height: AppSpacing.minTouchTarget * 4.5,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: point ?? center,
                initialZoom: 14,
                onTap: (_, selectedPoint) => _selectMapPoint(selectedPoint),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'cleango_buleleng',
                  tileProvider: widget.tileProvider,
                ),
                if (point != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        child: Icon(
                          Icons.location_pin,
                          color: Theme.of(context).colorScheme.error,
                          size: AppSpacing.minTouchTarget,
                        ),
                      ),
                    ],
                  ),
                SafeArea(
                  child: SimpleAttributionLayer.singleLink(
                    text: '© OpenStreetMap contributors',
                    onTap: _openMapAttribution,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Gunakan lokasi saya',
          variant: AppButtonVariant.secondary,
          icon: Icons.my_location,
          isLoading: _isGettingLocation,
          onPressed: _useCurrentLocation,
        ),
        if (distanceKm != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Jarak dari titik pusat: ${Formatters.distance(distanceKm)}',
            style: TextStyle(
              color: isOutsideRadius
                  ? Theme.of(context).colorScheme.error
                  : null,
            ),
          ),
        ],
        if (_locationError != null || isOutsideRadius) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _locationError ??
                'Lokasi di luar jangkauan layanan. Maksimal '
                    '${Formatters.distance(_settings.maximumRadiusKm)} dari titik pusat.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }

  Widget _buildPhotoPicker(BuildContext context) {
    final photoPath = _photoPath;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Foto lokasi', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(
          photoPath == null
              ? 'Foto lokasi wajib diambil sebelum melanjutkan.'
              : 'Foto tersimpan: ${photoPath.split(Platform.pathSeparator).last}',
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: photoPath == null ? 'Ambil foto lokasi' : 'Ambil ulang foto',
          variant: AppButtonVariant.secondary,
          icon: Icons.camera_alt_outlined,
          isLoading: _isCapturingPhoto,
          onPressed: _capturePhoto,
        ),
        if (_photoError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _photoError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }
}

class _OrderFormAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _OrderFormAppBar();

  @override
  Widget build(BuildContext context) => AppBar(title: const Text('Form Order'));

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
