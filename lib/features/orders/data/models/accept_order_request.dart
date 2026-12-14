class AcceptOrderRequest {
  final int orderId;

  const AcceptOrderRequest({required this.orderId});

  factory AcceptOrderRequest.fromJson(Map<String, dynamic> json) {
    return AcceptOrderRequest(orderId: json['order_id'] as int);
  }

  Map<String, dynamic> toJson() {
    return {'order_id': orderId};
  }
}
