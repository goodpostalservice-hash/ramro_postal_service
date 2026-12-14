import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/today_earning_response.dart';
import '../../data/models/earning_response.dart';

abstract class EarningRepository {
  Future<Either<Failure, DataSnapshot<TodayEarningResponse>>> getTodayEarning();

  Future<Either<Failure, DataSnapshot<EarningResponse>>> getEarning();
}
