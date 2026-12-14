import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/error/failure_mapper.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/network/api_client.dart';
import 'package:ramro_postal_service/core/network/network_health_observer.dart';
import 'package:ramro_postal_service/core/storage/token_provider.dart';

void main() {
  group('ApiClient retry policy', () {
    test('retries a GET twice for transient server failures', () async {
      var calls = 0;
      final adapter = _TestAdapter((_) async {
        calls++;
        return calls < 3 ? _jsonResponse(503) : _jsonResponse(200);
      });
      final client = _createClient(adapter);

      final response = await client.get<Map<String, dynamic>>(
        '/resource',
        maxRetries: 2,
        retryDelay: Duration.zero,
      );

      expect(response.statusCode, 200);
      expect(calls, 3);
    });

    test('retries GET connection and timeout failures', () async {
      var calls = 0;
      final adapter = _TestAdapter((options) async {
        calls++;
        if (calls == 1) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'network unavailable',
            error: const SocketException('network unavailable'),
          );
        }
        if (calls == 2) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
            message: 'response timed out',
          );
        }
        return _jsonResponse(200);
      });
      final client = _createClient(adapter);

      final response = await client.get<Object?>(
        '/resource',
        maxRetries: 2,
        retryDelay: Duration.zero,
      );

      expect(response.statusCode, 200);
      expect(calls, 3);
    });

    test('caps GET retries at two even when a larger value is given', () async {
      var calls = 0;
      final adapter = _TestAdapter((_) async {
        calls++;
        return _jsonResponse(503);
      });
      final client = _createClient(adapter);

      await expectLater(
        client.get<Object?>(
          '/resource',
          maxRetries: 20,
          retryDelay: Duration.zero,
        ),
        throwsA(isA<ServerException>()),
      );
      expect(calls, 3);
    });

    test('does not retry POST requests', () async {
      var calls = 0;
      final adapter = _TestAdapter((_) async {
        calls++;
        return _jsonResponse(503);
      });
      final client = _createClient(adapter);

      await expectLater(
        client.post<Object?>('/resource'),
        throwsA(isA<ServerException>()),
      );
      expect(calls, 1);
    });

    test('does not retry GET requests unless explicitly enabled', () async {
      var calls = 0;
      final adapter = _TestAdapter((_) async {
        calls++;
        return _jsonResponse(503);
      });
      final client = _createClient(adapter);

      await expectLater(
        client.get<Object?>('/resource'),
        throwsA(isA<ServerException>()),
      );
      expect(calls, 1);
    });

    test('does not retry a non-transient 500 response', () async {
      var calls = 0;
      final observer = _TestNetworkObserver();
      final adapter = _TestAdapter((_) async {
        calls++;
        return _jsonResponse(500);
      });
      final client = _createClient(adapter, observer: observer);

      await expectLater(
        client.get<Object?>('/resource', retryDelay: Duration.zero),
        throwsA(isA<ServerException>()),
      );
      expect(calls, 1);
      expect(observer.failures, hasLength(1));
    });

    test('cancellation interrupts retry backoff', () async {
      var calls = 0;
      final observer = _TestNetworkObserver();
      final adapter = _TestAdapter((_) async {
        calls++;
        return _jsonResponse(503);
      });
      final client = _createClient(adapter, observer: observer);
      final cancelToken = CancelToken();

      final request = client.get<Object?>(
        '/resource',
        cancelToken: cancelToken,
        maxRetries: 2,
        retryDelay: const Duration(seconds: 1),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      cancelToken.cancel('test cancellation');

      await expectLater(request, throwsA(isA<RequestCancelledException>()));
      expect(calls, 1);
      expect(observer.failures, isEmpty);
    });
  });

  test('applies per-request timeout overrides', () async {
    late RequestOptions capturedOptions;
    final adapter = _TestAdapter((options) async {
      capturedOptions = options;
      return _jsonResponse(200);
    });
    final client = _createClient(adapter);

    await client.get<Object?>(
      '/resource',
      connectTimeout: const Duration(seconds: 2),
      sendTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 4),
      maxRetries: 0,
    );

    expect(capturedOptions.connectTimeout, const Duration(seconds: 2));
    expect(capturedOptions.sendTimeout, const Duration(seconds: 3));
    expect(capturedOptions.receiveTimeout, const Duration(seconds: 4));
  });

  test('preserves validation error metadata through failure mapping', () async {
    final adapter = _TestAdapter((_) async {
      return _jsonResponse(
        422,
        body: {
          'success': false,
          'message': 'Validation failed.',
          'error_code': 'VALIDATION_ERROR',
          'errors': {
            'phone': ['The phone field is required.'],
            'email': ['The email must be valid.'],
          },
        },
      );
    });
    final client = _createClient(adapter);

    try {
      await client.post<Object?>('/login');
      fail('Expected a validation exception.');
    } on ValidationException catch (exception) {
      expect(exception.errorCode, 'VALIDATION_ERROR');
      expect(exception.errors, {
        'phone': ['The phone field is required.'],
        'email': ['The email must be valid.'],
      });

      final failure = FailureMapper.from(exception);
      expect(failure, isA<ValidationFailure>());
      expect(failure.errorCode, 'VALIDATION_ERROR');
      expect(failure.errors, exception.errors);
    }
  });

  test('assigns an error code when a failed response omits one', () async {
    final adapter = _TestAdapter((_) async {
      return _jsonResponse(
        404,
        body: {'success': false, 'message': 'Account not found.'},
      );
    });
    final client = _createClient(adapter);

    await expectLater(
      client.post<Object?>('/login'),
      throwsA(
        isA<NotFoundException>()
            .having((error) => error.errorCode, 'errorCode', 'NOT_FOUND')
            .having((error) => error.errors, 'errors', isEmpty),
      ),
    );
  });

  test('uploads the selected profile file in the image field', () async {
    final adapter = _MultipartCaptureAdapter();
    final client = _createClient(adapter);
    final tempDirectory = await Directory.systemTemp.createTemp(
      'ramro_profile_upload_test_',
    );
    final image = File('${tempDirectory.path}/avatar.jpg');

    try {
      await image.writeAsBytes(const [0xFF, 0xD8, 0xFF, 0xD9]);

      final multipartImage = await MultipartFile.fromFile(
        image.path,
        filename: 'avatar.jpg',
        contentType: MultipartFile.lookupMediaType('avatar.jpg'),
      );
      await client.upload<Map<String, dynamic>>(
        '/update-profile',
        fields: {'first_name': 'User'},
        files: {'image': multipartImage},
        needToken: true,
      );

      final capturedOptions = adapter.options;
      final formData = capturedOptions.data as FormData;
      expect(capturedOptions.method, 'POST');
      expect(
        capturedOptions.contentType,
        startsWith(Headers.multipartFormDataContentType),
      );
      expect(Map<String, String>.fromEntries(formData.fields), {
        'first_name': 'User',
      });
      expect(formData.files, hasLength(1));
      expect(formData.files.single.key, 'image');
      expect(formData.files.single.value.filename, 'avatar.jpg');
      expect(formData.files.single.value.contentType?.mimeType, 'image/jpeg');
      expect(formData.files.single.value.length, greaterThan(0));

      final wireContentType =
          capturedOptions.headers[Headers.contentTypeHeader]?.toString() ?? '';
      final wireBody = latin1.decode(adapter.requestBody);
      expect(wireContentType, contains('multipart/form-data; boundary='));
      expect(wireBody, contains('name="image"'));
      expect(wireBody, contains('filename="avatar.jpg"'));
      expect(wireBody.toLowerCase(), contains('content-type: image/jpeg'));
      expect(wireBody, contains(latin1.decode(const [0xFF, 0xD8, 0xFF, 0xD9])));
    } finally {
      await tempDirectory.delete(recursive: true);
    }
  });
}

ApiClient _createClient(
  HttpClientAdapter adapter, {
  NetworkHealthObserver? observer,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test',
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  dio.httpClientAdapter = adapter;
  return ApiClient(
    tokenProvider: _TestTokenProvider(),
    dio: dio,
    networkHealthObserver: observer,
  );
}

ResponseBody _jsonResponse(int statusCode, {Map<String, dynamic>? body}) {
  return ResponseBody.fromString(
    jsonEncode(body ?? {'message': 'response $statusCode'}),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _TestTokenProvider implements TokenProvider {
  @override
  Future<String?> getToken() async => 'test-token';
}

class _TestNetworkObserver implements NetworkHealthObserver {
  final failures = <Object>[];

  @override
  void onRequestFailed(Object error) => failures.add(error);

  @override
  void onRequestSucceeded(Duration elapsed) {}
}

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _MultipartCaptureAdapter implements HttpClientAdapter {
  late RequestOptions options;
  final requestBody = <int>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    this.options = options;
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        requestBody.addAll(chunk);
      }
    }
    return _jsonResponse(200);
  }

  @override
  void close({bool force = false}) {}
}
