import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/enums.dart';
import '../models/paginated_response.dart';

class ExpenseService {
  final ApiClient _client;
  const ExpenseService(this._client);

  Future<PaginatedResponse<ExpenseModel>> getExpenses({
    DateTime? from,
    DateTime? to,
    ExpenseCategory? category,
    int? tenantId,
    int page = 1,
    int pageSize = 30,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/expenses',
          queryParameters: {
            if (from != null) 'from': from.toUtc().toIso8601String(),
            if (to != null) 'to': to.toUtc().toIso8601String(),
            if (category != null) 'category': category.value,
            'tenantId': ?tenantId,
            'page': page,
            'pageSize': pageSize,
          },
        );
        return PaginatedResponse.fromJson(res.data, ExpenseModel.fromJson);
      });

  Future<Map<String, dynamic>> createExpense({
    int? towerId,
    required ExpenseCategory category,
    required double amount,
    DateTime? expenseDate,
    required String description,
    int? tenantId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/expenses',
          data: {
            'towerId': towerId,
            'category': category.value,
            'amount': amount,
            'expenseDate': expenseDate?.toUtc().toIso8601String(),
            'description': description,
            'tenantId': tenantId,
          },
        );
        return Map<String, dynamic>.from(res.data);
      });
}