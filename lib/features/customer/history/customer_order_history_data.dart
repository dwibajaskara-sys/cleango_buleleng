import '../../../models/order_history_entry.dart';

class CustomerOrderHistoryData {
  const CustomerOrderHistoryData({
    required this.entries,
    required this.isOffline,
    this.warning,
  });

  final List<OrderHistoryEntry> entries;
  final bool isOffline;
  final Object? warning;
}

abstract interface class CustomerOrderHistoryDataSource {
  Future<CustomerOrderHistoryData> loadHistory();

  Stream<bool> get connectivityChanges;
}
