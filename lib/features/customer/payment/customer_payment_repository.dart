import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/image_upload_file_type.dart';
import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/payment.dart';
import 'customer_payment_data.dart';

class CustomerPaymentRepository
    implements CustomerPaymentDataSource, PaymentConfirmationDataSource {
  CustomerPaymentRepository(this._client);

  static const _proofsBucket = 'payment-proofs';

  final SupabaseClient _client;

  static String buildProofStoragePath({
    required String userId,
    required String orderId,
  }) => '$userId/$orderId/bukti.jpg';

  @override
  Future<CustomerPaymentData> loadPayment(String orderId) async {
    _requireSignedInUser();
    final orderRow = await _client
        .from('orders')
        .select()
        .eq('id', orderId)
        .maybeSingle();
    if (orderRow == null) {
      throw StateError('Pesanan tidak ditemukan atau tidak dapat diakses.');
    }

    final order = Order.fromJson(orderRow);
    final responses = await Future.wait<dynamic>([
      _client
          .from('payments')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: false)
          .limit(1),
      order.mitraId == null
          ? Future<Map<String, dynamic>?>.value(null)
          : _client
                .from('mitra_public')
                .select()
                .eq('id', order.mitraId!)
                .maybeSingle(),
    ]);

    final paymentRows = responses[0] as List<dynamic>;
    final paymentRow = paymentRows.isEmpty
        ? null
        : Map<String, dynamic>.from(paymentRows.first as Map);
    final mitraRow = responses[1] as Map<String, dynamic>?;

    return CustomerPaymentData(
      order: order,
      latestPayment: paymentRow == null ? null : Payment.fromJson(paymentRow),
      mitra: mitraRow == null ? null : MitraPublic.fromJson(mitraRow),
    );
  }

  @override
  Future<void> submitPayment(
    Order order, {
    required PaymentMethod method,
    String? proofPath,
  }) async {
    final user = _requireSignedInUser();
    final paymentData = await loadPayment(order.id);
    if (!paymentData.canSubmitPayment) {
      throw StateError(
        'Pembayaran tidak dapat dibuat untuk status pesanan saat ini.',
      );
    }
    if (method == PaymentMethod.transfer && !paymentData.canTransfer) {
      throw StateError('Informasi rekening mitra belum tersedia.');
    }
    String? uploadedPath;
    if (method == PaymentMethod.transfer) {
      final selectedProofPath = proofPath;
      if (selectedProofPath == null) {
        throw StateError('Pilih bukti transfer terlebih dahulu.');
      }
      final localProof = File(selectedProofPath);
      if (!await localProof.exists()) {
        throw FileSystemException(
          'Bukti transfer tidak ditemukan. Silakan pilih ulang.',
          selectedProofPath,
        );
      }
      final fileSize = await localProof.length();
      if (fileSize == 0 || fileSize > ImageUploadFileType.maximumSizeBytes) {
        throw StateError(
          'Ukuran bukti transfer harus lebih dari 0 dan maksimal 5 MB.',
        );
      }

      ImageUploadFileType.fromPath(selectedProofPath, label: 'bukti transfer');
      final sourceBytes = await localProof.readAsBytes();
      final decodedImage = img.decodeImage(sourceBytes);
      if (decodedImage == null) {
        throw const FormatException(
          'Bukti transfer tidak dapat dibaca sebagai gambar.',
        );
      }
      final jpegBytes = Uint8List.fromList(
        img.encodeJpg(img.bakeOrientation(decodedImage), quality: 85),
      );
      if (jpegBytes.isEmpty ||
          jpegBytes.lengthInBytes > ImageUploadFileType.maximumSizeBytes) {
        throw StateError(
          'Ukuran bukti transfer hasil pemrosesan melebihi batas 5 MB.',
        );
      }

      uploadedPath = buildProofStoragePath(userId: user.id, orderId: order.id);
      await _client.storage
          .from(_proofsBucket)
          .uploadBinary(
            uploadedPath,
            jpegBytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
    }

    await _client.from('payments').insert({
      'order_id': paymentData.order.id,
      'metode': method.toJson(),
      'nominal': paymentData.order.hargaFinal,
      'bukti_url': uploadedPath,
      'status': PaymentStatus.menungguVerifikasi.toJson(),
    });
  }

  @override
  Future<Payment> confirmPayment({
    required String paymentId,
    required bool accept,
    String? rejectionReason,
  }) async {
    _requireSignedInUser();
    if (paymentId.trim().isEmpty) {
      throw ArgumentError.value(paymentId, 'paymentId', 'Tidak boleh kosong.');
    }

    final params = <String, dynamic>{
      'p_payment_id': paymentId,
      'p_terima': accept,
    };
    final reason = rejectionReason?.trim();
    if (!accept && reason != null && reason.isNotEmpty) {
      params['p_alasan_tolak'] = reason;
    }

    final response = await _client.rpc('konfirmasi_pembayaran', params: params);
    if (response is! Map) {
      throw FormatException(
        'RPC konfirmasi_pembayaran mengembalikan data yang tidak valid: '
        '$response',
      );
    }
    return Payment.fromJson(Map<String, dynamic>.from(response));
  }

  @override
  Future<Uri> createPaymentProofSignedUrl(String storagePath) async {
    _requireSignedInUser();
    if (storagePath.trim().isEmpty) {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'Path bukti pembayaran tidak boleh kosong.',
      );
    }
    final signedUrl = await _client.storage
        .from(_proofsBucket)
        .createSignedUrl(storagePath, 300);
    final uri = Uri.tryParse(signedUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const FormatException(
        'Supabase mengembalikan signed URL bukti pembayaran yang tidak valid.',
      );
    }
    return uri;
  }

  User _requireSignedInUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan masuk kembali.');
    }
    return user;
  }
}
