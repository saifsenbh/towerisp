import 'enums.dart';

double _toDouble(dynamic v) => v == null ? 0.0 : (v as num).toDouble();
double? _toNullableDouble(dynamic v) => v == null ? null : (v as num).toDouble();
DateTime? _toDate(dynamic v) => v == null ? null : DateTime.parse(v.toString());

// ==================== Auth ====================
class LoginResponse {
  final String accessToken;
  final String refreshToken;
  final UserRole role;
  final String fullName;
  final int? tenantId;

  const LoginResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.role,
    required this.fullName,
    this.tenantId,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> j) => LoginResponse(
    accessToken: j['accessToken'],
    refreshToken: j['refreshToken'],
    role: UserRole.fromJson(j['role']),
    fullName: j['fullName'],
    tenantId: j['tenantId'],
  );
}

// ==================== Tenants (SuperAdmin) ====================
class TenantOverview {
  final int id;
  final String businessName;
  final String ownerName;
  final String phone;
  final String? city;
  final bool isActive;
  final DateTime? licenseExpiryDate;
  final int towersCount;
  final int subscribersCount;
  final int activeSubscribers;
  final double totalPendingDebt;

  const TenantOverview({
    required this.id,
    required this.businessName,
    required this.ownerName,
    required this.phone,
    this.city,
    required this.isActive,
    this.licenseExpiryDate,
    required this.towersCount,
    required this.subscribersCount,
    required this.activeSubscribers,
    required this.totalPendingDebt,
  });

  factory TenantOverview.fromJson(Map<String, dynamic> j) => TenantOverview(
    id: j['id'],
    businessName: j['businessName'],
    ownerName: j['ownerName'],
    phone: j['phone'],
    city: j['city'],
    isActive: j['isActive'],
    licenseExpiryDate: _toDate(j['licenseExpiryDate']),
    towersCount: j['towersCount'],
    subscribersCount: j['subscribersCount'],
    activeSubscribers: j['activeSubscribers'],
    totalPendingDebt: _toDouble(j['totalPendingDebt']),
  );
}

// ==================== Employees ====================
class EmployeeModel {
  final int id;
  final int? tenantId;
  final String fullName;
  final String username;
  final String phone;
  final UserRole role;
  final bool isActive;
  final DateTime? lastLoginAt;
  final bool isLockedOut;
  final List<PermissionCode> permissions;
  final double pendingCashCustody;

  const EmployeeModel({
    required this.id,
    this.tenantId,
    required this.fullName,
    required this.username,
    required this.phone,
    required this.role,
    required this.isActive,
    this.lastLoginAt,
    required this.isLockedOut,
    required this.permissions,
    required this.pendingCashCustody,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> j) => EmployeeModel(
    id: j['id'],
    tenantId: j['tenantId'],
    fullName: j['fullName'],
    username: j['username'],
    phone: j['phone'],
    role: UserRole.fromJson(j['role']),
    isActive: j['isActive'],
    lastLoginAt: _toDate(j['lastLoginAt']),
    isLockedOut: j['isLockedOut'] ?? false,
    permissions: (j['permissions'] as List<dynamic>? ?? [])
        .map(PermissionCode.fromJson)
        .toList(),
    pendingCashCustody: _toDouble(j['pendingCashCustody']),
  );
}

// ==================== Towers & Sectors ====================
class SectorModel {
  final int id;
  final String name;
  final String? ipAddress;
  final String? frequency;
  final int subscribersCount;

  const SectorModel({
    required this.id,
    required this.name,
    this.ipAddress,
    this.frequency,
    required this.subscribersCount,
  });

  factory SectorModel.fromJson(Map<String, dynamic> j) => SectorModel(
    id: j['id'],
    name: j['name'],
    ipAddress: j['ipAddress'],
    frequency: j['frequency'],
    subscribersCount: j['subscribersCount'] ?? 0,
  );
}

class TowerModel {
  final int id;
  final int tenantId;
  final String name;
  final String? location;
  final String? notes;
  final List<SectorModel> sectors;

