int? _asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  return int.tryParse(value.toString());
}

class Order {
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
  User? user;

  Order({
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
    this.user,
  });

  Order.fromJson(Map<String, dynamic> json) {
    id = _asInt(json['id']);
    orderUuid = json['order_uuid']?.toString();
    driverId = _asInt(json['driver_id']);
    userId = _asInt(json['user_id']);
    marchentId = json['marchent_id']?.toString();
    receiverName = json['receiver_name']?.toString();
    receiverPhone = json['receiver_phone']?.toString();
    shippingAddress = json['shipping_address']?.toString();
    totalAmount = json['total_amount']?.toString();
    additionalNotes = json['additional_notes']?.toString();
    orderCategory = json['order_category']?.toString();
    payeer = json['payeer']?.toString();
    senderLongitude = json['sender_longitude']?.toString();
    senderLatitude = json['sender_latitude']?.toString();
    senderCoordinates = json['sender_coordinates']?.toString();
    pickupLocation = json['pickup_location']?.toString();
    receiverLongitude = json['receiver_longitude']?.toString();
    receiverLatitude = json['receiver_latitude']?.toString();
    receiverCoordinates = json['receiver_coordinates']?.toString();
    deliveryLocation = json['delivery_location']?.toString();
    paymentMethod = json['payment_method']?.toString();
    paymentStatus = json['payment_status']?.toString();
    deliveryType = json['delivery_type']?.toString();
    deliveryScope = json['delivery_scope']?.toString();
    scheduledPickupTime = json['scheduled_pickup_time']?.toString();
    scheduledDeliveryTime = json['scheduled_delivery_time']?.toString();
    orderPriority = json['order_priority']?.toString();
    fragileHandling = json['fragile_handling']?.toString();
    vechicleType = json['vechicle_type']?.toString();
    trackingNumber = json['tracking_number']?.toString();
    couponCode = json['coupon_code']?.toString();
    discountAmount = json['discount_amount']?.toString();
    taxAmount = json['tax_amount']?.toString();
    deliveryFee = json['delivery_fee']?.toString();
    orderQrcode = json['order_qrcode']?.toString();
    status = json['status']?.toString();
    remarks = json['remarks']?.toString();
    createdAt = json['created_at']?.toString();
    updatedAt = json['updated_at']?.toString();
    final rawUser = json['user'];
    user = rawUser is Map
        ? User.fromJson(Map<String, dynamic>.from(rawUser))
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['order_uuid'] = orderUuid;
    data['driver_id'] = driverId;
    data['user_id'] = userId;
    data['marchent_id'] = marchentId;
    data['receiver_name'] = receiverName;
    data['receiver_phone'] = receiverPhone;
    data['shipping_address'] = shippingAddress;
    data['total_amount'] = totalAmount;
    data['additional_notes'] = additionalNotes;
    data['order_category'] = orderCategory;
    data['payeer'] = payeer;
    data['sender_longitude'] = senderLongitude;
    data['sender_latitude'] = senderLatitude;
    data['sender_coordinates'] = senderCoordinates;
    data['pickup_location'] = pickupLocation;
    data['receiver_longitude'] = receiverLongitude;
    data['receiver_latitude'] = receiverLatitude;
    data['receiver_coordinates'] = receiverCoordinates;
    data['delivery_location'] = deliveryLocation;
    data['payment_method'] = paymentMethod;
    data['payment_status'] = paymentStatus;
    data['delivery_type'] = deliveryType;
    data['delivery_scope'] = deliveryScope;
    data['scheduled_pickup_time'] = scheduledPickupTime;
    data['scheduled_delivery_time'] = scheduledDeliveryTime;
    data['order_priority'] = orderPriority;
    data['fragile_handling'] = fragileHandling;
    data['vechicle_type'] = vechicleType;
    data['tracking_number'] = trackingNumber;
    data['coupon_code'] = couponCode;
    data['discount_amount'] = discountAmount;
    data['tax_amount'] = taxAmount;
    data['delivery_fee'] = deliveryFee;
    data['order_qrcode'] = orderQrcode;
    data['status'] = status;
    data['remarks'] = remarks;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    if (user != null) {
      data['user'] = user!.toJson();
    }
    return data;
  }
}

class User {
  int? id;
  String? uuid;
  String? firstName;
  String? lastName;
  String? image;
  String? email;
  String? emailVerifiedAt;
  String? countryCode;
  String? phone;
  int? isPhoneVerified;
  String? currentLatitude;
  String? currentLongitude;
  String? currentCoordinates;
  String? lastCoordinates;
  String? lastLatitude;
  String? lastLongitude;
  String? ipAddress;
  String? lastLoginIp;
  String? lastLoginAt;
  String? userType;
  int? isOnline;
  String? status;
  String? createdAt;
  String? updatedAt;

  User({
    this.id,
    this.uuid,
    this.firstName,
    this.lastName,
    this.image,
    this.email,
    this.emailVerifiedAt,
    this.countryCode,
    this.phone,
    this.isPhoneVerified,
    this.currentLatitude,
    this.currentLongitude,
    this.currentCoordinates,
    this.lastCoordinates,
    this.lastLatitude,
    this.lastLongitude,
    this.ipAddress,
    this.lastLoginIp,
    this.lastLoginAt,
    this.userType,
    this.isOnline,
    this.status,
    this.createdAt,
    this.updatedAt,
  });

  User.fromJson(Map<String, dynamic> json) {
    id = _asInt(json['id']);
    uuid = json['uuid']?.toString();
    firstName = json['first_name']?.toString();
    lastName = json['last_name']?.toString();
    image = json['image']?.toString();
    email = json['email']?.toString();
    emailVerifiedAt = json['email_verified_at']?.toString();
    countryCode = json['country_code']?.toString();
    phone = json['phone']?.toString();
    isPhoneVerified = _asInt(
      json['isPhoneVerified'] ?? json['is_phone_verified'],
    );
    currentLatitude = json['current_latitude']?.toString();
    currentLongitude = json['current_longitude']?.toString();
    currentCoordinates = json['current_coordinates']?.toString();
    lastCoordinates = json['last_coordinates']?.toString();
    lastLatitude = json['last_latitude']?.toString();
    lastLongitude = json['last_longitude']?.toString();
    ipAddress = json['ip_address']?.toString();
    lastLoginIp = json['last_login_ip']?.toString();
    lastLoginAt = json['last_login_at']?.toString();
    userType = json['user_type']?.toString();
    isOnline = _asInt(json['is_online']);
    status = json['status']?.toString();
    createdAt = json['created_at']?.toString();
    updatedAt = json['updated_at']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['uuid'] = uuid;
    data['first_name'] = firstName;
    data['last_name'] = lastName;
    data['image'] = image;
    data['email'] = email;
    data['email_verified_at'] = emailVerifiedAt;
    data['country_code'] = countryCode;
    data['phone'] = phone;
    data['isPhoneVerified'] = isPhoneVerified;
    data['current_latitude'] = currentLatitude;
    data['current_longitude'] = currentLongitude;
    data['current_coordinates'] = currentCoordinates;
    data['last_coordinates'] = lastCoordinates;
    data['last_latitude'] = lastLatitude;
    data['last_longitude'] = lastLongitude;
    data['ip_address'] = ipAddress;
    data['last_login_ip'] = lastLoginIp;
    data['last_login_at'] = lastLoginAt;
    data['user_type'] = userType;
    data['is_online'] = isOnline;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}
