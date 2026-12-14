import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/user_wallet.dart';

abstract class WalletRepository {
  Future<Either<Failure, DataSnapshot<UserWallet>>> getWallet();
}
