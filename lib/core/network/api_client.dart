import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logarte/logarte.dart';
import '../constants/logarte_util.dart';
import '../models/api_response_metadata.dart';
import '../storage/token_provider.dart';
import '../exceptions/api_exceptions.dart';
import 'network_health_observer.dart';

class ApiClient {
  static const _needTokenKey = 'needToken';
  static const _connectTimeoutKey = 'connectTimeout';
  static const _requestStartedAtKey = 'requestStartedAt';
  static const _defaultConnectTimeout = Duration(seconds: 10);
  static const _defaultSendTimeout = Duration(seconds: 25);
  static const _defaultReceiveTimeout = Duration(seconds: 25);
  static const _maximumAutomaticRetries = 2;
  static const _defaultRetryDelay = Duration(milliseconds: 400);
  static const _maxLogLength = 6000;
  static const _redactedValue = '<redacted>';
  static const _sensitiveKeys = {
    'authorization',
    'token',
    'access_token',
    'refresh_token',
    'password',
    'password_confirmation',
    'otp',
    'pin',
    'secret',
    'api_key',
    'apikey',
  };

  final Dio _dio;
  final TokenProvider tokenProvider;
  final Connectivity _connectivity;
  final NetworkHealthObserver? _networkHealthObserver;

  ApiClient({
    required this.tokenProvider,
    Dio? dio,
    Connectivity? connectivity,
    NetworkHealthObserver? networkHealthObserver,
    String? baseUrl,
  }) : _dio = dio ?? Dio(_baseOptions(baseUrl ?? dotenv.get('BASE_URL'))),
       _connectivity = connectivity ?? Connectivity(),
       _networkHealthObserver = networkHealthObserver {
    _addInterceptors();
  }

