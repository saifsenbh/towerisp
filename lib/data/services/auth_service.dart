import '../../core/network/api_client.dart';
import '../models/api_models.dart';

class AuthService {
  final ApiClient _client;
  const AuthService(this._client);

  Future<LoginResponse> login({
    required String username,
    required String password,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/auth/login',
          data: {'username': username.trim(), 'password': password},
        );
        final login = LoginResponse.fromJson(res.data);
        await _client.tokenStorage.saveTokens(
          accessToken: login.accessToken,
          refreshToken: login.refreshToken,
          fullName: login.fullName,
        );
        return login;
      });

  Future<void> logout() => _client.run(() async {
    try {
      await _client.dio.post('/api/auth/logout');
    } finally {
      await _client.tokenStorage.clear();
    }
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _client.run(() async {
        await _client.dio.post(
          '/api/auth/change-password',
          data: {
            'currentPassword': currentPassword,
            'newPassword': newPassword,
          },
        );
        // الباك-إند يبطل الجلسات فوراً عند تغيير كلمة المرور
        await _client.tokenStorage.clear();
      });
}