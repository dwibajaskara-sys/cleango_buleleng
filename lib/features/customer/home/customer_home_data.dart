import '../../../models/order.dart';
import '../../../models/service.dart';

class CustomerHomeData {
  const CustomerHomeData({
    required this.services,
    required this.activeOrders,
    required this.serviceNames,
  });

  final List<Service> services;
  final List<Order> activeOrders;
  final Map<String, String> serviceNames;
}
