import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_db/draft_dao.dart';
import '../../../core/utils/image_upload_file_type.dart';
import '../../../core/utils/price_calculator.dart';
import '../../../core/utils/uuid_generator.dart';
import '../../../models/app_setting.dart';
import '../../../models/order.dart';
import '../../../models/service.dart';
import 'customer_order_form_data.dart';
import 'customer_order_summary_data.dart';
import 'order_photo_data.dart';

class CustomerOrderSummaryRepository implements CustomerOrderSummaryDataSource {
  CustomerOrderSummaryRepository(this._client, this._draftDao);

  final SupabaseClient _client;
  final DraftDao _draftDao;

  static const _orderPhotosBucket = 'order-photos';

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
      luasM2: service.satuan == ServiceUnit.perM2 ? factor : null,
      durasiJam: service.satuan == ServiceUnit.perJam ? factor : null,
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
    final webPhoto = OrderPhotoData.decodeWebPhoto(submission.fotoLokasiPath);
    File? localPhoto;
    final ImageUploadFileType photoType;
    if (webPhoto != null) {
      if (webPhoto.bytes.lengthInBytes > ImageUploadFileType.maximumSizeBytes) {
        throw StateError(
          'Ukuran foto melebihi batas 5 MB. Silakan ambil ulang foto lokasi.',
        );
      }
      photoType = webPhoto.fileType;
    } else {
      if (kIsWeb) {
        throw StateError(
          'Foto Web tidak tersedia. Silakan ambil ulang foto lokasi.',
        );
      }
      localPhoto = File(submission.fotoLokasiPath);
      if (!await localPhoto.exists()) {
        throw FileSystemException(
          'Foto lokasi tidak ditemukan. Silakan kembali ke form dan ambil ulang.',
          submission.fotoLokasiPath,
        );
      }
      final photoSizeBytes = await localPhoto.length();
      if (photoSizeBytes > ImageUploadFileType.maximumSizeBytes) {
        throw StateError(
          'Ukuran foto melebihi batas 5 MB. Silakan ambil ulang foto lokasi.',
        );
      }
      photoType = ImageUploadFileType.fromPath(
        submission.fotoLokasiPath,
        label: 'foto lokasi',
      );
    }

    final uploadedPath =
        '${user.id}/${UuidGenerator.v4()}/lokasi.${photoType.extension}';
    final storage = _client.storage.from(_orderPhotosBucket);
    if (webPhoto != null) {
      await storage.uploadBinary(
        uploadedPath,
        webPhoto.bytes,
        fileOptions: FileOptions(
          contentType: photoType.contentType,
          upsert: false,
        ),
      );
    } else {
      await storage.upload(
        uploadedPath,
        localPhoto!,
        fileOptions: FileOptions(
          contentType: photoType.contentType,
          upsert: false,
        ),
      );
    }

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
      if (localPhoto != null && await localPhoto.exists()) {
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
      throw StateError(
        'Sesi pelanggan tidak ditemukan. Silakan masuk kembali.',
      );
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
}
