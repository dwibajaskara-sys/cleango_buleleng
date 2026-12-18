import 'package:cleango_buleleng/core/utils/image_upload_file_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps supported image extensions to bucket-compatible MIME types', () {
    expect(
      ImageUploadFileType.fromPath('proof.JPEG').contentType,
      'image/jpeg',
    );
    expect(ImageUploadFileType.fromPath('proof.png').contentType, 'image/png');
    expect(
      ImageUploadFileType.fromPath('proof.webp').contentType,
      'image/webp',
    );
    expect(ImageUploadFileType.fromPath('proof.jpeg').extension, 'jpg');
  });

  test('rejects file extensions unsupported by the private storage bucket', () {
    expect(
      () => ImageUploadFileType.fromPath('proof.pdf'),
      throwsFormatException,
    );
    expect(() => ImageUploadFileType.fromPath('proof'), throwsFormatException);
  });
}
