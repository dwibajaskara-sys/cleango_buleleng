import 'package:intl/intl.dart';

abstract final class Formatters {
  static final _rupiahNumber = NumberFormat.decimalPattern('id_ID')
    ..maximumFractionDigits = 0
    ..minimumFractionDigits = 0;
  static final _distanceNumber = NumberFormat.decimalPattern('id_ID')
    ..maximumFractionDigits = 1
    ..minimumFractionDigits = 0;

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String rupiah(num amount) {
    if (!amount.isFinite) {
      throw ArgumentError.value(amount, 'amount', 'Harus berupa angka finite.');
    }
    return 'Rp${_rupiahNumber.format(amount)}';
  }

  static String date(DateTime value) {
    final wita = _toWita(value);
    return '${wita.day} ${_monthNames[wita.month - 1]} ${wita.year}';
  }

  static String time(DateTime value) {
    final wita = _toWita(value);
    final hour = wita.hour.toString().padLeft(2, '0');
    final minute = wita.minute.toString().padLeft(2, '0');
    return '$hour:$minute WITA';
  }

  static String dateTime(DateTime value) => '${date(value)}, ${time(value)}';

  static String distance(double kilometers) {
    if (!kilometers.isFinite || kilometers < 0) {
      throw ArgumentError.value(
        kilometers,
        'kilometers',
        'Jarak harus berupa angka finite dan tidak negatif.',
      );
    }
    return '${_distanceNumber.format(kilometers)} km';
  }

  static DateTime _toWita(DateTime value) =>
      value.toUtc().add(const Duration(hours: 8));
}
