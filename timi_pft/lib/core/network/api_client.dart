import 'dart:ui';

import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

class ApiClient {
  ApiClient._();

  // Default targets USB cable runs with `adb reverse tcp:8001 tcp:8001`.
  // Override via `--dart-define=API_BASE_URL=https://<your-app>.onrender.com/api/`
  // for production, `--dart-define=API_BASE_URL=http://10.0.2.2:8001/api/`
  // for Android emulator, or your machine's LAN IPv4 for Wi-Fi debugging.
  static const String _rawBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8001/api/',
  );

  // Generous default timeout accommodates Render free-tier cold starts.
  static const int _timeoutSeconds = int.fromEnvironment(
    'API_TIMEOUT_SECONDS',
    defaultValue: 60,
  );

  static final String baseUrl = normalizeBaseUrl(_rawBaseUrl);

  static String normalizeBaseUrl(String rawUrl) {
    var trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return 'http://127.0.0.1:8001/api/';
    }

    // Collapse accidental repeated schemes such as "https://https://host/...".
    final duplicateScheme = RegExp(
      r'^(?:https?://)+(https?://)',
      caseSensitive: false,
    );
    trimmed = trimmed.replaceFirstMapped(duplicateScheme, (m) => m.group(1)!);

    return trimmed.endsWith('/') ? trimmed : '$trimmed/';
  }

  static String extractErrorMessage(
    DioException error, {
    String timeoutMessage =
        'Timi_PFT server timed out. If it just woke up, please try again.',
    String connectionMessage =
        'Unable to reach Timi_PFT server. Check your internet connection and server URL.',
    String defaultMessage =
        'Unable to connect to Timi_PFT server. Please try again.',
  }) {
    final data = error.response?.data;

    if (data is Map) {
      if (data['detail'] != null) {
        return data['detail'].toString();
      }

      for (final value in data.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value is String && value.isNotEmpty) {
          return value;
        }
      }
    }

    final statusCode = error.response?.statusCode;
    if (statusCode != null && statusCode >= 500) {
      return 'Timi_PFT server returned an error (HTTP $statusCode). Please try again shortly.';
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return timeoutMessage;
    }

    if (error.type == DioExceptionType.connectionError) {
      return connectionMessage;
    }

    return defaultMessage;
  }

  static BaseOptions _buildBaseOptions() {
    final timeout = Duration(seconds: _timeoutSeconds);
    return BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: timeout,
      receiveTimeout: timeout,
      sendTimeout: timeout,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );
  }

  static final TokenStorage _storage = TokenStorage();

  static VoidCallback? onSessionExpired;
  static Future<String?>? _refreshFuture;

  static bool _isPublicAuthPath(String path) {
    return path.startsWith('accounts/register/') ||
        path.startsWith('accounts/token/');
  }

  static Future<String?> _refreshAccessToken() {
    return _refreshFuture ??= _performRefresh().whenComplete(() {
      _refreshFuture = null;
    });
  }

  static Future<String?> _performRefresh() async {
    final refreshToken = await _storage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      await _storage.clearTokens();
      onSessionExpired?.call();
      return null;
    }

    try {
      // Use a separate Dio instance to avoid
      // recursively invoking the interceptor.
      final refreshDio = Dio(_buildBaseOptions());

      final response = await refreshDio.post(
        'accounts/token/refresh/',
        data: {'refresh': refreshToken},
      );

      final newAccessToken = response.data['access'] as String;
      await _storage.saveAccessToken(newAccessToken);
      return newAccessToken;
    } catch (_) {
      await _storage.clearTokens();
      onSessionExpired?.call();
      return null;
    }
  }

  static final Dio dio =
      Dio(_buildBaseOptions())
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              if (!_isPublicAuthPath(options.path)) {
                final token = await _storage.getAccessToken();

                if (token != null && token.isNotEmpty) {
                  options.headers['Authorization'] = 'Bearer $token';
                }
              }

              handler.next(options);
            },

            onError: (error, handler) async {
              final request = error.requestOptions;

              if (error.response?.statusCode != 401 ||
                  _isPublicAuthPath(request.path)) {
                return handler.next(error);
              }

              if (request.extra['retried'] == true) {
                await _storage.clearTokens();
                onSessionExpired?.call();
                return handler.next(error);
              }

              final newAccessToken = await _refreshAccessToken();
              if (newAccessToken == null) {
                return handler.next(error);
              }

              try {
                request.headers['Authorization'] = 'Bearer $newAccessToken';
                request.extra['retried'] = true;

                final retryResponse = await dio.fetch(request);
                return handler.resolve(retryResponse);
              } catch (_) {
                return handler.next(error);
              }
            },
          ),
        );
}
