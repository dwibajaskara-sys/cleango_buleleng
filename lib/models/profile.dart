class Profile {
  const Profile({
    required this.id,
    required this.role,
    required this.nama,
    this.noHp,
    this.email,
    this.alamatDefault,
    this.fotoProfilUrl,
    required this.isVerified,
    required this.isOnline,
    required this.isSuspended,
    this.areaLayanan,
    this.rekeningBank,
    this.rekeningNo,
    this.rekeningNama,
    required this.ratingRata,
    required this.createdAt,
  });

  final String id;
  final ProfileRole role;
  final String nama;
  final String? noHp;
  final String? email;
  final String? alamatDefault;
  final String? fotoProfilUrl;
  final bool isVerified;
  final bool isOnline;
  final bool isSuspended;
  final String? areaLayanan;
  final String? rekeningBank;
  final String? rekeningNo;
  final String? rekeningNama;
  final double ratingRata;
  final DateTime createdAt;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    role: ProfileRole.fromJson(json['role']),
    nama: json['nama'] as String,
    noHp: json['no_hp'] as String?,
    email: json['email'] as String?,
    alamatDefault: json['alamat_default'] as String?,
    fotoProfilUrl: json['foto_profil_url'] as String?,
    isVerified: json['is_verified'] as bool,
    isOnline: json['is_online'] as bool,
    isSuspended: json['is_suspended'] as bool,
    areaLayanan: json['area_layanan'] as String?,
    rekeningBank: json['rekening_bank'] as String?,
    rekeningNo: json['rekening_no'] as String?,
    rekeningNama: json['rekening_nama'] as String?,
    ratingRata: (json['rating_rata'] as num).toDouble(),
    createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role.toJson(),
    'nama': nama,
    'no_hp': noHp,
    'email': email,
    'alamat_default': alamatDefault,
    'foto_profil_url': fotoProfilUrl,
    'is_verified': isVerified,
    'is_online': isOnline,
    'is_suspended': isSuspended,
    'area_layanan': areaLayanan,
    'rekening_bank': rekeningBank,
    'rekening_no': rekeningNo,
    'rekening_nama': rekeningNama,
    'rating_rata': ratingRata,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

enum ProfileRole {
  pelanggan,
  mitra,
  admin;

  /// Unknown values throw [FormatException]; the calling Repository must
  /// catch it and expose an error state.
  static ProfileRole fromJson(Object? value) => switch (value) {
    'pelanggan' => ProfileRole.pelanggan,
    'mitra' => ProfileRole.mitra,
    'admin' => ProfileRole.admin,
    _ => throw FormatException('Peran profil tidak dikenal: $value'),
  };

  String toJson() => switch (this) {
    ProfileRole.pelanggan => 'pelanggan',
    ProfileRole.mitra => 'mitra',
    ProfileRole.admin => 'admin',
  };
}
