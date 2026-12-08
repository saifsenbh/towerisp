import 'package:uuid/uuid.dart';
import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/paginated_response.dart';

class HandoverService {
  final ApiClient _client;
  static const _uuid = Uuid();

  const HandoverService(this._client);

  Future<PaginatedResponse<HandoverModel>> getHandovers({
    int? tenantId,
    int page = 1,
    int pageSize = 30,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/handovers',
          queryParameters: {
            'tenantId': ?tenantId,
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(res.data, HandoverModel.fromJson);
      });

  /// إذا تغير المبلغ أثناء الاستلام سيعيد ApiException بحالة 409 مع details['actualPendingAmount']
  Future<Map<String, dynamic>> settleCollectorCash({
    String? idempotencyKey,
    required int collectorId,
    double? expectedAmount,
    String? notes,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/handovers/settle',
          data: {
            'idempotencyKey': idempotencyKey ?? _uuid.v4(),
            'collectorId': collectorId,
            'expectedAmount': expectedAmount,
            'notes': notes,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });
}