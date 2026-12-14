import 'order.dart';

class OrderDetailsResponse extends Order {
  bool? success;
  Order? order;

  OrderDetailsResponse({this.success, this.order});

  OrderDetailsResponse.fromJson(Map<String, dynamic> json) {
    success = json['success'];
    final rawOrder = json['order'] ?? json['data'];
    order = rawOrder is Map
        ? Order.fromJson(Map<String, dynamic>.from(rawOrder))
        : null;
  }

  @override
  Map<String, dynamic> toJson() {
    return {'success': success, 'order': order?.toJson()};
  }
}
