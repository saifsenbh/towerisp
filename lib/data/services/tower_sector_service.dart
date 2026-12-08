import '../../core/network/api_client.dart';
import '../models/api_models.dart';

class TowerSectorService {
  final ApiClient _client;
  const TowerSectorService(this._client);

  Future<List<TowerModel>> getTowers({int? tenantId}) => _client.run(() async {
    final res = await _client.dio.get(
      '/api/towers',
      queryParameters: {'tenantId': ?tenantId},
    );
    return (res.data as List<dynamic>)
        .map((e) => TowerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  Future<Map<String, dynamic>> createTower({
    required String name,
    String? location,
    String? notes,
    int? tenantId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/towers',
          data: {
            'name': name,
            'location': location,
            'notes': notes,
            'tenantId': tenantId,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<void> updateTower({
    required int id,
    required String name,
    String? location,
    String? notes,
  }) =>
      _client.run(() async {
        await _client.dio.put(
          '/api/towers/$id',
          data: {'name': name, 'location': location, 'notes': notes},
        );
      });

  Future<void> deleteTower(int id) =>
      _client.run(() => _client.dio.delete('/api/towers/$id'));

  Future<Map<String, dynamic>> createSector({
    required int towerId,
    required String name,
    String? ipAddress,
    String? frequency,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/towers/$towerId/sectors',
          data: {'name': name, 'ipAddress': ipAddress, 'frequency': frequency},
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<void> updateSector({
    required int sectorId,
    required String name,
    String? ipAddress,
    String? frequency,
  }) =>
      _client.run(() async {
        await _client.dio.put(
          '/api/sectors/$sectorId',
          data: {'name': name, 'ipAddress': ipAddress, 'frequency': frequency},
        );
      });

  Future<void> deleteSector(int sectorId) =>
      _client.run(() => _client.dio.delete('/api/sectors/$sectorId'));
}