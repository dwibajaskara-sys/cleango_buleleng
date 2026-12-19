import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Format keluaran watermark.
enum WatermarkOutputFormat { png, jpeg }

/// Dilempar bila byte gambar tidak bisa dibaca/di-decode.
class WatermarkException implements Exception {
  const WatermarkException(this.message);

  final String message;

  @override
  String toString() => 'WatermarkException: $message';
}

/// Membakar watermark 2 baris (waktu server WITA + kode order) ke piksel
/// foto sebelum/sesudah, sesuai DESIGN_SYSTEM.md §10.
///
/// Fungsi ini murni: tidak membaca file, tidak memanggil Supabase, tidak
/// memakai jam perangkat. Waktu server dan kode order dikirim pemanggil
/// (Repository T23) dari RPC `server_time` dan order.
class ImageWatermark {
  const ImageWatermark._();

  // Nama bulan Indonesia — sengaja tidak pakai intl agar tidak bergantung
  // pada initializeDateFormatting('id_ID') di main.dart (milik Kara).
  static const List<String> _bulanIndonesia = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  // WITA = UTC+8 (ARCHITECTURE.md §9).
  static const Duration _witaOffset = Duration(hours: 8);

  static Future<Uint8List> apply({
    required Uint8List originalBytes,
    required DateTime serverTimeUtc,
    required String kodeOrder,
    WatermarkOutputFormat outputFormat = WatermarkOutputFormat.png,
  }) async {
    if (originalBytes.isEmpty) {
      throw const WatermarkException('Isi foto kosong atau tidak dapat dibaca.');
    }
    if (kodeOrder.trim().isEmpty) {
      throw ArgumentError.value(kodeOrder, 'kodeOrder', 'Kode order wajib diisi.');
    }

    final decoded = img.decodeImage(originalBytes);
    if (decoded == null) {
      throw const WatermarkException('Format foto tidak dikenali.');
    }

    // Pastikan kanal warna konsisten (RGBA) agar fillRect/alpha bekerja.
    final canvas = decoded.convert(numChannels: 4);
    final width = canvas.width;
    final height = canvas.height;

    // Teks 2 baris: waktu WITA + kode order.
    final waktuText = _formatWaktuWita(serverTimeUtc);
    final kodeText = _trimKode(kodeOrder.trim(), maxChars: 32);

    // Ukuran font proporsional 3–4% lebar foto, dibatasi 12–36 px.
    final fontSize = (width * 0.035).round().clamp(12, 36);
    final lineGap = (fontSize * 0.25).round().clamp(2, 8);
    final padX = (fontSize * 0.6).round().clamp(6, 12);
    final padY = (fontSize * 0.4).round().clamp(4, 8);
    final margin = (fontSize * 0.5).round().clamp(6, 12);
    final radius = (fontSize * 0.3).round().clamp(4, 8);

    // Ukur lebar teks dengan font bitmap bawaan package:image.
    final font = _pickFont(fontSize);
    final w1 = _textWidth(font, waktuText);
    final w2 = _textWidth(font, kodeText);
    final textW = w1 > w2 ? w1 : w2;
    final lineH = fontSize;
    final boxW = textW + padX * 2;
    final boxH = lineH * 2 + lineGap + padY * 2;

    // Posisi kotak: pojok kanan bawah, margin dari tepi.
    final boxX = (width - boxW - margin).clamp(0, width - 1);
    final boxY = (height - boxH - margin).clamp(0, height - 1);

    // Latar hitam semi-transparan (~55%) + sudut membulat kecil.
    _fillRoundedRect(
      canvas,
      x: boxX,
      y: boxY,
      w: boxW,
      h: boxH,
      radius: radius,
      color: img.ColorRgba8(0, 0, 0, 140),
    );

    // Teks putih, 2 baris, rata kiri di dalam kotak.
    final textX = boxX + padX;
    final textY1 = boxY + padY;
    final textY2 = textY1 + lineH + lineGap;

    img.drawString(canvas, waktuText, font: font, x: textX, y: textY1,
        color: img.ColorRgba8(255, 255, 255, 255));
    img.drawString(canvas, kodeText, font: font, x: textX, y: textY2,
        color: img.ColorRgba8(255, 255, 255, 255));

    // Encode sesuai format yang diminta.
    return switch (outputFormat) {
      WatermarkOutputFormat.png => Uint8List.fromList(img.encodePng(canvas)),
      WatermarkOutputFormat.jpeg =>
        Uint8List.fromList(img.encodeJpg(canvas, quality: 90)),
    };
  }

  // ---- Helper internal ----

  static String _formatWaktuWita(DateTime serverTimeUtc) {
    final wita = serverTimeUtc.toUtc().add(_witaOffset);
    final bulan = _bulanIndonesia[wita.month - 1];
    final hh = wita.hour.toString().padLeft(2, '0');
    final mm = wita.minute.toString().padLeft(2, '0');
    return '${wita.day} $bulan ${wita.year} $hh:$mm WITA';
  }

  static String _trimKode(String kode, {required int maxChars}) {
    if (kode.length <= maxChars) return kode;
    return '${kode.substring(0, maxChars - 1)}…';
  }

  static img.BitmapFont _pickFont(int fontSize) {
    if (fontSize >= 24) return img.arial24;
    return img.arial14;
  }

  static int _textWidth(img.BitmapFont font, String text) {
    var total = 0;
    for (final rune in text.runes) {
      final ch = font.characters[rune];
      if (ch != null) {
        total += ch.xAdvance;
      } else {
        total += font.base ~/ 2;
      }
    }
    return total;
  }

  static void _fillRoundedRect(
    img.Image canvas, {
    required int x,
    required int y,
    required int w,
    required int h,
    required int radius,
    required img.Color color,
  }) {
    img.fillRect(canvas, x1: x + radius, y1: y, x2: x + w - radius, y2: y + h, color: color);
    img.fillRect(canvas, x1: x, y1: y + radius, x2: x + w, y2: y + h - radius, color: color);
    _corner(canvas, x, y, radius, color, flipX: false, flipY: false);
    _corner(canvas, x + w - radius, y, radius, color, flipX: true, flipY: false);
    _corner(canvas, x, y + h - radius, radius, color, flipX: false, flipY: true);
    _corner(canvas, x + w - radius, y + h - radius, radius, color, flipX: true, flipY: true);
  }

  static void _corner(
    img.Image canvas,
    int cx,
    int cy,
    int r,
    img.Color color, {
    required bool flipX,
    required bool flipY,
  }) {
    for (var dy = 0; dy < r; dy++) {
      final dxMax = (r - dy).clamp(0, r);
      for (var dx = 0; dx < dxMax; dx++) {
        final px = flipX ? cx + r - 1 - dx : cx + dx;
        final py = flipY ? cy + r - 1 - dy : cy + dy;
        if (px >= 0 && py >= 0 && px < canvas.width && py < canvas.height) {
          canvas.setPixel(px, py, color);
        }
      }
    }
  }
}