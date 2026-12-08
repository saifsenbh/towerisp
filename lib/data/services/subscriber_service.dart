import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/enums.dart';
import '../models/paginated_response.dart';

class SubscriberService {
  final ApiClient _client;
  const SubscriberService(this._client);

  Future<PaginatedResponse<SubscriberModel>> getSubscribers({
    String? search,
    SubscriberStatus? status,
    int? tenantId,
    int page = 1,
    int pageSize = 25,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/subscribers',
          queryParameters: {
            if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
            if (status != null) 'status': status.value,
            'tenantId': ?tenantId,
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(res.data, SubscriberModel.fromJson);
      });

  Future<Map<String, dynamic>> createSubscriber({
    required String fullName,
    required String username,
    required String phone,
    String? address,
    required int sectorId,
    String? deviceType,
    String? macAddress,
    String? staticIp,
    double? creditLimit,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/subscribers',
          data: {
            'fullName': fullName,
            'username': username,
            'phone': phone,
            'address': address,
            'sectorId': sectorId,
            'deviceType': deviceType,
            'macAddress': macAddress,
            'staticIp': staticIp,
            'creditLimit': creditLimit,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<PaginatedResponse<ExpiringSubscriberModel>> getExpiringSubscribers({
    int withinDays = 2,
    int? tenantId,
    int page = 1,
    int pageSize = 50,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/subscribers/expiring',
          queryParameters: {
            'withinDays': withinDays,
            'tenantId': ?tenantId,
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(
          res.data,
          ExpiringSubscriberModel.fromJson,
        );
      });
}