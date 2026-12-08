import 'package:uuid/uuid.dart';
import '../../core/network/api_client.dart';
import '../models/api_models.dart';
import '../models/enums.dart';

class BillingService {
  final ApiClient _client;
  static const _uuid = Uuid();

  const BillingService(this._client);

  /// يفضّل تمرير idempotencyKey ثابت لنفس محاولة التفعيل لمنع التكرار عند انقطاع الإنترنت
  Future<ActivateSubscriptionResponse> activateSubscription({
    String? idempotencyKey,
    required int subscriberId,
    required int packageId,
    double discountAmount = 0,
    required double initialPaidAmount,
    required PaymentMethod paymentMethod,
    String? referenceNumber,
    DateTime? promiseToPayDate,
    String? notes,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/billing/activate',
          data: {
            'idempotencyKey': idempotencyKey ?? _uuid.v4(),
            'subscriberId': subscriberId,
            'packageId': packageId,
            'discountAmount': discountAmount,
            'initialPaidAmount': initialPaidAmount,
            'paymentMethod': paymentMethod.value,
            'referenceNumber': referenceNumber,
            'promiseToPayDate': promiseToPayDate?.toUtc().toIso8601String(),
            'notes': notes,
          },
        );
        return ActivateSubscriptionResponse.fromJson(res.data);
      });

  Future<RecordPaymentResponse> recordPayment({
    String? idempotencyKey,
    required int subscriberId,
    int? subscriptionId, // null = تسديد تلقائي FIFO لأقدم الديون
    required double amount,
    required PaymentMethod method,
    String? referenceNumber,
    String? notes,
  }) =>
      _client.run(() async {
        final res = await _client.dio.post(
          '/api/billing/payments',
          data: {
            'idempotencyKey': idempotencyKey ?? _uuid.v4(),
            'subscriberId': subscriberId,
            'subscriptionId': subscriptionId,
            'amount': amount,
            'method': method.value,
            'referenceNumber': referenceNumber,
            'notes': notes,
          },
        );
        return RecordPaymentResponse.fromJson(res.data);
      });

  Future<MonthlyProfitLossReport> getMonthlyProfitLoss({
    required int year,
    required int month,
    int? tenantId,
  }) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/billing/reports/profit-loss',
          queryParameters: {
            'year': year,
            'month': month,
            'tenantId': ?tenantId,
          },
        );
        return MonthlyProfitLossReport.fromJson(res.data);
      });

  Future<List<CollectorCustodyModel>> getCollectorsCustody({int? tenantId}) =>
      _client.run(() async {
        final res = await _client.dio.get(
          '/api/billing/collectors/custody',
          queryParameters: {'tenantId': ?tenantId},
        );
        return (res.data as List<dynamic>)
            .map((e) => CollectorCustodyModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });
}