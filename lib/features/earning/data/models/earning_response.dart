import 'package:equatable/equatable.dart';

class EarningResponse extends Equatable {
  final bool? success;
  final double? earnings;

  const EarningResponse({this.success, this.earnings});

  factory EarningResponse.fromMap(Map<String, dynamic> data) {
    return EarningResponse(
      success: data['success'] as bool?,
      earnings: _asDouble(data['earnings']),
    );
  }

  Map<String, dynamic> toMap() => {'success': success, 'earnings': earnings};

  factory EarningResponse.fromJson(Map<String, dynamic> data) =>
      EarningResponse.fromMap(data);

  /// `dart:convert`
  ///
  Map<String, dynamic> toJson() => toMap();

  EarningResponse copyWith({bool? success, double? earnings}) {
    return EarningResponse(
      success: success ?? this.success,
      earnings: earnings ?? this.earnings,
    );
  }

  @override
  bool get stringify => true;

  @override
  List<Object?> get props => [success, earnings];
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
