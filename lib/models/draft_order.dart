import 'dart:convert';

class DraftOrder {
  const DraftOrder({
    required this.userId,
    this.serviceId,
    this.alamat,
    this.kecamatan,
    this.lat,
    this.lng,
    this.jadwal,
    this.catatan,
    this.faktorSatuan,
    this.addonIds = const [],
    this.fotoLokasiPath,
    this.updatedAt,
  });

  final String userId;
  final String? serviceId;
  final String? alamat;
  final String? kecamatan;
  final double? lat;
  final double? lng;
  final DateTime? jadwal;
  final String? catatan;
  final double? faktorSatuan;
  final List<String> addonIds;
  final String? fotoLokasiPath;
  final DateTime? updatedAt;

  factory DraftOrder.fromDatabaseRow(Map<String, Object?> row) {
    final addonIdsJson = row['addon_ids'] as String?;
    final decodedAddonIds = addonIdsJson == null
        ? const <Object?>[]
        : jsonDecode(addonIdsJson);
    if (decodedAddonIds is! List ||
        decodedAddonIds.any((id) => id is! String)) {
      throw const FormatException('Daftar add-on draft tidak valid.');
    }

    return DraftOrder(
      userId: row['user_id'] as String,
      serviceId: row['service_id'] as String?,
      alamat: row['alamat'] as String?,
      kecamatan: row['kecamatan'] as String?,
      lat: (row['lat'] as num?)?.toDouble(),
      lng: (row['lng'] as num?)?.toDouble(),
      jadwal: _parseDate(row['jadwal'] as String?),
      catatan: row['catatan'] as String?,
      faktorSatuan: (row['faktor_satuan'] as num?)?.toDouble(),
      addonIds: List<String>.unmodifiable(decodedAddonIds.cast<String>()),
      fotoLokasiPath: row['foto_lokasi_path'] as String?,
      updatedAt: _parseDate(row['updated_at'] as String?),
    );
  }

  Map<String, Object?> toDatabaseRow({DateTime? savedAt}) => {
    'user_id': userId,
    'service_id': serviceId,
    'alamat': alamat,
    'kecamatan': kecamatan,
    'lat': lat,
    'lng': lng,
    'jadwal': jadwal?.toUtc().toIso8601String(),
    'catatan': catatan,
    'faktor_satuan': faktorSatuan,
    'addon_ids': jsonEncode(addonIds),
    'foto_lokasi_path': fotoLokasiPath,
    'updated_at': (savedAt ?? updatedAt ?? DateTime.now().toUtc())
        .toUtc()
        .toIso8601String(),
  };

  static DateTime? _parseDate(String? value) =>
      value == null ? null : DateTime.parse(value).toUtc();
}
