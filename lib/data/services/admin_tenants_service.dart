import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/paginated_response.dart';

class AdminTenantsService {
  final ApiClient _client;
  const AdminTenantsService(this._client);

  Future<PaginatedResponse<TenantOverview>> getTenants({
    int page = 1,
    int pageSize = 25,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/admin/tenants',
          queryParameters: {'page': page, 'pageSize': pageSize},
        );
        return PaginatedResponse.fromJson(res.data, TenantOverview.fromJson);
      });

  Future<Map<String, dynamic>> createTenant({
    required String businessName,
    required String ownerName,
    required String phone,
    String? city,
    required String ownerUsername,
    required String ownerPassword,
    DateTime? licenseExpiryDate,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/admin/tenants',
          data: {
            'businessName': businessName,
            'ownerName': ownerName,
            'phone': phone,
            'city': city,
            'ownerUsername': ownerUsername,
            'ownerPassword': ownerPassword,
            'licenseExpiryDate': licenseExpiryDate?.toUtc().toIso8601String(),
          },
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<void> updateStatus({
    required int tenantId,
    required bool isActive,
    DateTime? licenseExpiryDate,
  }) =>
      _client.run(() async {
        await _client.dio.patch(
          '/api/admin/tenants/$tenantId/status',
          data: {
            'isActive': isActive,
            'licenseExpiryDate': licenseExpiryDate?.toUtc().toIso8601String(),
          },
        );
      });
}