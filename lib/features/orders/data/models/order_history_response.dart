class OrderHistoryResponse {
  bool? success;
  List<Orders>? orders;

  OrderHistoryResponse({this.success, this.orders});

  factory OrderHistoryResponse.fromResponse(dynamic response) {
    if (response is List) {
      return OrderHistoryResponse(
        success: true,
        orders: response
            .whereType<Map>()
            .map((item) => Orders.fromJson(Map<String, dynamic>.from(item)))
            .toList(),
      );
    }

    if (response is Map) {
      return OrderHistoryResponse.fromJson(Map<String, dynamic>.from(response));
    }

    throw const FormatException('Invalid order history response');
  }

  OrderHistoryResponse.fromJson(Map<String, dynamic> json) {
    success = json['success'];
    final responseOrders = json['orders'];
    orders = responseOrders is List
        ? responseOrders
              .whereType<Map>()
              .map((item) => Orders.fromJson(Map<String, dynamic>.from(item)))
              .toList()
        : <Orders>[];
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'orders': (orders ?? const <Orders>[])
          .map((order) => order.toJson())
          .toList(),
    };
  }
}

class Orders {
  int? id;
  String? orderUuid;
  int? driverId;
  int? userId;
  String? marchentId;
  String? receiverName;
  String? receiverPhone;
  String? shippingAddress;
  String? totalAmount;
  String? additionalNotes;
  String? orderCategory;
  String? payeer;
  String? senderLongitude;
  String? senderLatitude;
  String? senderCoordinates;
  String? pickupLocation;
  String? receiverLongitude;
  String? receiverLatitude;
  String? receiverCoordinates;
  String? deliveryLocation;
  String? paymentMethod;
  String? paymentStatus;
  String? deliveryType;
  String? deliveryScope;
  String? scheduledPickupTime;
  String? scheduledDeliveryTime;
  String? orderPriority;
  String? fragileHandling;
  String? vechicleType;
  String? trackingNumber;
  String? couponCode;
  String? discountAmount;
  String? taxAmount;
  String? deliveryFee;
  String? orderQrcode;
  String? status;
  String? remarks;
  String? createdAt;
  String? updatedAt;

  Orders({
    this.id,
    this.orderUuid,
    this.driverId,
    this.userId,
    this.marchentId,
    this.receiverName,
    this.receiverPhone,
    this.shippingAddress,
    this.totalAmount,
    this.additionalNotes,
    this.orderCategory,
    this.payeer,
    this.senderLongitude,
    this.senderLatitude,
    this.senderCoordinates,
    this.pickupLocation,
    this.receiverLongitude,
    this.receiverLatitude,
    this.receiverCoordinates,
    this.deliveryLocation,
    this.paymentMethod,
    this.paymentStatus,
    this.deliveryType,
    this.deliveryScope,
    this.scheduledPickupTime,
    this.scheduledDeliveryTime,
    this.orderPriority,
    this.fragileHandling,
    this.vechicleType,
    this.trackingNumber,
    this.couponCode,
    this.discountAmount,
    this.taxAmount,
    this.deliveryFee,
    this.orderQrcode,
    this.status,
    this.remarks,
    this.createdAt,
    this.updatedAt,
  });

  Orders.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    orderUuid = json['order_uuid'];
    driverId = json['driver_id'];
    userId = json['user_id'];
    marchentId = json['marchent_id'];
    receiverName = json['receiver_name'];
    receiverPhone = json['receiver_phone'];
    shippingAddress = json['shipping_address'];
    totalAmount = json['total_amount'];
    additionalNotes = json['additional_notes'];
    orderCategory = json['order_category'];
    payeer = json['payeer'];
    senderLongitude = json['sender_longitude'];
    senderLatitude = json['sender_latitude'];
    senderCoordinates = json['sender_coordinates'];
    pickupLocation = json['pickup_location'];
    receiverLongitude = json['receiver_longitude'];
    receiverLatitude = json['receiver_latitude'];
    receiverCoordinates = json['receiver_coordinates'];
    deliveryLocation = json['delivery_location'];
    paymentMethod = json['payment_method'];
    paymentStatus = json['payment_status'];
    deliveryType = json['delivery_type'];
    deliveryScope = json['delivery_scope'];
    scheduledPickupTime = json['scheduled_pickup_time'];
    scheduledDeliveryTime = json['scheduled_delivery_time'];
    orderPriority = json['order_priority'];
    fragileHandling = json['fragile_handling'];
    vechicleType = json['vechicle_type'];
    trackingNumber = json['tracking_number'];
    couponCode = json['coupon_code'];
    discountAmount = json['discount_amount'];
    taxAmount = json['tax_amount'];
    deliveryFee = json['delivery_fee'];
    orderQrcode = json['order_qrcode'];
    status = json['status'];
    remarks = json['remarks'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_uuid': orderUuid,
      'driver_id': driverId,
      'user_id': userId,
      'marchent_id': marchentId,
      'receiver_name': receiverName,
      'receiver_phone': receiverPhone,
      'shipping_address': shippingAddress,
      'total_amount': totalAmount,
      'additional_notes': additionalNotes,
      'order_category': orderCategory,
      'payeer': payeer,
      'sender_longitude': senderLongitude,
      'sender_latitude': senderLatitude,
      'sender_coordinates': senderCoordinates,
      'pickup_location': pickupLocation,
      'receiver_longitude': receiverLongitude,
      'receiver_latitude': receiverLatitude,
      'receiver_coordinates': receiverCoordinates,
      'delivery_location': deliveryLocation,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'delivery_type': deliveryType,
      'delivery_scope': deliveryScope,
      'scheduled_pickup_time': scheduledPickupTime,
      'scheduled_delivery_time': scheduledDeliveryTime,
      'order_priority': orderPriority,
      'fragile_handling': fragileHandling,
      'vechicle_type': vechicleType,
      'tracking_number': trackingNumber,
      'coupon_code': couponCode,
      'discount_amount': discountAmount,
      'tax_amount': taxAmount,
      'delivery_fee': deliveryFee,
      'order_qrcode': orderQrcode,
      'status': status,
      'remarks': remarks,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
