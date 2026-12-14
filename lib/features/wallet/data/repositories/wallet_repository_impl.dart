import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_remote_data_source.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../models/user_wallet.dart';

class WalletRepositoryImpl implements WalletRepository {
  final WalletRemoteDataSource remoteDataSource;
  const WalletRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, DataSnapshot<UserWallet>>> getWallet() async {
    try {
      return Right(DataSnapshot.remote(await remoteDataSource.getWallet()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }
}
