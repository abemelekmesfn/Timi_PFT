import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo/core/network/api_client.dart';

void main() {
  test('ApiClient.normalizeBaseUrl ensures trailing slash and deduplicates scheme', () {
    expect(
      ApiClient.normalizeBaseUrl('https://timi-pft-api.onrender.com/api'),
      'https://timi-pft-api.onrender.com/api/',
    );
    expect(
      ApiClient.normalizeBaseUrl('https://timi-pft-api.onrender.com/api/'),
      'https://timi-pft-api.onrender.com/api/',
    );
    expect(
      ApiClient.normalizeBaseUrl('https://https://timi-pft-api.onrender.com/api/'),
      'https://timi-pft-api.onrender.com/api/',
    );
    expect(
      ApiClient.normalizeBaseUrl('http://https://timi-pft-api.onrender.com/api'),
      'https://timi-pft-api.onrender.com/api/',
    );
    expect(
      ApiClient.normalizeBaseUrl('   '),
      'http://127.0.0.1:8001/api/',
    );
  });

  test('ApiClient.extractErrorMessage handles map detail, 5xx, timeout, and connection error', () {
    final opts = RequestOptions(path: 'finance/dashboard/');
    expect(
      ApiClient.extractErrorMessage(
        DioException(
          requestOptions: opts,
          response: Response(
            requestOptions: opts,
            statusCode: 400,
            data: {'detail': 'Insufficient wallet balance.'},
          ),
          type: DioExceptionType.badResponse,
        ),
      ),
      'Insufficient wallet balance.',
    );

    expect(
      ApiClient.extractErrorMessage(
        DioException(
          requestOptions: opts,
          response: Response(requestOptions: opts, statusCode: 502, data: 'Bad Gateway'),
          type: DioExceptionType.badResponse,
        ),
      ),
      contains('HTTP 502'),
    );

    expect(
      ApiClient.extractErrorMessage(
        DioException(requestOptions: opts, type: DioExceptionType.connectionTimeout),
      ),
      contains('timed out'),
    );

    expect(
      ApiClient.extractErrorMessage(
        DioException(requestOptions: opts, type: DioExceptionType.connectionError),
      ),
      contains('internet connection'),
    );
  });
}
