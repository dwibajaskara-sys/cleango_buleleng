import 'package:path/path.dart' as path;

class ImageUploadFileType {
  const ImageUploadFileType({
    required this.extension,
    required this.contentType,
  });

  static const maximumSizeBytes = 5 * 1024 * 1024;

  final String extension;
  final String contentType;

  static ImageUploadFileType fromPath(
    String filePath, {
    String label = 'foto',
  }) {
    final extension = path.extension(filePath).toLowerCase();
    return switch (extension) {
      '.jpg' || '.jpeg' => const ImageUploadFileType(
        extension: 'jpg',
        contentType: 'image/jpeg',
      ),
      '.png' => const ImageUploadFileType(
        extension: 'png',
        contentType: 'image/png',
      ),
      '.webp' => const ImageUploadFileType(
        extension: 'webp',
        contentType: 'image/webp',
      ),
      _ => throw FormatException(
        'Format $label tidak didukung: '
        '${extension.isEmpty ? '(tanpa ekstensi)' : extension}.',
      ),
    };
  }
}
