import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/saved_address_response.dart';
import '../repositories/address_repository.dart';

class GetsavedaddressUseCase
    extends UseCase<DataSnapshot<SavedAddressResponse>, NoParams> {
  final AddressRepository repository;

  GetsavedaddressUseCase(this.repository);

  @override
  Future<Either<Failure, DataSnapshot<SavedAddressResponse>>> call(
    NoParams params,
  ) {
    return repository.getsavedaddress();
  }

  Future<Either<Failure, DataSnapshot<SavedAddressResponse>>> refresh() {
    return repository.getsavedaddress(forceRefresh: true);
  }
}
