class MitraDocument {
  const MitraDocument({
    required this.id,
    required this.mitraId,
    required this.fotoKtpUrl,
    required this.fotoDiriUrl,
    this.keahlian,
    required this.status,
    this.catatanAdmin,
    required this.createdAt,
  });

  final String id;
  final String mitraId;
  final String fotoKtpUrl;
  final String fotoDiriUrl;
  final String? keahlian;
  final MitraDocumentStatus status;
  final String? catatanAdmin;
  final DateTime createdAt;

  factory MitraDocument.fromJson(Map<String, dynamic> json) => MitraDocument(
    id: json['id'] as String,
    mitraId: json['mitra_id'] as String,
    fotoKtpUrl: json['foto_ktp_url'] as String,
    fotoDiriUrl: json['foto_diri_url'] as String,
    keahlian: json['keahlian'] as String?,
    status: MitraDocumentStatus.fromJson(json['status']),
    catatanAdmin: json['catatan_admin'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'mitra_id': mitraId,
    'foto_ktp_url': fotoKtpUrl,
    'foto_diri_url': fotoDiriUrl,
    'keahlian': keahlian,
    'status': status.toJson(),
    'catatan_admin': catatanAdmin,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

enum MitraDocumentStatus {
  menunggu,
  approved,
  rejected;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static MitraDocumentStatus fromJson(Object? value) => switch (value) {
    'menunggu' => MitraDocumentStatus.menunggu,
    'approved' => MitraDocumentStatus.approved,
    'rejected' => MitraDocumentStatus.rejected,
    _ => throw FormatException('Status dokumen mitra tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    MitraDocumentStatus.menunggu => 'menunggu',
    MitraDocumentStatus.approved => 'approved',
    MitraDocumentStatus.rejected => 'rejected',
  };
}
