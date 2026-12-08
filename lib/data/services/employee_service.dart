import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/enums.dart';
import '../models/paginated_response.dart';

class EmployeeService {
  final ApiClient _client;
  const EmployeeService(this._client);

  Future<PaginatedResponse<EmployeeModel>> getEmployees({
    UserRole? role,
    int? tenantId,
    int page = 1,
    int pageSize = 30,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/employees',
          queryParameters: {
            if (role != null) 'role': role.value,
            'tenantId': ?tenantId,
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(res.data, EmployeeModel.fromJson);
      });

  Future<Map<String, dynamic>> createEmployee({
    required String fullName,
    required String username,
    required String password,
    required String phone,
    required UserRole role, // Collector أو Technician فقط
    List<PermissionCode>? permissions,
    int? tenantId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/employees',
          data: {
            'fullName': fullName,
            'username': username,
            'password': password,
            'phone': phone,
            'role': role.value,
            'permissions': permissions?.map((p) => p.value).toList(),
            'tenantId': tenantId,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<void> updatePermissions({
    required int employeeId,
    required List<PermissionCode> permissions,
  }) =>
      _client.run(() async {
        await _client.dio.put(
          '/api/employees/$employeeId/permissions',
          data: {'permissions': permissions.map((p) => p.value).toList()},
        );
      });

  Future<void> toggleStatus({
    required int employeeId,
    required bool isActive,
  }) =>
      _client.run(() async {
        await _client.dio.patch(
          '/api/employees/$employeeId/status',
          data: {'isActive': isActive},
        );
      });

  Future<void> resetPassword({
    required int employeeId,
    required String newPassword,
  }) =>
      _client.run(() async {
        await _client.dio.post(
          '/api/employees/$employeeId/reset-password',
          data: {'newPassword': newPassword},
        );
      });
}