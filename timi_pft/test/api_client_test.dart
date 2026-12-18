import 'package:flutter_test/flutter_test.dart';
import 'package:melo/core/network/api_client.dart';

void main() {
  test('ApiClient.normalizeBaseUrl ensures trailing slash and fallback', () {
    expect(
      ApiClient.normalizeBaseUrl('https://timi-pft-api.onrender.com/api'),
      'https://timi-pft-api.onrender.com/api/',
    );
    expect(
      ApiClient.normalizeBaseUrl('https://timi-pft-api.onrender.com/api/'),
      'https://timi-pft-api.onrender.com/api/',
    );
    expect(
      ApiClient.normalizeBaseUrl('   '),
      'http://127.0.0.1:8001/api/',
    );
  });
}
