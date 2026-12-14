import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/network/api_client.dart';
import 'package:ramro_postal_service/core/storage/token_provider.dart';
import 'package:ramro_postal_service/features/subscription/data/datasources/subscription_remote_data_source.dart';

const _baseUrl = 'https://subscription.example.test/api';

void main() {
  setUpAll(() => dotenv.loadFromString(envString: 'BASE_URL=$_baseUrl'));

  test('a missing subscription is represented as an empty state', () async {
    final harness = _buildDataSource(
      statusCode: 404,
      body: {'success': false, 'message': 'No active subscription found'},
    );

    final response = await harness.dataSource.getMySubscription();

    expect(response.subscription, isNull);
    expect(harness.adapter.options.uri, Uri.parse('$_baseUrl/my-subscription'));
    expect(
      harness.adapter.options.headers[HttpHeaders.authorizationHeader],
      'Bearer access-token',
    );
  });

  test('an unauthorized subscription response is not swallowed', () async {
    final harness = _buildDataSource(
      statusCode: 401,
      body: {'error': 'Unauthorized'},
    );

    await expectLater(
      harness.dataSource.getMySubscription(),
      throwsA(
        isA<UnauthorizedException>().having(
          (error) => error.message,
          'message',
          'Unauthorized',
        ),
      ),
    );
  });
}

_DataSourceHarness _buildDataSource({
  required int statusCode,
  required Map<String, dynamic> body,
}) {
  final adapter = _ResponseAdapter(statusCode: statusCode, body: body);
  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500,
    ),
  )..httpClientAdapter = adapter;
  final apiClient = ApiClient(tokenProvider: _TokenProvider(), dio: dio);

  return _DataSourceHarness(
    dataSource: SubscriptionRemoteDataSourceImpl(apiClient: apiClient),
    adapter: adapter,
  );
}

class _DataSourceHarness {
  const _DataSourceHarness({required this.dataSource, required this.adapter});

  final SubscriptionRemoteDataSource dataSource;
  final _ResponseAdapter adapter;
}

class _TokenProvider implements TokenProvider {
  @override
  Future<String?> getToken() async => 'access-token';
}

class _ResponseAdapter implements HttpClientAdapter {
  _ResponseAdapter({required this.statusCode, required this.body});

  final int statusCode;
  final Map<String, dynamic> body;
  late RequestOptions options;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    this.options = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
