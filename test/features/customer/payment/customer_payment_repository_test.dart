import 'package:cleango_buleleng/features/customer/payment/customer_payment_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the required private proof object path', () {
    expect(
      CustomerPaymentRepository.buildProofStoragePath(
        userId: 'user-id',
        orderId: 'order-id',
      ),
      'user-id/order-id/bukti.jpg',
    );
  });
}
