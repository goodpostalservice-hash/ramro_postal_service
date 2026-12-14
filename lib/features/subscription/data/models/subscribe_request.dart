class SubscribeRequest {
  final int packageId;

  const SubscribeRequest({required this.packageId});

  factory SubscribeRequest.fromJson(Map<String, dynamic> json) {
    return SubscribeRequest(
      packageId: int.parse(json['package_id'].toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {'package_id': packageId};
  }
}
