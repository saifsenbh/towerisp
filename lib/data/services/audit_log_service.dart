import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/enums.dart';
import '../models/paginated_response.dart';

class AuditLogService {
  final ApiClient _client;
  const AuditLogService(this._client);

  Future<PaginatedResponse<AuditLogModel>> getAuditLogs({
    int? tenantId,
    int? actorUserId,
    String? entityName,
    AuditAction? action,
    DateTime? from,
    DateTime? to,
    int page = 1,
    int pageSize = 30,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/audit-logs',
          queryParameters: {
            'tenantId': ?tenantId,
            'actorUserId': ?actorUserId,
            if (entityName != null && entityName.isNotEmpty) 'entityName': entityName,
            if (action != null) 'action': action.value,
            if (from != null) 'from': from.toUtc().toIso8601String(),
            if (to != null) 'to': to.toUtc().toIso8601String(),
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(res.data, AuditLogModel.fromJson);
      });
}