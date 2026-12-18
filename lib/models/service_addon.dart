class ServiceAddon {
  const ServiceAddon({
    required this.id,
    required this.nama,
    required this.harga,
    required this.aktif,
  });

  final String id;
  final String nama;
  final int harga;
  final bool aktif;

  factory ServiceAddon.fromJson(Map<String, dynamic> json) => ServiceAddon(
    id: json['id'] as String,
    nama: json['nama'] as String,
    harga: (json['harga'] as num).toInt(),
    aktif: json['aktif'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'harga': harga,
    'aktif': aktif,
  };
}
