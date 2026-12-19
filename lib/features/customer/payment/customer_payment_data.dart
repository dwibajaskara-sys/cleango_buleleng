import '../../../models/mitra_public.dart';
import '../../../models/order.dart';
import '../../../models/payment.dart';

class CustomerPaymentData {
  const CustomerPaymentData({
    required this.order,
    this.latestPayment,
    this.mitra,
  });

  final Order order;
  final Payment? latestPayment;
  final MitraPublic? mitra;

  bool get canSubmitPayment {
    final payment = latestPayment;
    return order.status == OrderStatus.menungguPembayaran &&
        (payment == null || payment.status == PaymentStatus.ditolak);
  }

  bool get canTransfer {
    final bank = mitra?.rekeningBank?.trim();
    final accountNumber = mitra?.rekeningNo?.trim();
    final accountName = mitra?.rekeningNama?.trim();
    return bank != null &&
        bank.isNotEmpty &&
        accountNumber != null &&
        accountNumber.isNotEmpty &&
        accountName != null &&
        accountName.isNotEmpty;
  }
}

abstract interface class CustomerPaymentDataSource {
  Future<CustomerPaymentData> loadPayment(String orderId);

  Future<void> submitPayment(
    Order order, {
    required PaymentMethod method,
    String? proofPath,
  });
}

abstract interface class PaymentConfirmationDataSource {
  Future<Payment> confirmPayment({
    required String paymentId,
    required bool accept,
    String? rejectionReason,
  });

  Future<Uri> createPaymentProofSignedUrl(String storagePath);
}
