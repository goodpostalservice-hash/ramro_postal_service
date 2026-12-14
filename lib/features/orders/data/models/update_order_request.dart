class UpdateOrderRequest {
  final int orderId;
  final String status;

  const UpdateOrderRequest({required this.orderId, required this.status});

  factory UpdateOrderRequest.fromJson(Map<String, dynamic> json) {
    return UpdateOrderRequest(
      orderId: int.parse(json['order_id'].toString()),
      status: json['status'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {'order_id': orderId, 'status': status};
  }
}
