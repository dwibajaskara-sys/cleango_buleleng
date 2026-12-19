import 'dart:typed_data';

import 'package:cleango_buleleng/core/utils/image_upload_file_type.dart';
import 'package:cleango_buleleng/features/customer/order/order_photo_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('encodes and decodes a Web photo without a filesystem path', () {
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    final fileType = ImageUploadFileType.fromPath('capture.jpg');
    final encoded = OrderPhotoData.encodeWebPhoto(
      bytes: bytes,
      fileType: fileType,
    );

    final decoded = OrderPhotoData.decodeWebPhoto(encoded);

    expect(decoded?.bytes, bytes);
    expect(decoded?.fileType.contentType, 'image/jpeg');
    expect(OrderPhotoData.displayName(encoded), 'foto_web.jpg');
  });

  test('does not interpret a native file path as encoded Web photo', () {
    expect(
      OrderPhotoData.decodeWebPhoto(r'C:\app\order-photos\capture.jpg'),
      isNull,
    );
  });
}
