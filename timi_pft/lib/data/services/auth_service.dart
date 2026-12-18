import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';

class AuthService {
  final TokenStorage _storage = TokenStorage();

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    await ApiClient.dio.post(
      'accounts/register/',
      data: {'username': username, 'email': email, 'password': password},
    );
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await ApiClient.dio.post(
      'accounts/token/',
      data: {'username': username, 'password': password},
    );

    await _storage.saveTokens(
      access: response.data['access'],
      refresh: response.data['refresh'],
    );
  }

  Future<void> logout() async {
    await _storage.clearTokens();
  }

  Future<bool> hasSession() {
    return _storage.hasTokens();
  }
}
