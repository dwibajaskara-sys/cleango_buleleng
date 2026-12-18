class AppSetting {
  const AppSetting({required this.key, required this.value, this.keterangan});

  final String key;
  final String value;
  final String? keterangan;

  factory AppSetting.fromJson(Map<String, dynamic> json) => AppSetting(
    key: json['key'] as String,
    value: json['value'] as String,
    keterangan: json['keterangan'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'value': value,
    'keterangan': keterangan,
  };
}
