import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_db/draft_dao.dart';
import '../../../core/utils/price_calculator.dart';
import '../../../models/app_setting.dart';
import '../../../models/order.dart';
import '../../../models/service.dart';
import 'customer_order_form_data.dart';
import 'customer_order_summary_data.dart';

class CustomerOrderSummaryRepository
    implements CustomerOrderSummaryDataSource {
  CustomerOrderSummaryRepository(this._client, this._draftDao);

  final SupabaseClient _client;
  final DraftDao _draftDao;

  static const _orderPhotosBucket = 'order-photos';
  static const _maximumPhotoSizeBytes = 5 * 1024 * 1024;

  @override
  Future<CustomerOrderPriceSummary> loadPriceSummary(
    OrderFormSubmission submission,
  ) async {
    _requireSignedInUser();
    final settingRow = await _client
        .from('app_settings')
        .select()
        .eq('key', 'biaya_jarak_maks')
        .maybeSingle();
    if (settingRow == null) {
      throw const FormatException(
        'Pengaturan biaya jarak maksimum tidak tersedia.',
      );
    }

    final setting = AppSetting.fromJson(settingRow);
    final parsedMaximumCost = num.tryParse(setting.value);
    if (parsedMaximumCost == null ||
        !parsedMaximumCost.isFinite ||
        parsedMaximumCost < 0 ||
        parsedMaximumCost != parsedMaximumCost.roundToDouble()) {
      throw FormatException(
        'Pengaturan biaya_jarak_maks tidak valid: ${setting.value}.',
      );
    }
    final maximumDistanceCost = parsedMaximumCost.toInt();
    final service = submission.service;
    final factor = service.satuan == ServiceUnit.perOrder
        ? 1
        : submission.faktorSatuan;
    final pricing = PriceCalculator.calculate(
      service: service,
      addOns: submission.addons,
      luasM2: service.satuan == ServiceUnit.perM2
          ? factor
          : null,
      durasiJam: service.satuan == ServiceUnit.perJam
          ? factor
          : null,
      biayaJarakMaks: maximumDistanceCost,
    );
    final basePrice = service.tarifDasar * factor;

    return CustomerOrderPriceSummary(
      hargaPokok: basePrice,
      totalAddon: pricing.estimasiHarga - basePrice,
      estimasiHarga: pricing.estimasiHarga,
      biayaJarakMaks: maximumDistanceCost,
      totalMaksimal: pricing.totalMaksimal,
    );
  }

  @override
  Future<CustomerOrderSubmissionResult> submitOrder(
    OrderFormSubmission submission,
  ) async {
    final user = _requireSignedInUser();
    final localPhoto = File(submission.fotoLokasiPath);
    if (!await localPhoto.exists()) {
      throw FileSystemException(
        'Foto lokasi tidak ditemukan. Silakan kembali ke form dan ambil ulang.',
        submission.fotoLokasiPath,
      );
    }
    final photoSizeBytes = await localPhoto.length();
    if (photoSizeBytes > _maximumPhotoSizeBytes) {
      throw StateError(
        'Ukuran foto melebihi batas 5 MB. Silakan ambil ulang foto lokasi.',
      );
    }

    final photoType = _photoType(submission.fotoLokasiPath);
    final uploadedPath =
        '${user.id}/${_newUuid()}/lokasi.${photoType.extension}';
    await _client.storage
        .from(_orderPhotosBucket)
        .upload(
          uploadedPath,
          localPhoto,
          fileOptions: FileOptions(
            contentType: photoType.contentType,
            upsert: false,
          ),
        );

    final Object? response;
    try {
      response = await _client.rpc(
        'buat_order',
        params: {
          'p_service_id': submission.service.id,
          'p_alamat': submission.alamat,
          'p_kecamatan': submission.kecamatan,
          'p_lat': submission.lat,
          'p_lng': submission.lng,
          'p_foto_lokasi_url': uploadedPath,
          'p_jadwal': submission.jadwal.toUtc().toIso8601String(),
          'p_catatan': submission.catatan,
          'p_faktor_satuan': submission.faktorSatuan,
          'p_addon_ids': submission.addonIds,
        },
      );
    } catch (error, stackTrace) {
      try {
        await _client.storage.from(_orderPhotosBucket).remove([uploadedPath]);
      } catch (cleanupError) {
        throw StateError(
          'Gagal membuat order: $error. Foto sementara juga gagal dihapus: '
          '$cleanupError',
        );
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    final order = _readOrder(response);
    Object? cleanupError;
    try {
      await _draftDao.deleteForUser(user.id);
      if (await localPhoto.exists()) {
        await localPhoto.delete();
      }
    } catch (error) {
      cleanupError = error;
    }

    return CustomerOrderSubmissionResult(
      order: order,
      cleanupError: cleanupError,
    );
  }

  User _requireSignedInUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi pelanggan tidak ditemukan. Silakan masuk kembali.');
    }
    return user;
  }

  Order _readOrder(Object? response) {
    if (response is! Map) {
      throw FormatException(
        'RPC buat_order mengembalikan data yang tidak valid: $response',
      );
    }
    return Order.fromJson(Map<String, dynamic>.from(response));
  }

  ({String extension, String contentType}) _photoType(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return switch (extension) {
      '.jpg' || '.jpeg' => (extension: 'jpg', contentType: 'image/jpeg'),
      '.png' => (extension: 'png', contentType: 'image/png'),
      '.webp' => (extension: 'webp', contentType: 'image/webp'),
      _ => throw FormatException(
        'Format foto lokasi tidak didukung: ${extension.isEmpty ? '(tanpa ekstensi)' : extension}.',
      ),
    };
  }

  String _newUuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
