abstract final class Validators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bagian ini wajib diisi.';
    }
    return null;
  }

  static String? email(String? value) {
    final requiredError = requiredField(value);
    if (requiredError != null) {
      return requiredError;
    }

    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Masukkan email yang valid.';
    }
    return null;
  }

  static String? address(String? value) {
    final normalized = value?.trim() ?? '';
    if (normalized.isEmpty) {
      return 'Alamat wajib diisi.';
    }
    if (normalized.length < 10 || normalized.length > 200) {
      return 'Alamat harus terdiri dari 10–200 karakter.';
    }
    return null;
  }

  static String? optionalNote(String? value) {
    if ((value?.length ?? 0) > 200) {
      return 'Catatan maksimal 200 karakter.';
    }
    return null;
  }

  static String? integerInRange(
    String? value, {
    required int minimum,
    required int maximum,
  }) {
    final requiredError = requiredField(value);
    if (requiredError != null) {
      return requiredError;
    }

    if (minimum > maximum) {
      throw ArgumentError.value(
        minimum,
        'minimum',
        'Tidak boleh lebih besar dari maximum.',
      );
    }

    final number = int.tryParse(value!.trim());
    if (number == null || number < minimum || number > maximum) {
      return 'Masukkan bilangan bulat antara $minimum–$maximum.';
    }
    return null;
  }

  /// Default values are fallbacks; callers must supply values from
  /// `app_settings` (`jadwal_min_jam` and `jadwal_maks_hari`).
  static String? scheduledAt(
    DateTime? value, {
    DateTime? now,
    int minimumHours = 2,
    int maximumDays = 7,
  }) {
    if (value == null) {
      return 'Jadwal wajib diisi.';
    }

    final currentTime = now ?? DateTime.now();
    if (value.isBefore(currentTime.add(Duration(hours: minimumHours)))) {
      return 'Jadwal paling cepat $minimumHours jam dari sekarang.';
    }
    if (value.isAfter(currentTime.add(Duration(days: maximumDays)))) {
      return 'Jadwal paling lambat $maximumDays hari dari sekarang.';
    }
    return null;
  }
}
