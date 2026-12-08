import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/enums.dart';
import '../models/paginated_response.dart';

class TicketService {
  final ApiClient _client;
  const TicketService(this._client);

  Future<PaginatedResponse<SupportTicketModel>> getTickets({
    TicketStatus? status,
    int? tenantId,
    int page = 1,
    int pageSize = 30,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/tickets',
          queryParameters: {
            if (status != null) 'status': status.value,
            'tenantId': ?tenantId,
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(res.data, SupportTicketModel.fromJson);
      });

  Future<Map<String, dynamic>> createTicket({
    required int subscriberId,
    required String title,
    String? description,
    int? assignedTechnicianId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/tickets',
          data: {
            'subscriberId': subscriberId,
            'title': title,
            'description': description,
            'assignedTechnicianId': assignedTechnicianId,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });

  Future<void> updateStatus({
    required int ticketId,
    required TicketStatus status,
  }) =>
      _client.run(() async {
        await _client.dio.patch(
          '/api/tickets/$ticketId/status',
          data: {'status': status.value},
        );
      });
}