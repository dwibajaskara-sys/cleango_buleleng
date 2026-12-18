import '../../models/service.dart';
import '../../models/service_addon.dart';

abstract final class PriceCalculator {
  static ({int estimasiHarga, int totalMaksimal}) calculate({
    required Service service,
    Iterable<ServiceAddon> addOns = const [],
    int? luasM2,
    int? durasiJam,
    required int biayaJarakMaks,
  }) {
    if (service.tarifDasar < 0) {
      throw ArgumentError.value(
        service.tarifDasar,
        'service.tarifDasar',
        'Tarif dasar tidak boleh negatif.',
      );
    }
    if (biayaJarakMaks < 0) {
      throw ArgumentError.value(
        biayaJarakMaks,
        'biayaJarakMaks',
        'Batas biaya jarak tidak boleh negatif.',
      );
    }

    final faktorSatuan = switch (service.satuan) {
      ServiceUnit.perOrder => 1,
      ServiceUnit.perM2 => _requiredFactor(
        luasM2,
        minimum: 1,
        maximum: 500,
        name: 'luasM2',
      ),
      ServiceUnit.perJam => _requiredFactor(
        durasiJam,
        minimum: 1,
        maximum: 8,
        name: 'durasiJam',
      ),
    };

    var totalAddOn = 0;
    for (final addOn in addOns) {
      if (!addOn.aktif) {
        throw ArgumentError.value(
          addOn.id,
          'addOns',
          'Add-on yang dipilih harus aktif.',
        );
      }
      if (addOn.harga < 0) {
        throw ArgumentError.value(
          addOn.harga,
          'addOn.harga',
          'Harga add-on tidak boleh negatif.',
        );
      }
      totalAddOn += addOn.harga;
    }

    final estimasiHarga = service.tarifDasar * faktorSatuan + totalAddOn;
    return (
      estimasiHarga: estimasiHarga,
      totalMaksimal: estimasiHarga + biayaJarakMaks,
    );
  }

  static int _requiredFactor(
    int? value, {
    required int minimum,
    required int maximum,
    required String name,
  }) {
    if (value == null || value < minimum || value > maximum) {
      throw ArgumentError.value(
        value,
        name,
        'Harus berupa bilangan bulat antara $minimum dan $maximum.',
      );
    }
    return value;
  }
}
