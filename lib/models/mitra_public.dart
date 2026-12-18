class MitraPublic {
  const MitraPublic({
    required this.id,
    required this.nama,
    this.fotoProfilUrl,
    required this.ratingRata,
    this.areaLayanan,
    this.noHp,
    this.rekeningBank,
    this.rekeningNo,
    this.rekeningNama,
  });

  final String id;
  final String nama;
  final String? fotoProfilUrl;
  final double ratingRata;
  final String? areaLayanan;
  final String? noHp;
  final String? rekeningBank;
  final String? rekeningNo;
  final String? rekeningNama;

  factory MitraPublic.fromJson(Map<String, dynamic> json) => MitraPublic(
    id: json['id'] as String,
    nama: json['nama'] as String,
    fotoProfilUrl: json['foto_profil_url'] as String?,
    ratingRata: (json['rating_rata'] as num).toDouble(),
    areaLayanan: json['area_layanan'] as String?,
    noHp: json['no_hp'] as String?,
    rekeningBank: json['rekening_bank'] as String?,
    rekeningNo: json['rekening_no'] as String?,
    rekeningNama: json['rekening_nama'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'foto_profil_url': fotoProfilUrl,
    'rating_rata': ratingRata,
    'area_layanan': areaLayanan,
    'no_hp': noHp,
    'rekening_bank': rekeningBank,
    'rekening_no': rekeningNo,
    'rekening_nama': rekeningNama,
  };
}
