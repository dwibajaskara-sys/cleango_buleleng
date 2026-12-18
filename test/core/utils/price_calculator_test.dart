import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/core/utils/price_calculator.dart';
import 'package:cleango_buleleng/models/service.dart';
import 'package:cleango_buleleng/models/service_addon.dart';

Service _service({required int tariff, required ServiceUnit unit}) => Service(
  id: 'service-id',
  nama: 'Layanan Uji',
  tarifDasar: tariff,
  satuan: unit,
  aktif: true,
  createdAt: DateTime.utc(2026),
);

ServiceAddon _addOn(int price) => ServiceAddon(
  id: 'addon-$price',
  nama: 'Add-on Uji',
  harga: price,
  aktif: true,
);

void main() {
  group('PriceCalculator', () {
    test('calculates per-order price with and without add-ons', () {
      final service = _service(tariff: 60000, unit: ServiceUnit.perOrder);

      expect(
        PriceCalculator.calculate(
          service: service,
          biayaJarakMaks: 20000,
        ).estimasiHarga,
        60000,
      );
      expect(
        PriceCalculator.calculate(
          service: service,
          addOns: [_addOn(30000)],
          biayaJarakMaks: 20000,
        ).estimasiHarga,
        90000,
      );
    });

    test('calculates per-square-meter price and rejects invalid area', () {
      final service = _service(tariff: 5000, unit: ServiceUnit.perM2);

      final withoutAddOn = PriceCalculator.calculate(
        service: service,
        luasM2: 20,
        biayaJarakMaks: 20000,
      );
      final withAddOn = PriceCalculator.calculate(
        service: service,
        addOns: [_addOn(15000)],
        luasM2: 20,
        biayaJarakMaks: 20000,
      );

      expect(withoutAddOn.estimasiHarga, 100000);
      expect(withAddOn.estimasiHarga, 115000);
      for (final area in [0, 501]) {
        expect(
          () => PriceCalculator.calculate(
            service: service,
            luasM2: area,
            biayaJarakMaks: 20000,
          ),
          throwsArgumentError,
        );
      }
    });

    test('calculates per-hour price and rejects invalid duration', () {
      final service = _service(tariff: 40000, unit: ServiceUnit.perJam);

      final withoutAddOn = PriceCalculator.calculate(
        service: service,
        durasiJam: 3,
        biayaJarakMaks: 20000,
      );
      final withAddOn = PriceCalculator.calculate(
        service: service,
        addOns: [_addOn(15000)],
        durasiJam: 3,
        biayaJarakMaks: 20000,
      );

      expect(withoutAddOn.estimasiHarga, 120000);
      expect(withAddOn.estimasiHarga, 135000);
      for (final duration in [0, 9]) {
        expect(
          () => PriceCalculator.calculate(
            service: service,
            durasiJam: duration,
            biayaJarakMaks: 20000,
          ),
          throwsArgumentError,
        );
      }
    });

    test('adds the maximum distance cost to the estimate', () {
      final result = PriceCalculator.calculate(
        service: _service(tariff: 60000, unit: ServiceUnit.perOrder),
        addOns: [_addOn(30000)],
        biayaJarakMaks: 20000,
      );

      expect(result.estimasiHarga, 90000);
      expect(result.totalMaksimal, 110000);
    });
  });
}
