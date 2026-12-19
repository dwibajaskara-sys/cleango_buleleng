import 'dart:convert';
import 'dart:typed_data';

import '../../../core/utils/image_upload_file_type.dart';

class CapturedOrderPhoto {
  const CapturedOrderPhoto({required this.bytes, required this.fileType});

  final Uint8List bytes;
  final ImageUploadFileType fileType;
}

abstract final class OrderPhotoData {
  static const _webPrefix = 'cleango-web-photo:';

  static bool isWebPhoto(String value) => value.startsWith(_webPrefix);

  static String encodeWebPhoto({
    required Uint8List bytes,
    required ImageUploadFileType fileType,
  }) => '$_webPrefix${fileType.extension}:${base64Encode(bytes)}';

  static CapturedOrderPhoto? decodeWebPhoto(String value) {
    if (!isWebPhoto(value)) return null;

    final extensionEnd = value.indexOf(':', _webPrefix.length);
    if (extensionEnd < 0) {
      throw const FormatException('Data foto Web tidak valid.');
    }

    final extension = value.substring(_webPrefix.length, extensionEnd);
    final fileType = ImageUploadFileType.fromPath(
      'foto.$extension',
      label: 'foto lokasi',
    );
    final bytes = base64Decode(value.substring(extensionEnd + 1));
    if (bytes.isEmpty) {
      throw const FormatException('Data foto Web kosong.');
    }

    return CapturedOrderPhoto(bytes: bytes, fileType: fileType);
  }

  static String displayName(String value) {
    if (isWebPhoto(value)) {
      final extensionEnd = value.indexOf(':', _webPrefix.length);
      if (extensionEnd < 0) return 'foto Web';
      return 'foto_web.${value.substring(_webPrefix.length, extensionEnd)}';
    }
    return value.split(RegExp(r'[/\\]')).last;
  }
}
