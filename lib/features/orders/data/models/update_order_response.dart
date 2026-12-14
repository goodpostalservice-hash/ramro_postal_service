class UpdateOrderResponse {
  final bool success;
  final String message;

  const UpdateOrderResponse({required this.success, required this.message});

  factory UpdateOrderResponse.fromJson(Map<String, dynamic> json) {
    final rawSuccess = json['success'];
    return UpdateOrderResponse(
      success: rawSuccess == true || rawSuccess == 1 || rawSuccess == '1',
      message: json['message']?.toString() ?? 'Order status updated',
    );
  }

  Map<String, dynamic> toJson() {
    return {'success': success, 'message': message};
  }
}
