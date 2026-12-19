import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Tiga jenis event notifikasi (ARCHITECTURE §11, TASKS T19).
enum AppNotificationType {
  orderMasuk, // mitra: order baru di orders_public
  statusBerubah, // pelanggan: status order berubah
  persetujuanBiaya, // pelanggan: mitra ajukan biaya tambahan
}

/// Data yang dibutuhkan untuk menampilkan 1 notifikasi.
class AppNotificationPayload {
  const AppNotificationPayload({
    required this.type,
    required this.orderId,
    required this.kodeOrder,
    this.title,
    this.body,
  });

  final AppNotificationType type;
  final String orderId;
  final String kodeOrder;
  final String? title;
  final String? body;
}

/// Service notifikasi lokal CleanGo.
///
/// Tanggung jawab service ini HANYA menampilkan notifikasi lokal.
/// Polling data (orders_public / orders / persetujuan_biaya) dilakukan oleh
/// Provider pemanggil (T21 untuk mitra; Provider pelanggan milik Syaeful
/// untuk event pelanggan), lalu hasilnya diteruskan ke [show].
///
/// Service ini TIDAK memanggil Supabase dan TIDAK memakai jam perangkat.
/// Karena `main.dart` milik Ketua, inisialisasi plugin dilakukan lazy di
/// [ensureInitialized] yang dipanggil otomatis oleh [show].
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'cleango_notif';
  static const String _channelName = 'Notifikasi CleanGo';
  static const String _channelDescription =
      'Order masuk, perubahan status, dan permintaan persetujuan biaya.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionRequested = false;

  /// Inisialisasi plugin + channel Android. Aman dipanggil berkali-kali.
  Future<void> ensureInitialized() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(android: androidSettings);

    // Versi 23.x: initialize memakai named parameter `settings`.
    await _plugin.initialize(settings: settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
    }

    _initialized = true;
  }

  /// Minta izin POST_NOTIFICATIONS (Android 13+). Kembalikan true bila
  /// diizinkan. Di Android < 13 plugin mengembalikan true tanpa dialog.
  Future<bool> requestPermission() async {
    await ensureInitialized();
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return true;

    final granted = await androidPlugin.requestNotificationsPermission();
    _permissionRequested = true;
    return granted ?? false;
  }

  /// Tampilkan notifikasi untuk 1 event.
  ///
  /// [id] notifikasi diturunkan dari (type, orderId) agar event yang sama
  /// menggantikan notifikasi lama (tidak menumpuk). Bila [kodeOrder] kosong,
  /// dipakai fallback "Order".
  Future<void> show(AppNotificationPayload payload) async {
    await ensureInitialized();

    final resolvedKode = payload.kodeOrder.trim().isEmpty
        ? 'Order'
        : payload.kodeOrder.trim();
    final title = payload.title ?? _defaultTitle(payload.type);
    final body = payload.body ?? _defaultBody(payload.type, resolvedKode);

    final notificationId = _notificationIdFor(payload.type, payload.orderId);

    // Versi 23.x: show memakai named parameter `id`, `title`, `body`,
    // `notificationDetails` (bukan positional).
    await _plugin.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  /// Batalkan semua notifikasi (mis. saat logout).
  Future<void> cancelAll() async {
    await ensureInitialized();
    await _plugin.cancelAll();
  }

  // ---- Helper internal ----

  /// ID stabil per (type, orderId). flutter_local_notifications butuh int.
  /// Hash orderId dibatasi 0..99999 lalu digeser per type agar tidak bentrok
  /// antar jenis event.
  static int _notificationIdFor(AppNotificationType type, String orderId) {
    final base = orderId.hashCode.abs() % 100000;
    return type.index * 100000 + base;
  }

  static String _defaultTitle(AppNotificationType type) => switch (type) {
    AppNotificationType.orderMasuk => 'Order baru masuk',
    AppNotificationType.statusBerubah => 'Status order berubah',
    AppNotificationType.persetujuanBiaya => 'Permintaan persetujuan biaya',
  };

  static String _defaultBody(AppNotificationType type, String kodeOrder) =>
      switch (type) {
        AppNotificationType.orderMasuk =>
          'Ada order $kodeOrder yang menunggu diambil.',
        AppNotificationType.statusBerubah =>
          'Status order $kodeOrder telah diperbarui.',
        AppNotificationType.persetujuanBiaya =>
          'Mitra mengajukan biaya tambahan untuk order $kodeOrder. Buka '
              'aplikasi untuk menyetujui atau menolak.',
      };

  /// Apakah izin pernah diminta (untuk UI yang tidak ingin meminta berulang).
  bool get permissionRequested => _permissionRequested;
}