enum UserRole {
  superAdmin(1, 'SuperAdmin'),
  towerOwner(2, 'TowerOwner'),
  collector(3, 'Collector'),
  technician(4, 'Technician');

  final int value;
  final String apiName;
  const UserRole(this.value, this.apiName);

  static UserRole fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.apiName.toLowerCase() == s);
  }
}

enum PermissionCode {
  manageEmployees(100, 'ManageEmployees'),
  manageTowersAndSectors(101, 'ManageTowersAndSectors'),
  managePackages(102, 'ManagePackages'),
  viewFinancialReports(200, 'ViewFinancialReports'),
  manageExpenses(201, 'ManageExpenses'),
  receiveCollectorHandover(202, 'ReceiveCollectorHandover'),
  activateSubscription(300, 'ActivateSubscription'),
  applyDiscount(301, 'ApplyDiscount'),
  overrideCreditLimit(302, 'OverrideCreditLimit'),
  collectPayment(303, 'CollectPayment'),
  manageSupportTickets(400, 'ManageSupportTickets');

  final int value;
  final String apiName;
  const PermissionCode(this.value, this.apiName);

  static PermissionCode fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.apiName.toLowerCase() == s);
  }
}

enum SubscriberStatus {
  active(1),
  expired(2),
  suspended(3),
  churned(4);

  final int value;
  const SubscriberStatus(this.value);

  static SubscriberStatus fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.name.toLowerCase() == s);
  }
}

enum SubscriberTag {
  normal(0),
  vip(1),
  commercial(2),
  frequentLate(3),
  atRisk(4);

  final int value;
  const SubscriberTag(this.value);

  static SubscriberTag fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.name.toLowerCase() == s);
  }
}

enum PaymentMethod {
  cash(1),
  zainCash(2),
  masterCard(3),
  bankTransfer(4);

  final int value;
  const PaymentMethod(this.value);

  static PaymentMethod fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.name.toLowerCase() == s);
  }
}

enum PaymentStatus {
  unpaid(1),
  partial(2),
  paid(3);

  final int value;
  const PaymentStatus(this.value);

  static PaymentStatus fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.name.toLowerCase() == s);
  }
}

enum ExpenseCategory {
  upstreamBandwidth(1, 'UpstreamBandwidth'),
  generatorAndPower(2, 'GeneratorAndPower'),
  towerRent(3, 'TowerRent'),
  maintenance(4, 'Maintenance'),
  salaries(5, 'Salaries'),
  other(6, 'Other');

  final int value;
  final String apiName;
  const ExpenseCategory(this.value, this.apiName);

  static ExpenseCategory fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.apiName.toLowerCase() == s);
  }
}

enum TicketStatus {
  open(1),
  inProgress(2),
  resolved(3),
  closed(4);

  final int value;
  const TicketStatus(this.value);

  static TicketStatus fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.name.toLowerCase() == s);
  }
}

enum AuditAction {
  create(1, 'Create'),
  update(2, 'Update'),
  softDelete(3, 'SoftDelete');

  final int value;
  final String apiName;
  const AuditAction(this.value, this.apiName);

  static AuditAction fromJson(dynamic v) {
    final intVal = v is int ? v : int.tryParse(v.toString());
    if (intVal != null) return values.firstWhere((e) => e.value == intVal);
    final s = v.toString().toLowerCase();
    return values.firstWhere((e) => e.apiName.toLowerCase() == s);
  }
}