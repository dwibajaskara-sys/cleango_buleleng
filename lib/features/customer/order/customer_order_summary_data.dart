import '../../../models/order.dart';
import 'customer_order_form_data.dart';

class CustomerOrderPriceSummary {
  const CustomerOrderPriceSummary({
    required this.hargaPokok,
    required this.totalAddon,
    required this.estimasiHarga,
    required this.biayaJarakMaks,
    required this.totalMaksimal,
  });

  final int hargaPokok;
  final int totalAddon;
  final int estimasiHarga;
  final int biayaJarakMaks;
  final int totalMaksimal;
}

class CustomerOrderSubmissionResult {
  const CustomerOrderSubmissionResult({
    required this.order,
    this.cleanupError,
  });

  final Order order;
  final Object? cleanupError;
}

abstract interface class CustomerOrderSummaryDataSource {
  Future<CustomerOrderPriceSummary> loadPriceSummary(
    OrderFormSubmission submission,
  );

  Future<CustomerOrderSubmissionResult> submitOrder(
    OrderFormSubmission submission,
  );
}
