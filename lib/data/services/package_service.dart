import '../../core/network/api_client.dart';
import '../models/api_models.dart';

class PackageService {
  final ApiClient _client;
  const PackageService(this._client);

  Future<List<PackageModel>> getPackages({
    bool includeInactive = false,
    int? tenantId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/packages',
          queryParameters: {
            'includeInactive': includeInactive,
            'tenantId': ?tenantId,
          },
        );
        return (res.data as List<dynamic>)
            .map((e) => PackageModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  Future<Map<String, dynamic>> createPackage({
    required String name,
    required double costPrice,
    required double sellingPrice,
    required int durationDays,
    int? speedMbps,
    int? tenantId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/packages',
          data: {
            'name': name,
            'costPrice': costPrice,
            'sellingPrice': sellingPrice,
            'durationDays': durationDays,
            'speedMbps': speedMbps,
            'tenantId': tenantId,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<void> updatePackage({
    required int id,
    required String name,
    required double costPrice,
    required double sellingPrice,
    required int durationDays,
    int? speedMbps,
  }) =>
      _client.run(() async {
        await _client.dio.put(
          '/api/packages/$id',
          data: {
            'name': name,
            'costPrice': costPrice,
            'sellingPrice': sellingPrice,
            'durationDays': durationDays,
            'speedMbps': speedMbps,
          },
        );
      });

  Future<void> toggleStatus({required int id, required bool isActive}) =>
      _client.run(() async {
        await _client.dio.patch(
          '/api/packages/$id/status',
          data: {'isActive': isActive},
        );
      });
}