  const TowerModel({
    required this.id,
    required this.tenantId,
    required this.name,
    this.location,
    this.notes,
    required this.sectors,
  });

  factory TowerModel.fromJson(Map<String, dynamic> j) => TowerModel(
    id: j['id'],
    tenantId: j['tenantId'],
    name: j['name'],
    location: j['location'],
    notes: j['notes'],
    sectors: (j['sectors'] as List<dynamic>? ?? [])
        .map((s) => SectorModel.fromJson(s as Map<String, dynamic>))
        .toList(),
  );
}

// ==================== Packages ====================
class PackageModel {
  final int id;
  final int tenantId;
  final String name;
  final double sellingPrice;
  final int durationDays;
  final int? speedMbps;
  final bool isActive;
  final double? costPrice;    // null للجابي
  final double? profitMargin; // null للجابي

  const PackageModel({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.sellingPrice,
    required this.durationDays,
    this.speedMbps,
    required this.isActive,
    this.costPrice,
    this.profitMargin,
  });

  factory PackageModel.fromJson(Map<String, dynamic> j) => PackageModel(
    id: j['id'],
    tenantId: j['tenantId'],
    name: j['name'],
    sellingPrice: _toDouble(j['sellingPrice']),
    durationDays: j['durationDays'],
    speedMbps: j['speedMbps'],
    isActive: j['isActive'],
    costPrice: _toNullableDouble(j['costPrice']),
    profitMargin: _toNullableDouble(j['profitMargin']),
  );
}

// ==================== Subscribers ====================
class SubscriberModel {
  final int id;
  final int tenantId;
  final String fullName;
  final String username;
  final String phone;
  final String sectorName;
  final SubscriberStatus status;
  final SubscriberTag tag;
  final double creditLimit;
  final DateTime? promiseToPayDate;
  final double totalDebt;

  const SubscriberModel({
    required this.id,
    required this.tenantId,
    required this.fullName,
    required this.username,
    required this.phone,
    required this.sectorName,
    required this.status,
    required this.tag,
    required this.creditLimit,
    this.promiseToPayDate,
    required this.totalDebt,
  });

  factory SubscriberModel.fromJson(Map<String, dynamic> j) => SubscriberModel(
    id: j['id'],
    tenantId: j['tenantId'],
    fullName: j['fullName'],
    username: j['username'],
    phone: j['phone'],
    sectorName: j['sectorName'] ?? '',
    status: SubscriberStatus.fromJson(j['status']),
    tag: SubscriberTag.fromJson(j['tag']),
    creditLimit: _toDouble(j['creditLimit']),
    promiseToPayDate: _toDate(j['promiseToPayDate']),
    totalDebt: _toDouble(j['totalDebt']),
  );
}

class ExpiringSubscriberModel {
  final int subscriberId;
  final String fullName;
  final String phone;
  final String packageName;
  final DateTime endDate;
  final double remainingAmount;

  const ExpiringSubscriberModel({
    required this.subscriberId,
    required this.fullName,
    required this.phone,
    required this.packageName,
    required this.endDate,
    required this.remainingAmount,
  });

  factory ExpiringSubscriberModel.fromJson(Map<String, dynamic> j) =>
      ExpiringSubscriberModel(
        subscriberId: j['subscriberId'],
        fullName: j['fullName'],
        phone: j['phone'],
        packageName: j['packageName'],
        endDate: DateTime.parse(j['endDate']),
        remainingAmount: _toDouble(j['remainingAmount']),
      );
}

// ==================== Billing & Reports ====================
class ActivateSubscriptionResponse {
  final int id;
  final double netAmount;
  final double paidAmount;
  final double remainingDebt;
  final PaymentStatus paymentStatus;
  final DateTime endDate;

