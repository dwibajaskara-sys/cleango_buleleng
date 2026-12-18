class OrderAddon {
  const OrderAddon({
    required this.id,
    required this.orderId,
    required this.addonId,
    required this.nama,
    required this.harga,
  });

  final String id;
  final String orderId;
  final String addonId;
  final String nama;
  final int harga;

  factory OrderAddon.fromJson(Map<String, dynamic> json) => OrderAddon(
    id: json['id'] as String,
    orderId: json['order_id'] as String,
    addonId: json['addon_id'] as String,
    nama: json['nama'] as String,
    harga: (json['harga'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'order_id': orderId,
    'addon_id': addonId,
    'nama': nama,
    'harga': harga,
  };
}
