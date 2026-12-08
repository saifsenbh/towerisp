import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/network/token_storage.dart';
import '../data/models/api_models.dart';
import '../data/models/enums.dart';
import '../data/services/admin_tenants_service.dart';
import '../data/services/audit_log_service.dart';
import '../data/services/auth_service.dart';
import '../data/services/billing_service.dart';
import '../data/services/employee_service.dart';
import '../data/services/expense_service.dart';
import '../data/services/handover_service.dart';
import '../data/services/package_service.dart';
import '../data/services/subscriber_service.dart';
import '../data/services/ticket_service.dart';
import '../data/services/tower_sector_service.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

class AppController extends ChangeNotifier {
  late final TokenStorage tokenStorage;
  late final ApiClient apiClient;

  late final AuthService authService;
  late final AdminTenantsService adminTenantsService;
  late final SubscriberService subscriberService;
  late final BillingService billingService;
  late final HandoverService handoverService;
  late final TowerSectorService towerSectorService;
  late final PackageService packageService;
  late final EmployeeService employeeService;
  late final ExpenseService expenseService;
  late final TicketService ticketService;
  late final AuditLogService auditLogService;

  AuthStatus _authStatus = AuthStatus.checking;
  SessionInfo? _session;
  String? _fullName;
  ThemeMode _themeMode = ThemeMode.dark;
  String? _sessionExpiredNotice;
  int? _selectedTenantId;
  String? _selectedTenantName;
  List<TenantOverview> _cachedTenants = const [];

  AppController({TokenStorage? tokenStorageOverride}) {
    tokenStorage = tokenStorageOverride ?? TokenStorage();
    apiClient = ApiClient(
      tokenStorage: tokenStorage,
      onSessionExpired: _handleSessionExpired,
    );

    authService = AuthService(apiClient);
    adminTenantsService = AdminTenantsService(apiClient);
    subscriberService = SubscriberService(apiClient);
    billingService = BillingService(apiClient);
    handoverService = HandoverService(apiClient);
    towerSectorService = TowerSectorService(apiClient);
    packageService = PackageService(apiClient);
    employeeService = EmployeeService(apiClient);
    expenseService = ExpenseService(apiClient);
    ticketService = TicketService(apiClient);
    auditLogService = AuditLogService(apiClient);
  }

  AuthStatus get authStatus => _authStatus;
  SessionInfo? get session => _session;
  String? get fullName => _fullName;
  ThemeMode get themeMode => _themeMode;
  String? get sessionExpiredNotice => _sessionExpiredNotice;
  int? get selectedTenantId => isSuperAdmin ? _selectedTenantId : null;
  String? get selectedTenantName => isSuperAdmin ? _selectedTenantName : null;
  List<TenantOverview> get cachedTenants => _cachedTenants;

  Future<List<TenantOverview>> loadTenantsIfNeeded({bool force = false}) async {
    if (!isSuperAdmin) return const [];
    if (!force && _cachedTenants.isNotEmpty) return _cachedTenants;
    final res = await adminTenantsService.getTenants(page: 1, pageSize: 100);
    _cachedTenants = res.items;
    notifyListeners();
    return _cachedTenants;
  }

  bool get isSuperAdmin => _session?.isSuperAdmin ?? false;
  bool get isTowerOwner => _session?.isTowerOwner ?? false;

  UserRole? get userRole {
    final r = _session?.role;
    if (r == null || r.isEmpty) return null;
    try {
      return UserRole.fromJson(r);
    } catch (_) {
      return null;
    }
  }

  String get displayName {
    if (_fullName != null && _fullName!.trim().isNotEmpty) {
      return _fullName!.trim();
    }
    if (_session?.username != null && _session!.username!.trim().isNotEmpty) {
      return _session!.username!.trim();
    }
    return 'المستخدم';
  }

  bool can(PermissionCode permission) {
    final s = _session;
    if (s == null) return false;
    return s.hasPermission(permission.apiName);
  }

  Future<void> initialize() async {
    _authStatus = AuthStatus.checking;
    notifyListeners();

    try {
      final token = await tokenStorage.getAccessToken();
      if (token == null || token.isEmpty) {
        _authStatus = AuthStatus.unauthenticated;
        notifyListeners();
        return;
      }

      _session = await tokenStorage.getSessionInfo();
      _fullName = await tokenStorage.getFullName();

      if (_session == null) {
        await tokenStorage.clear();
        _authStatus = AuthStatus.unauthenticated;
      } else {
        _authStatus = AuthStatus.authenticated;
      }
    } catch (_) {
      _authStatus = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<LoginResponse> login({
    required String username,
    required String password,
  }) async {
    _sessionExpiredNotice = null;
    final res = await authService.login(
      username: username,
      password: password,
    );
    _fullName = res.fullName;
    _session = await tokenStorage.getSessionInfo() ??
        SessionInfo(
          tenantId: res.tenantId,
          username: username.trim(),
          role: res.role.apiName,
        );
    _selectedTenantId = null;
    _selectedTenantName = null;
    _cachedTenants = const [];
    _authStatus = AuthStatus.authenticated;
    notifyListeners();
    return res;
  }

  Future<void> logout() async {
    try {
      await authService.logout();
    } catch (_) {
      await tokenStorage.clear();
    } finally {
      _session = null;
      _fullName = null;
      _selectedTenantId = null;
      _selectedTenantName = null;
      _cachedTenants = const [];
      _sessionExpiredNotice = null;
      _authStatus = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await authService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    _session = null;
    _fullName = null;
    _selectedTenantId = null;
    _selectedTenantName = null;
    _cachedTenants = const [];
    _sessionExpiredNotice = 'تم تغيير كلمة المرور بنجاح، يرجى تسجيل الدخول مجدداً.';
    _authStatus = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setSelectedTenant(int? tenantId, [String? tenantName]) {
    _selectedTenantId = tenantId;
    _selectedTenantName = tenantName;
    notifyListeners();
  }

  void clearSessionExpiredNotice() {
    if (_sessionExpiredNotice == null) return;
    _sessionExpiredNotice = null;
    notifyListeners();
  }

  void _handleSessionExpired() {
    _session = null;
    _fullName = null;
    _selectedTenantId = null;
    _selectedTenantName = null;
    _cachedTenants = const [];
    _sessionExpiredNotice = 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى.';
    _authStatus = AuthStatus.unauthenticated;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.notifier!;
  }
}
