import 'package:equatable/equatable.dart';

class TodayEarningResponse extends Equatable {
  final bool? success;
  final double? todayEarnings;

  const TodayEarningResponse({this.success, this.todayEarnings});

  factory TodayEarningResponse.fromMap(Map<String, dynamic> data) {
    return TodayEarningResponse(
      success: data['success'] as bool?,
      todayEarnings: _asDouble(data['today_earnings']),
    );
  }

  Map<String, dynamic> toMap() => {
    'success': success,
    'today_earnings': todayEarnings,
  };

  factory TodayEarningResponse.fromJson(Map<String, dynamic> data) =>
      TodayEarningResponse.fromMap(data);

  /// `dart:convert`
  ///
  Map<String, dynamic> toJson() => toMap();

  TodayEarningResponse copyWith({bool? success, double? todayEarnings}) {
    return TodayEarningResponse(
      success: success ?? this.success,
      todayEarnings: todayEarnings ?? this.todayEarnings,
    );
  }

  @override
  bool get stringify => true;

  @override
  List<Object?> get props => [success, todayEarnings];
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
