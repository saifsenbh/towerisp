import 'package:dio/dio.dart';
import 'token_storage.dart';

typedef OnSessionExpired = void Function();

class AuthInterceptor extends QueuedInterceptor {
  final Dio _dio;
  final Dio _refreshDio;
  final TokenStorage _tokenStorage;
  final OnSessionExpired? onSessionExpired;

  AuthInterceptor({
    required Dio dio,
    required this._tokenStorage,
    this.onSessionExpired,
  }) : _dio = dio,
       _refreshDio = Dio(
         BaseOptions(
           baseUrl: dio.options.baseUrl,
           connectTimeout: dio.options.connectTimeout,
           receiveTimeout: dio.options.receiveTimeout,
           headers: {
             'Content-Type': 'application/json',
             'Accept': 'application/json',
           },
         ),
       );

  @override
  Future<void> onRequest(
      RequestOptions options,
      RequestInterceptorHandler handler,
      ) async {
    final isPublicAuth = options.path.endsWith('/api/auth/login') ||
        options.path.endsWith('/api/auth/refresh');

    if (!isPublicAuth) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err,
      ErrorInterceptorHandler handler,
      ) async {
    final statusCode = err.response?.statusCode;
    final reqOptions = err.requestOptions;

    final isAuthPath = reqOptions.path.endsWith('/api/auth/login') ||
        reqOptions.path.endsWith('/api/auth/refresh');

    // محاولة تجديد التوكن فقط عند 401 ولم تكن إعادة محاولة سابقة
    if (statusCode == 401 && !isAuthPath && reqOptions.extra['retried'] != true) {
      final usedAuthHeader = reqOptions.headers['Authorization'] as String?;
      final currentAccess = await _tokenStorage.getAccessToken();

      // إذا قام طلب سابق في الطابور بتحديث التوكن بالفعل، أعد المحاولة بالتوكن الجديد مباشرة!
      if (currentAccess != null &&
          currentAccess.isNotEmpty &&
          usedAuthHeader != null &&
          usedAuthHeader != 'Bearer $currentAccess') {
        await _retryRequest(reqOptions, currentAccess, handler);
        return;
      }

      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _handleForceLogout();
        return handler.next(err);
      }

      final String newAccess;
      try {
        _refreshDio.httpClientAdapter = _dio.httpClientAdapter;
        final response = await _refreshDio.post(
          '/api/auth/refresh',
          data: {'refreshToken': refreshToken},
        );

        final data = response.data as Map<String, dynamic>;
        newAccess = data['accessToken'] as String;
        final newRefresh = data['refreshToken'] as String;

        await _tokenStorage.saveTokens(
          accessToken: newAccess,
          refreshToken: newRefresh,
        );
      } catch (_) {
        await _handleForceLogout();
        return handler.next(err);
      }

      await _retryRequest(reqOptions, newAccess, handler);
      return;
    }

    handler.next(err);
  }

  Future<void> _retryRequest(
      RequestOptions reqOptions,
      String newAccessToken,
      ErrorInterceptorHandler handler,
      ) async {
    try {
      reqOptions.headers['Authorization'] = 'Bearer $newAccessToken';
      reqOptions.extra['retried'] = true;
      _refreshDio.httpClientAdapter = _dio.httpClientAdapter;
      final retryResponse = await _refreshDio.fetch(reqOptions);
      handler.resolve(retryResponse);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<void> _handleForceLogout() async {
    await _tokenStorage.clear();
    onSessionExpired?.call();
  }
}