  const ActivateSubscriptionResponse({
    required this.id,
    required this.netAmount,
    required this.paidAmount,
    required this.remainingDebt,
    required this.paymentStatus,
    required this.endDate,
  });

  factory ActivateSubscriptionResponse.fromJson(Map<String, dynamic> j) =>
      ActivateSubscriptionResponse(
        id: j['id'],
        netAmount: _toDouble(j['netAmount']),
        paidAmount: _toDouble(j['paidAmount']),
        remainingDebt: _toDouble(j['remainingDebt']),
        paymentStatus: PaymentStatus.fromJson(j['paymentStatus']),
        endDate: DateTime.parse(j['endDate']),
      );
}

class RecordPaymentResponse {
  final int id;
  final double amount;
  final int? subscriptionId;
  final DateTime paymentDate;

  const RecordPaymentResponse({
    required this.id,
    required this.amount,
    this.subscriptionId,
    required this.paymentDate,
  });

  factory RecordPaymentResponse.fromJson(Map<String, dynamic> j) =>
      RecordPaymentResponse(
        id: j['id'],
        amount: _toDouble(j['amount']),
        subscriptionId: j['subscriptionId'],
        paymentDate: DateTime.parse(j['paymentDate']),
      );
}

class MonthlyProfitLossReport {
  final int year;
  final int month;
  final int? tenantId;
  final int subscriptionsCount;
  final double totalRevenue;
  final double packageCosts;
  final double operatingExpenses;
  final double grossProfit;
  final double netProfit;
  final double collectedCash;
  final double monthSalesPaidAmount;
  final double unpaidDebt;

  const MonthlyProfitLossReport({
    required this.year,
    required this.month,
    this.tenantId,
    required this.subscriptionsCount,
    required this.totalRevenue,
    required this.packageCosts,
    required this.operatingExpenses,
    required this.grossProfit,
    required this.netProfit,
    required this.collectedCash,
    required this.monthSalesPaidAmount,
    required this.unpaidDebt,
  });

  factory MonthlyProfitLossReport.fromJson(Map<String, dynamic> j) =>
      MonthlyProfitLossReport(
        year: j['year'],
        month: j['month'],
        tenantId: j['tenantId'],
        subscriptionsCount: j['subscriptionsCount'],
        totalRevenue: _toDouble(j['totalRevenue']),
        packageCosts: _toDouble(j['packageCosts']),
        operatingExpenses: _toDouble(j['operatingExpenses']),
        grossProfit: _toDouble(j['grossProfit']),
        netProfit: _toDouble(j['netProfit']),
        collectedCash: _toDouble(j['collectedCash']),
        monthSalesPaidAmount: _toDouble(j['monthSalesPaidAmount']),
        unpaidDebt: _toDouble(j['unpaidDebt']),
      );
}

class CollectorCustodyModel {
  final int tenantId;
  final int collectorId;
  final String collectorName;
  final double pendingCash;
  final int paymentsCount;

  const CollectorCustodyModel({
    required this.tenantId,
    required this.collectorId,
    required this.collectorName,
    required this.pendingCash,
    required this.paymentsCount,
  });

  factory CollectorCustodyModel.fromJson(Map<String, dynamic> j) =>
      CollectorCustodyModel(
        tenantId: j['tenantId'],
        collectorId: j['collectorId'],
        collectorName: j['collectorName'],
        pendingCash: _toDouble(j['pendingCash']),
        paymentsCount: j['paymentsCount'],
      );
}

// ==================== Handovers ====================
class HandoverModel {
  final int id;
  final int tenantId;
  final String collectorName;
  final String receivedBy;
  final double totalAmount;
  final DateTime handoverDate;
  final String? notes;
  final int paymentsCount;

  const HandoverModel({
    required this.id,
    required this.tenantId,
    required this.collectorName,
    required this.receivedBy,
    required this.totalAmount,
    required this.handoverDate,
    this.notes,
    required this.paymentsCount,
  });

