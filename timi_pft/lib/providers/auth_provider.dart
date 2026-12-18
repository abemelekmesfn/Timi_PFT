import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../data/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({VoidCallback? onLoggedOut}) : _onLoggedOut = onLoggedOut;

  final AuthService _service = AuthService();
  final VoidCallback? _onLoggedOut;

  bool isInitializing = true;
  bool isAuthenticated = false;
  bool isLoading = false;
  String? errorMessage;

  Future<void> initialize() async {
    ApiClient.onSessionExpired = handleSessionExpired;

    try {
      isAuthenticated = await _service.hasSession();
    } catch (_) {
      isAuthenticated = false;
    }

    isInitializing = false;
    notifyListeners();
  }

  void handleSessionExpired() {
    if (!isAuthenticated) return;

    isAuthenticated = false;
    errorMessage = null;
    _onLoggedOut?.call();
    notifyListeners();
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _service.login(username: username, password: password);

      isAuthenticated = true;
      return true;
    } on DioException catch (e) {
      errorMessage = ApiClient.extractErrorMessage(
        e,
        connectionMessage:
            'Unable to reach Timi_PFT server. Check your internet connection or that the backend is running.',
        defaultMessage: 'Unable to connect. Check your connection and try again.',
      );
      return false;
    } catch (_) {
      errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _service.register(
        username: username,
        email: email,
        password: password,
      );

      await _service.login(username: username, password: password);

      isAuthenticated = true;
      return true;
    } on DioException catch (e) {
      errorMessage = ApiClient.extractErrorMessage(
        e,
        connectionMessage:
            'Unable to reach Timi_PFT server. Check your internet connection or that the backend is running.',
        defaultMessage: 'Unable to connect. Check your connection and try again.',
      );
      return false;
    } catch (_) {
      errorMessage = 'Registration failed. Please try again.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _service.logout();
    isAuthenticated = false;
    errorMessage = null;
    _onLoggedOut?.call();
    notifyListeners();
  }
}