  static BaseOptions _baseOptions(String baseUrl) {
    return BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: _defaultConnectTimeout,
      receiveTimeout: _defaultReceiveTimeout,
      sendTimeout: _defaultSendTimeout,
      responseType: ResponseType.json,
      contentType: Headers.jsonContentType,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      validateStatus: (status) => status != null && status < 500,
    );
  }

  void _addInterceptors() {
    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final connectTimeout = options.extra[_connectTimeoutKey];
          if (connectTimeout is Duration) {
            options.connectTimeout = connectTimeout;
          }

          if (options.extra[_needTokenKey] != true) {
            return handler.next(options);
          }

          if (_hasAuthorizationHeader(options)) {
            return handler.next(options);
          }

          final token = await tokenProvider.getToken();
          if (token == null || token.isEmpty) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.unknown,
                error: const UnauthorizedException('Token not found'),
              ),
            );
          }

          options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
          return handler.next(options);
        },
      ),
    );
    _dio.interceptors.add(LogarteDioInterceptor(logarte));

    if (kDebugMode) {
      _dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            options.extra[_requestStartedAtKey] =
                DateTime.now().microsecondsSinceEpoch;
            _logApi(
              'REQUEST ${options.method} ${_endpointOf(options.uri)}',
              query: options.queryParameters,
              headers: options.headers,
              body: options.data,
            );
            handler.next(options);
          },
          onResponse: (response, handler) {
            final request = response.requestOptions;
            _logApi(
              'RESPONSE ${response.statusCode} ${request.method} '
              '${_endpointOf(request.uri)}${_elapsedSuffix(request)}',
              body: response.data,
            );
            handler.next(response);
          },
          onError: (error, handler) {
            final request = error.requestOptions;
            _logApi(
              'ERROR ${error.response?.statusCode ?? '-'} ${request.method} '
              '${_endpointOf(request.uri)}${_elapsedSuffix(request)}',
              body: error.response?.data ?? error.message,
            );
            handler.next(error);
          },
        ),
      );
    }
  }

  bool _hasAuthorizationHeader(RequestOptions options) {
    return options.headers.keys.any(
      (key) => key.toLowerCase() == HttpHeaders.authorizationHeader,
    );
  }

  String _endpointOf(Uri uri) {
    return uri.path.isEmpty ? '/' : uri.path;
  }

  String _elapsedSuffix(RequestOptions request) {
    final startedAt = request.extra[_requestStartedAtKey];
    if (startedAt is! int) return '';

    final elapsedMicroseconds =
        DateTime.now().microsecondsSinceEpoch - startedAt;
    return ' (${(elapsedMicroseconds / 1000).round()} ms)';
  }

  void _logApi(
    String title, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    dynamic body,
  }) {
    final lines = <String>['[API] $title'];
    if (query?.isNotEmpty == true) {
      lines.add('Query: ${_encodeForLog(query)}');
    }
    if (headers?.isNotEmpty == true) {
      lines.add('Headers: ${_encodeForLog(headers)}');
    }
    if (body != null) {
      lines.add('Body: ${_encodeForLog(body)}');
    }

    final message = lines.join('\n');
    final safeMessage = message.length <= _maxLogLength
        ? message
        : '${message.substring(0, _maxLogLength)}\n<log truncated>';
    debugPrint(safeMessage, wrapWidth: 1024);
  }

  String _encodeForLog(dynamic value) {
    try {
      return jsonEncode(_sanitizeForLog(value));
    } catch (_) {
      return _sanitizeForLog(value).toString();
    }
  }

  dynamic _sanitizeForLog(dynamic value, [String? key]) {
    if (key != null && _isSensitiveKey(key)) return _redactedValue;

    if (value is FormData) {
      return {
        'fields': {
          for (final field in value.fields)
            field.key: _sanitizeForLog(field.value, field.key),
        },
        'files': [
          for (final file in value.files)
            {
              'field': file.key,
              'filename': file.value.filename ?? '<file>',
              'content_type': file.value.contentType?.mimeType,
              'bytes': file.value.length,
            },
        ],
      };
    }
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _sanitizeForLog(
            entry.value,
            entry.key.toString(),
          ),
      };
    }
    if (value is List<int>) return '<binary ${value.length} bytes>';
    if (value is Iterable) {
      return value.map((item) => _sanitizeForLog(item)).toList();
    }
    return value;
  }

  bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase().replaceAll('-', '_');
    return _sensitiveKeys.any(
      (sensitiveKey) =>
          normalized == sensitiveKey || normalized.endsWith('_$sensitiveKey'),
    );
  }

  Future<Response<T>> get<T>(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    bool needToken = false,
    CancelToken? cancelToken,
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
    int maxRetries = 0,
    Duration retryDelay = _defaultRetryDelay,
  }) {
    return _safeRequest<T>(
      () => _dio.get<T>(
        endpoint,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(
          needToken: needToken,
          connectTimeout: connectTimeout,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ),
      checkConnectivity: checkConnectivity,
      validStatusCodes: validStatusCodes,
      cancelToken: cancelToken,
      maxRetries: maxRetries,
      retryDelay: retryDelay,
    );
  }

  Future<Response<T>> post<T>(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool needToken = false,
    CancelToken? cancelToken,
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) {
    return _safeRequest<T>(
      () => _dio.post<T>(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(
          needToken: needToken,
          connectTimeout: connectTimeout,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ),
      checkConnectivity: checkConnectivity,
      validStatusCodes: validStatusCodes,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> put<T>(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool needToken = false,
    CancelToken? cancelToken,
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) {
    return _safeRequest<T>(
      () => _dio.put<T>(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(
          needToken: needToken,
          connectTimeout: connectTimeout,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ),
      checkConnectivity: checkConnectivity,
      validStatusCodes: validStatusCodes,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> patch<T>(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool needToken = false,
    CancelToken? cancelToken,
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) {
    return _safeRequest<T>(
      () => _dio.patch<T>(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(
          needToken: needToken,
          connectTimeout: connectTimeout,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ),
      checkConnectivity: checkConnectivity,
      validStatusCodes: validStatusCodes,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> delete<T>(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool needToken = false,
    CancelToken? cancelToken,
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) {
    return _safeRequest<T>(
      () => _dio.delete<T>(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: _options(
          needToken: needToken,
          connectTimeout: connectTimeout,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ),
      checkConnectivity: checkConnectivity,
      validStatusCodes: validStatusCodes,
      cancelToken: cancelToken,
    );
  }

  Future<Response<T>> upload<T>(
    String endpoint, {
    required Map<String, dynamic> fields,
    required Map<String, MultipartFile> files,
    bool needToken = true,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) async {
    final formData = FormData();

    fields.forEach((key, value) {
      if (value != null) {
        formData.fields.add(MapEntry(key, value.toString()));
      }
    });

    for (final file in files.entries) {
      if (file.value.length <= 0) {
        throw ApiException('The selected file is empty: ${file.key}');
      }
      if (file.key == 'image' && file.value.contentType?.type != 'image') {
        throw ApiException('Please select a supported image file.');
      }
      formData.files.add(MapEntry(file.key, file.value));
    }

    return _safeRequest<T>(
      () => _dio.post<T>(
        endpoint,
        data: formData,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: _options(
          needToken: needToken,
          contentType: Headers.multipartFormDataContentType,
          connectTimeout: connectTimeout,
          sendTimeout: sendTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ),
      checkConnectivity: checkConnectivity,
      validStatusCodes: validStatusCodes,
      cancelToken: cancelToken,
    );
  }

  Options _options({
    required bool needToken,
    String? contentType,
    Duration? connectTimeout,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) {
    return Options(
      contentType: contentType,
      sendTimeout: sendTimeout,
      receiveTimeout: receiveTimeout,
      extra: {
        _needTokenKey: needToken,
        if (connectTimeout != null) _connectTimeoutKey: connectTimeout,
      },
    );
  }

  Future<Response<T>> _safeRequest<T>(
    Future<Response<T>> Function() request, {
    bool checkConnectivity = false,
    List<int> validStatusCodes = const [],
    CancelToken? cancelToken,
    int maxRetries = 0,
    Duration retryDelay = Duration.zero,
  }) async {
    final requestStopwatch = Stopwatch()..start();
    _throwIfCancelled(cancelToken);

    if (checkConnectivity) {
      final hasNetworkInterface = await _hasAvailableNetworkInterface();
      if (!hasNetworkInterface) {
        const error = NoInternetException('No internet connection');
        _networkHealthObserver?.onRequestFailed(error);
        throw error;
      }
    }

    final allowedRetries = maxRetries.clamp(0, _maximumAutomaticRetries);
    var completedRetries = 0;

    while (true) {
      try {
        _throwIfCancelled(cancelToken);
        final response = await request();
        final statusCode = response.statusCode ?? 0;

        if ((statusCode >= 200 && statusCode < 300) ||
            validStatusCodes.contains(statusCode)) {
          _networkHealthObserver?.onRequestSucceeded(requestStopwatch.elapsed);
          return response;
        }

        if (_isRetryableStatus(statusCode) &&
            completedRetries < allowedRetries) {
          await _waitBeforeRetry(retryDelay, completedRetries, cancelToken);
          completedRetries++;
          continue;
        }

        final error = _handleBadResponse(response);
        throw error;
      } on DioException catch (error) {
        if (_isRetryableDioError(error) &&
            completedRetries < allowedRetries &&
            cancelToken?.isCancelled != true) {
          await _waitBeforeRetry(retryDelay, completedRetries, cancelToken);
          completedRetries++;
          continue;
        }
        final mappedError = _handleDioException(error);
        _networkHealthObserver?.onRequestFailed(mappedError);
        throw mappedError;
      } on ApiException catch (error) {
        if (error is! RequestCancelledException) {
          _networkHealthObserver?.onRequestFailed(error);
        }
        rethrow;
      } catch (error) {
        final mappedError = ApiException('Something went wrong: $error');
        _networkHealthObserver?.onRequestFailed(mappedError);
        throw mappedError;
      }
    }
  }

  void _throwIfCancelled(CancelToken? cancelToken) {
    if (cancelToken?.isCancelled == true) {
      throw const RequestCancelledException('Request cancelled');
    }
  }

  bool _isRetryableStatus(int statusCode) {
    return statusCode == 502 || statusCode == 503 || statusCode == 504;
  }

  bool _isRetryableDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        return _isRetryableStatus(error.response?.statusCode ?? 0);
      case DioExceptionType.unknown:
        return error.error is SocketException;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
        return false;
    }
  }

  Future<void> _waitBeforeRetry(
    Duration baseDelay,
    int completedRetries,
    CancelToken? cancelToken,
  ) async {
    _throwIfCancelled(cancelToken);

    final safeBaseDelay = baseDelay.isNegative ? Duration.zero : baseDelay;
    final delay = safeBaseDelay * (1 << completedRetries);
    if (delay == Duration.zero) return;

    if (cancelToken == null) {
      await Future<void>.delayed(delay);
      return;
    }

    await Future.any<void>([
      Future<void>.delayed(delay),
      cancelToken.whenCancel.then<void>((_) {}),
    ]);
    _throwIfCancelled(cancelToken);
  }

  Future<bool> _hasAvailableNetworkInterface() async {
    try {
      final results = await _connectivity.checkConnectivity();

      // An interface is only a useful early signal. A Wi-Fi/mobile connection
      // does not prove that the internet or API is reachable, so the request is
      // always attempted when an interface exists.
      return results.any((result) => result != ConnectivityResult.none);
    } catch (_) {
      // Connectivity checks are advisory. If the platform check itself fails,
      // let the API request determine the real network state.
      return true;
    }
  }

  ApiException _handleBadResponse(Response response) {
    final statusCode = response.statusCode ?? 0;
    final metadata = _responseMetadata(response.data);
    final responseMessage = metadata.message?.trim();
    final message = responseMessage?.isNotEmpty == true
        ? responseMessage!
        : metadata.firstValidationMessage ?? _extractMessage(response.data);
    final metadataErrorCode = metadata.errorCode?.trim();
    final errorCode =
        metadataErrorCode?.isNotEmpty == true &&
            metadataErrorCode != unknownApiErrorCode
        ? metadataErrorCode!
        : _defaultErrorCode(statusCode);
    final errors = metadata.errors;

    switch (statusCode) {
      case 400:
        return BadRequestException(
          message,
          errorCode: errorCode,
          errors: errors,
        );
      case 401:
        return UnauthorizedException(
          message,
          errorCode: errorCode,
          errors: errors,
        );
      case 403:
        return ForbiddenException(
          message,
          errorCode: errorCode,
          errors: errors,
        );
      case 404:
        return NotFoundException(message, errorCode: errorCode, errors: errors);
      case 422:
        return ValidationException(
          message,
          errorCode: errorCode,
          errors: errors,
        );
      case 500:
      case 502:
      case 503:
      case 504:
        return ServerException(message, errorCode: errorCode, errors: errors);
      default:
        return ApiException(message, errorCode: errorCode, errors: errors);
    }
  }

  ApiResponseMetadata _responseMetadata(dynamic data) {
    if (data is! Map) return const ApiResponseMetadata();

    return ApiResponseMetadata.fromJson(<String, dynamic>{
      for (final entry in data.entries) entry.key.toString(): entry.value,
    });
  }

  String _defaultErrorCode(int statusCode) {
    return switch (statusCode) {
      400 => 'BAD_REQUEST',
      401 => 'UNAUTHORIZED',
      403 => 'FORBIDDEN',
      404 => 'NOT_FOUND',
      422 => 'VALIDATION_ERROR',
      500 || 502 || 503 || 504 => 'SERVER_ERROR',
      _ => statusCode > 0 ? 'HTTP_$statusCode' : unknownApiErrorCode,
    };
  }

  ApiException _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutApiException('Connection timeout');

      case DioExceptionType.badResponse:
        final response = error.response;
        if (response != null) {
          return _handleBadResponse(response);
        }
        return const ServerException('Invalid server response');

      case DioExceptionType.cancel:
        return const RequestCancelledException('Request cancelled');

      case DioExceptionType.connectionError:
        return const NoInternetException('Connection error');

      case DioExceptionType.badCertificate:
        return const ApiException('Bad SSL certificate');

      case DioExceptionType.unknown:
        final err = error.error;
        if (err is ApiException) return err;
        if (err is SocketException) {
          return const NoInternetException('Connection error');
        }
        return ApiException(error.message ?? 'Unknown network error');
    }
  }

  String _extractMessage(dynamic data) {
    if (data is Map) {
      final message = data['message']?.toString().trim();
      if (message?.isNotEmpty == true) return message!;
      final error = data['error']?.toString().trim();
      if (error?.isNotEmpty == true) return error!;

      final errors = normalizeApiValidationErrors(data['errors']);
      for (final messages in errors.values) {
        if (messages.isNotEmpty) {
          return messages.first;
        }
      }

      final nestedData = data['data'];
      if (nestedData is Map && nestedData.isNotEmpty) {
        return _extractMessage(nestedData);
      }
    }

    if (data is String && data.isNotEmpty) {
      return data;
    }

    return 'Something went wrong';
  }
}
