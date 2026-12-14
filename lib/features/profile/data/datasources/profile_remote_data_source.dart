import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ramro_postal_service/core/constants/api_constants.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';

import '../../../../core/network/api_client.dart';
import '../models/profile_response.dart';
import '../models/update_profile_request.dart';
import '../models/update_profile_response.dart';

abstract class ProfileRemoteDataSource {
  Future<ProfileResponse> getprofile();
  Future<UpdateProfileResponse> updateProfile(UpdateProfileRequest request);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  final ApiClient apiClient;
  const ProfileRemoteDataSourceImpl({required this.apiClient});
  @override
  Future<ProfileResponse> getprofile() async {
    final endpoint = _profileEndpoint();
    final response = await apiClient.get(
      endpoint,
      needToken: true,
      checkConnectivity: true,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      maxRetries: 1,
    );

    final profile = ProfileResponse.fromJson(_responseMap(response.data));
    final hasIdentity =
        profile.id != null ||
        (profile.uuid?.trim().isNotEmpty ?? false) ||
        (profile.phone?.trim().isNotEmpty ?? false);
    if (!hasIdentity) {
      throw const ServerException('Invalid profile data');
    }
    return profile;
  }

  @override
  Future<UpdateProfileResponse> updateProfile(
    UpdateProfileRequest request,
  ) async {
    final endpoint = _updateProfileEndpoint();
    final imagePath = request.imagePath?.trim();
    final response = imagePath != null && imagePath.isNotEmpty
        ? await apiClient.upload(
            endpoint,
            fields: request.toJson(),
            files: {'image': await _createImagePart(imagePath)},
            needToken: true,
            sendTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 60),
          )
        : await apiClient.post(
            endpoint,
            queryParameters: request.toJson(),
            needToken: true,
          );

    try {
      return UpdateProfileResponse.fromSuccessfulPayload(response.data);
    } on FormatException {
      throw const ServerException('Invalid profile update response');
    }
  }

  String _profileEndpoint() {
    switch (_currentRole()) {
      case 'user':
        return ApiConstant.profile;
      case 'driver':
        return ApiConstant.driverProfile;
      default:
        throw const UnauthorizedException('A valid user session is required');
    }
  }

  String _updateProfileEndpoint() {
    switch (_currentRole()) {
      case 'user':
        return ApiConstant.updateProfile;
      case 'driver':
        return ApiConstant.driverUpdateProfile;
      default:
        throw const UnauthorizedException('A valid user session is required');
    }
  }

  String _currentRole() {
    return SStorageUtil.getUserRole() ?? '';
  }

  Future<MultipartFile> _createImagePart(String imagePath) async {
    final imageFile = File(imagePath);
    try {
      if (!await imageFile.exists()) {
        throw const ApiException('The selected image is no longer available.');
      }
      if (await imageFile.length() <= 0) {
        throw const ApiException('The selected image is empty.');
      }

      final filename = imagePath.split(RegExp(r'[/\\]')).last;
      final contentType = MultipartFile.lookupMediaType(filename);
      if (contentType?.type != 'image') {
        throw const ApiException('Please select a supported image file.');
      }

      return MultipartFile.fromFile(
        imagePath,
        filename: filename,
        contentType: contentType,
      );
    } on ApiException {
      rethrow;
    } on FileSystemException {
      throw const ApiException('The selected image could not be read.');
    }
  }

  Map<String, dynamic> _responseMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const ServerException('Invalid profile response');
  }
}
