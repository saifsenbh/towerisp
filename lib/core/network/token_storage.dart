import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SessionInfo {
  final int? userId;
  final int? tenantId;
  final String? username;
  final String? role;
  final Set<String> permissions;

  const SessionInfo({
    this.userId,
    this.tenantId,
    this.username,
    this.role,
    this.permissions = const {},
  });

  bool get isSuperAdmin => role == 'SuperAdmin';
  bool get isTowerOwner => role == 'TowerOwner';

  bool hasPermission(String permissionName) {
    if (isSuperAdmin || isTowerOwner) return true;
    return permissions.contains(permissionName);
  }
}

class TokenStorage {
  static const _accessKey = 'towerisp_access_token';
  static const _refreshKey = 'towerisp_refresh_token';
  static const _fullNameKey = 'towerisp_full_name';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    String? fullName,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
    if (fullName != null) {
      await _storage.write(key: _fullNameKey, value: fullName);
    }
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessKey);
  Future<String?> getRefreshToken() => _storage.read(key: _refreshKey);
  Future<String?> getFullName() => _storage.read(key: _fullNameKey);

  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _fullNameKey);
  }

  /// استخراج بيانات الجلسة والصلاحيات من الـ JWT بدون الحاجة لمكتبة إضافية
  Future<SessionInfo?> getSessionInfo() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) return null;

    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final map = jsonDecode(payload) as Map<String, dynamic>;

      final rawUserId = map['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'];
      final rawName = map['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name'];
      final rawRole = map['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'];
      final rawTenantId = map['TenantId'];
      final rawPerms = map['Permission'];

      final perms = <String>{};
      if (rawPerms is String) {
        perms.add(rawPerms);
      } else if (rawPerms is List) {
        perms.addAll(rawPerms.map((e) => e.toString()));
      }

      return SessionInfo(
        userId: int.tryParse(rawUserId?.toString() ?? ''),
        tenantId: int.tryParse(rawTenantId?.toString() ?? ''),
        username: rawName?.toString(),
        role: rawRole?.toString(),
        permissions: perms,
      );
    } catch (_) {
      return null;
    }
  }
}