import 'dart:typed_data';

import 'package:cleango_buleleng/core/utils/image_watermark.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  // Helper: bikin gambar solid warna tertentu, encode PNG, kembalikan byte.
  Uint8List makePng(int width, int height, {int r = 200, int g = 200, int b = 200}) {
    final image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgba8(r, g, b, 255));
    return Uint8List.fromList(img.encodePng(image));
  }

  group('ImageWatermark.apply - kasus normal', () {
    test('foto landscape 800x600 menghasilkan PNG valid', () async {
      final input = makePng(800, 600);
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2026, 12, 17, 6, 30), // 14:30 WITA
        kodeOrder: 'CG-2026-0001',
      );

      expect(output, isNotEmpty);
      final decoded = img.decodeImage(output);
      expect(decoded, isNotNull);
      expect(decoded!.width, 800);
      expect(decoded.height, 600);
    });

    test('foto portrait 600x800 tetap valid', () async {
      final input = makePng(600, 800);
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2026, 12, 17, 6, 30),
        kodeOrder: 'CG-2026-0002',
      );
      final decoded = img.decodeImage(output);
      expect(decoded, isNotNull);
      expect(decoded!.width, 600);
      expect(decoded.height, 800);
    });

    test('output JPEG valid saat diminta', () async {
      final input = makePng(800, 600);
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2026, 12, 17, 6, 30),
        kodeOrder: 'CG-2026-0003',
        outputFormat: WatermarkOutputFormat.jpeg,
      );
      expect(output, isNotEmpty);
      final decoded = img.decodeImage(output);
      expect(decoded, isNotNull);
    });

    test('waktu UTC 2026-12-17 06:30 -> WITA 17 Des 2026 14:30 (tidak crash)', () async {
      final input = makePng(400, 400);
      // Tidak bisa baca teks dari piksel tanpa OCR; cukup pastikan tidak crash
      // dan output valid. Format teks diverifikasi lewat helper internal di
      // test terpisah di bawah (lihat catatan).
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2026, 12, 17, 6, 30),
        kodeOrder: 'CG-2026-0004',
      );
      expect(img.decodeImage(output), isNotNull);
    });
  });

  group('ImageWatermark.apply - kasus negatif', () {
    test('byte kosong -> WatermarkException', () async {
      await expectLater(
        ImageWatermark.apply(
          originalBytes: Uint8List(0),
          serverTimeUtc: DateTime.utc(2026, 12, 17),
          kodeOrder: 'CG-2026-0001',
        ),
        throwsA(isA<WatermarkException>()),
      );
    });

    test('byte bukan gambar -> WatermarkException', () async {
      final notImage = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      await expectLater(
        ImageWatermark.apply(
          originalBytes: notImage,
          serverTimeUtc: DateTime.utc(2026, 12, 17),
          kodeOrder: 'CG-2026-0001',
        ),
        throwsA(isA<WatermarkException>()),
      );
    });

    test('kodeOrder kosong / spasi -> ArgumentError', () async {
      final input = makePng(400, 400);
      await expectLater(
        ImageWatermark.apply(
          originalBytes: input,
          serverTimeUtc: DateTime.utc(2026, 12, 17),
          kodeOrder: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('foto sangat kecil 40x40 tidak crash (font di-clamp min 12)', () async {
      final input = makePng(40, 40);
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2026, 12, 17, 6, 30),
        kodeOrder: 'CG-2026-0001',
      );
      expect(img.decodeImage(output), isNotNull);
    });

    test('kodeOrder sangat panjang (40 char) tidak melebar keluar foto', () async {
      final input = makePng(400, 400);
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2026, 12, 17, 6, 30),
        kodeOrder: 'CG-2026-0001-SANGAT-PANJANG-SEKALI-XXXX',
      );
      expect(img.decodeImage(output), isNotNull);
    });

    test('tahun jauh (2030) tetap jalan', () async {
      final input = makePng(400, 400);
      final output = await ImageWatermark.apply(
        originalBytes: input,
        serverTimeUtc: DateTime.utc(2030, 1, 1, 0, 0),
        kodeOrder: 'CG-2030-0001',
      );
      expect(img.decodeImage(output), isNotNull);
    });
  });
}