  factory HandoverModel.fromJson(Map<String, dynamic> j) => HandoverModel(
    id: j['id'],
    tenantId: j['tenantId'],
    collectorName: j['collectorName'],
    receivedBy: j['receivedBy'],
    totalAmount: _toDouble(j['totalAmount']),
    handoverDate: DateTime.parse(j['handoverDate']),
    notes: j['notes'],
    paymentsCount: j['paymentsCount'],
  );
}

// ==================== Expenses ====================
class ExpenseModel {
  final int id;
  final int tenantId;
  final String towerName;
  final ExpenseCategory category;
  final double amount;
  final DateTime expenseDate;
  final String description;
  final String recordedBy;

  const ExpenseModel({
    required this.id,
    required this.tenantId,
    required this.towerName,
    required this.category,
    required this.amount,
    required this.expenseDate,
    required this.description,
    required this.recordedBy,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> j) => ExpenseModel(
    id: j['id'],
    tenantId: j['tenantId'],
    towerName: j['towerName'],
    category: ExpenseCategory.fromJson(j['category']),
    amount: _toDouble(j['amount']),
    expenseDate: DateTime.parse(j['expenseDate']),
    description: j['description'],
    recordedBy: j['recordedBy'],
  );
}

// ==================== Support Tickets ====================
class SupportTicketModel {
  final int id;
  final int tenantId;
  final String title;
  final String? description;
  final TicketStatus status;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final int? assignedTechnicianId;
  final String? assignedTechnicianName;
  final String subscriberName;
  final String subscriberPhone;
  final String sector;
  final String? deviceType;
  final String? macAddress;
  final String? staticIp;

  const SupportTicketModel({
    required this.id,
    required this.tenantId,
    required this.title,
    this.description,
    required this.status,
    required this.createdAt,
    this.resolvedAt,
    this.assignedTechnicianId,
    this.assignedTechnicianName,
    required this.subscriberName,
    required this.subscriberPhone,
    required this.sector,
    this.deviceType,
    this.macAddress,
    this.staticIp,
  });

  factory SupportTicketModel.fromJson(Map<String, dynamic> j) =>
      SupportTicketModel(
        id: j['id'],
        tenantId: j['tenantId'],
        title: j['title'],
        description: j['description'],
        status: TicketStatus.fromJson(j['status']),
        createdAt: DateTime.parse(j['createdAt']),
        resolvedAt: _toDate(j['resolvedAt']),
        assignedTechnicianId: j['assignedTechnicianId'],
        assignedTechnicianName: j['assignedTechnicianName'],
        subscriberName: j['subscriberName'],
        subscriberPhone: j['subscriberPhone'],
        sector: j['sector'],
        deviceType: j['deviceType'],
        macAddress: j['macAddress'],
        staticIp: j['staticIp'],
      );
}

// ==================== Audit Logs ====================
class AuditLogModel {
  final int id;
  final int? tenantId;
  final int? actorUserId;
  final String actorName;
  final String entityName;
  final String entityId;
  final AuditAction action;
  final String? oldValuesJson;
  final String? newValuesJson;
  final String? ipAddress;
  final DateTime createdAt;

  const AuditLogModel({
    required this.id,
    this.tenantId,
    this.actorUserId,
    required this.actorName,
    required this.entityName,
    required this.entityId,
    required this.action,
    this.oldValuesJson,
    this.newValuesJson,
    this.ipAddress,
    required this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> j) => AuditLogModel(
    id: j['id'],
    tenantId: j['tenantId'],
    actorUserId: j['actorUserId'],
    actorName: j['actorName'],
    entityName: j['entityName'],
    entityId: j['entityId'],
    action: AuditAction.fromJson(j['action']),
    oldValuesJson: j['oldValuesJson'],
    newValuesJson: j['newValuesJson'],
    ipAddress: j['ipAddress'],
    createdAt: DateTime.parse(j['createdAt']),
  );
}