import '../../domain/repositories/qr_repository.dart';
import '../datasources/qr_remote_data_source.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../models/generate_qr_request.dart';
import '../models/generated_qr_response.dart';
import '../models/my_qr_response.dart';
import '../models/delete_qr_request.dart';
import '../models/delete_qr_response.dart';

class QrRepositoryImpl implements QrRepository {
  final QrRemoteDataSource remoteDataSource;
  const QrRepositoryImpl({required this.remoteDataSource});
  @override
  Future<Either<Failure, GeneratedQRResponse>> generateqr(
    GenerateQrRequest request,
  ) async {
    try {
      final result = await remoteDataSource.generateqr(request);
      return Right(result);
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, DataSnapshot<List<MyQRResponse>>>> getmyqr({
    bool forceRefresh = false,
  }) async {
    try {
      return Right(DataSnapshot.remote(await remoteDataSource.getmyqr()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, DeleteQrResponse>> deleteQr(
    DeleteQrRequest request,
  ) async {
    try {
      final result = await remoteDataSource.deleteQr(request);
      return Right(result);
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }
}
