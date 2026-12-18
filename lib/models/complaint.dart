class Complaint {
  const Complaint({
    required this.id,
    required this.orderId,
    required this.pelaporId,
    required this.isi,
    required this.status,
    this.tindakanAdmin,
    this.tanggapanAdmin,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String pelaporId;
  final String isi;
  final ComplaintStatus status;
  final ComplaintAction? tindakanAdmin;
  final String? tanggapanAdmin;
  final DateTime createdAt;

  factory Complaint.fromJson(Map<String, dynamic> json) => Complaint(
    id: json['id'] as String,
    orderId: json['order_id'] as String,
    pelaporId: json['pelapor_id'] as String,
    isi: json['isi'] as String,
    status: ComplaintStatus.fromJson(json['status']),
    tindakanAdmin: json['tindakan_admin'] == null
        ? null
        : ComplaintAction.fromJson(json['tindakan_admin']),
    tanggapanAdmin: json['tanggapan_admin'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'pelapor_id': pelaporId,
    'isi': isi,
    'status': status.toJson(),
    'tindakan_admin': tindakanAdmin?.toJson(),
    'tanggapan_admin': tanggapanAdmin,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

enum ComplaintStatus {
  open,
  diproses,
  selesai;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static ComplaintStatus fromJson(Object? value) => switch (value) {
    'open' => ComplaintStatus.open,
    'diproses' => ComplaintStatus.diproses,
    'selesai' => ComplaintStatus.selesai,
    _ => throw FormatException('Status komplain tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    ComplaintStatus.open => 'open',
    ComplaintStatus.diproses => 'diproses',
    ComplaintStatus.selesai => 'selesai',
  };
}

enum ComplaintAction {
  ditolak,
  peringatanMitra,
  suspendMitra,
  koreksiHarga,
  dispute;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static ComplaintAction fromJson(Object? value) => switch (value) {
    'ditolak' => ComplaintAction.ditolak,
    'peringatan_mitra' => ComplaintAction.peringatanMitra,
    'suspend_mitra' => ComplaintAction.suspendMitra,
    'koreksi_harga' => ComplaintAction.koreksiHarga,
    'dispute' => ComplaintAction.dispute,
    _ => throw FormatException('Tindakan komplain tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    ComplaintAction.ditolak => 'ditolak',
    ComplaintAction.peringatanMitra => 'peringatan_mitra',
    ComplaintAction.suspendMitra => 'suspend_mitra',
    ComplaintAction.koreksiHarga => 'koreksi_harga',
    ComplaintAction.dispute => 'dispute',
  };
}
