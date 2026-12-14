import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/available_package.dart';

abstract class PackageRepository {
  Future<Either<Failure, DataSnapshot<List<AvailablePackageModel>>>>
  getPacakge();
}
