import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/enums.dart';
import '../../core/animations/app_animations.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/tenant_selector.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  UserRole? _roleFilter;
  List<EmployeeModel> _employees = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchEmployees(reset: true));
  }

  Future<void> _fetchEmployees({required bool reset}) async {
    if (!mounted) return;
    final app = AppScope.of(context);
    final targetPage = reset ? 1 : _page + 1;

    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });

    try {
      final res = await app.employeeService.getEmployees(
        role: _roleFilter,
        tenantId: app.selectedTenantId,
        page: targetPage,
        pageSize: 30,
      );
      if (!mounted) return;
      setState(() {
        _page = res.page;
        _hasMore = res.hasMore;
        _employees = reset ? res.items : [..._employees, ...res.items];
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.errorMessage(e);
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _openCreateEmployeeSheet() async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    var role = UserRole.collector;
    int? chosenTenantId = app.selectedTenantId;
    final selectedPerms = <PermissionCode>{
      PermissionCode.activateSubscription,
      PermissionCode.collectPayment,
    };
    var saving = false;

    final created = await showAppBottomSheet<bool>(
      context: context,
      title: 'إضافة موظف جديد',
      subtitle: 'إضافة جابي أو فني صيانة وتحديد صلاحياته بدقة',
      onDispose: () {
        nameCtrl.dispose();
        userCtrl.dispose();
        passCtrl.dispose();
        phoneCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SuperAdminTenantField(
                app: app,
                selectedTenantId: chosenTenantId,
                onChanged: (v) => setSheetState(() => chosenTenantId = v),
              ),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'الاسم الكامل *',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                first: TextFormField(
                  controller: userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المستخدم *',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                second: TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف *',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور *',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) => v == null || v.length < 6
                    ? 'يجب أن تكون 6 أحرف على الأقل'
                    : null,
              ),
              const SizedBox(height: 14),
              Text('الدور الوظيفي', style: ctx.textTheme.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: [UserRole.collector, UserRole.technician].map((r) {
                  final selected = role == r;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        selected: selected,
                        avatar: Icon(r.icon, size: 17, color: r.color),
                        label: Text(r.arabicLabel),
                        onSelected: (_) {
                          setSheetState(() {
                            role = r;
                            selectedPerms.clear();
                            if (r == UserRole.collector) {
                              selectedPerms.addAll([
                                PermissionCode.activateSubscription,
                                PermissionCode.collectPayment,
                              ]);
                            } else {
                              selectedPerms.add(
                                PermissionCode.manageSupportTickets,
                              );
                            }
                          });
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('الصلاحيات الممنوحة', style: ctx.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PermissionCode.values.map((p) {
                  final active = selectedPerms.contains(p);
                  return FilterChip(
                    selected: active,
                    avatar: Icon(p.icon, size: 15),
                    label: Text(p.arabicLabel),
                    onSelected: (v) {
                      setSheetState(() {
                        if (v) {
                          selectedPerms.add(p);
                        } else {
                          selectedPerms.remove(p);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        if (app.isSuperAdmin && chosenTenantId == null) {
                          showAppSnackBar(
                            ctx,
                            'يرجى تحديد صاحب البرج (المستأجر) أولاً.',
                            type: SnackType.warning,
                          );
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          await app.employeeService.createEmployee(
                            fullName: nameCtrl.text.trim(),
                            username: userCtrl.text.trim(),
                            password: passCtrl.text,
                            phone: phoneCtrl.text.trim(),
                            role: role,
                            permissions: selectedPerms.toList(),
                            tenantId: chosenTenantId,
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(sheetCtx).pop(true);
                        } catch (e) {
                          if (!ctx.mounted) return;
                          setSheetState(() => saving = false);
                          showAppSnackBar(
                            ctx,
                            AppFormatters.errorMessage(e),
                            type: SnackType.error,
                          );
                        }
                      },
                icon: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.person_add_rounded),
                label: const Text('حفظ الموظف'),
              ),
            ],
          ),
        ),
      ),
    );

    if (created == true && mounted) {
      showAppSnackBar(context, 'تمت إضافة الموظف بنجاح', type: SnackType.success);
      _fetchEmployees(reset: true);
    }
  }

  Future<void> _openPermissionsSheet(EmployeeModel emp) async {
    final app = AppScope.of(context);
    final selected = emp.permissions.toSet();
    var saving = false;

    final updated = await showAppBottomSheet<bool>(
      context: context,
      title: 'صلاحيات الموظف',
      subtitle: '${emp.fullName} • ${emp.role.arabicLabel}',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PermissionCode.values.map((p) {
                final isOn = selected.contains(p);
                return FilterChip(
                  selected: isOn,
                  avatar: Icon(p.icon, size: 15),
                  label: Text(p.arabicLabel),
                  onSelected: (v) {
                    setSheetState(() {
                      if (v) {
                        selected.add(p);
                      } else {
                        selected.remove(p);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: saving
                  ? null
                  : () async {
                      setSheetState(() => saving = true);
                      try {
                        await app.employeeService.updatePermissions(
                          employeeId: emp.id,
                          permissions: selected.toList(),
                        );
                        if (!ctx.mounted) return;
                        Navigator.of(sheetCtx).pop(true);
                      } catch (e) {
                        if (!ctx.mounted) return;
                        setSheetState(() => saving = false);
                        showAppSnackBar(
                          ctx,
                          AppFormatters.errorMessage(e),
                          type: SnackType.error,
                        );
                      }
                    },
              icon: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.verified_user_rounded),
              label: const Text('حفظ الصلاحيات'),
            ),
          ],
        ),
      ),
    );

    if (updated == true && mounted) {
      showAppSnackBar(context, 'تم تحديث صلاحيات الموظف', type: SnackType.success);
      _fetchEmployees(reset: true);
    }
  }

  Future<void> _openResetPasswordSheet(EmployeeModel emp) async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final passCtrl = TextEditingController();
    var saving = false;

    final ok = await showAppBottomSheet<bool>(
      context: context,
      title: 'إعادة تعيين كلمة المرور',
      subtitle: '${emp.fullName} (@${emp.username})',
      onDispose: passCtrl.dispose,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور الجديدة *',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                ),
                validator: (v) => v == null || v.length < 6
                    ? 'يجب أن تكون 6 أحرف على الأقل'
                    : null,
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        setSheetState(() => saving = true);
                        try {
                          await app.employeeService.resetPassword(
                            employeeId: emp.id,
                            newPassword: passCtrl.text,
                          );
                          if (!ctx.mounted) return;
                          Navigator.of(sheetCtx).pop(true);
                        } catch (e) {
                          if (!ctx.mounted) return;
                          setSheetState(() => saving = false);
                          showAppSnackBar(
                            ctx,
                            AppFormatters.errorMessage(e),
                            type: SnackType.error,
                          );
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('تحديث كلمة المرور'),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true && mounted) {
      showAppSnackBar(
        context,
        'تم تغيير كلمة مرور ${emp.fullName}',
        type: SnackType.success,
      );
    }
  }

  Future<void> _toggleStatus(EmployeeModel emp, bool active) async {
    try {
      await AppScope.of(context)
          .employeeService
          .toggleStatus(employeeId: emp.id, isActive: active);
      if (!mounted) return;
      _fetchEmployees(reset: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalPadding;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: context.fabBottomPadding),
        child: FloatingActionButton.extended(
          onPressed: _openCreateEmployeeSheet,
          backgroundColor: AppColors.cyan,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('موظف جديد'),
        ),
      ),
      body: ResponsiveContent(
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 4),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: const Text('الكل'),
                      selected: _roleFilter == null,
                      onSelected: (_) {
                        setState(() => _roleFilter = null);
                        _fetchEmployees(reset: true);
                      },
                    ),
                  ),
                  for (final r in [
                    UserRole.collector,
                    UserRole.technician,
                    UserRole.towerOwner,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        selected: _roleFilter == r,
                        avatar: Icon(r.icon, size: 15, color: r.color),
                        label: Text(r.arabicLabel),
                        onSelected: (_) {
                          setState(() => _roleFilter = r);
                          _fetchEmployees(reset: true);
                        },
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const ShimmerListPlaceholder()
                  : _error != null
                      ? ErrorStateView(
                          message: _error!,
                          onRetry: () => _fetchEmployees(reset: true),
                        )
                      : _employees.isEmpty
                          ? const EmptyStateView(
                              icon: Icons.badge_outlined,
                              title: 'لا يوجد موظفون مسجلون',
                              subtitle: 'أضف جباة أو فنيي صيانة ووزع الصلاحيات بسهولة.',
                            )
                          : RefreshIndicator(
                              onRefresh: () => _fetchEmployees(reset: true),
                              child: ResponsiveCardList(
                                itemCount: _employees.length,
                                minCardWidth: 360,
                                maxColumns: 3,
                                footer: PaginationFooter(
                                  hasMore: _hasMore,
                                  isLoadingMore: _loadingMore,
                                  onLoadMore: () =>
                                      _fetchEmployees(reset: false),
                                ),
                                itemBuilder: (ctx, i) {
                                  final emp = _employees[i];
                                  return StaggeredFadeSlide(
                                    index: i,
                                    child: GlassCard(
                                      accentColor: emp.isActive
                                          ? emp.role.color
                                          : null,
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 22,
                                                backgroundColor: emp.role.color
                                                    .withValues(alpha: 0.16),
                                                child: Icon(
                                                  emp.role.icon,
                                                  color: emp.role.color,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      emp.fullName,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: ctx
                                                          .textTheme.titleMedium,
                                                    ),
                                                    Text(
                                                      '@${emp.username} • ${emp.phone}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: ctx
                                                          .textTheme.bodySmall,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Switch(
                                                value: emp.isActive,
                                                onChanged: (v) =>
                                                    _toggleStatus(emp, v),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              StatusPill(
                                                label: emp.role.arabicLabel,
                                                color: emp.role.color,
                                                compact: true,
                                              ),
                                              if (emp.isLockedOut)
                                                const StatusPill(
                                                  label: 'مقفول مؤقتاً',
                                                  color: AppColors.rose,
                                                  compact: true,
                                                ),
                                              if (emp.pendingCashCustody > 0)
                                                InfoMetaChip(
                                                  icon: Icons.payments_outlined,
                                                  text:
                                                      'عهدة: ${AppFormatters.currency(emp.pendingCashCustody)}',
                                                  color: AppColors.emerald,
                                                ),
                                              InfoMetaChip(
                                                icon:
                                                    Icons.verified_user_outlined,
                                                text:
                                                    '${emp.permissions.length} صلاحية',
                                              ),
                                              if (emp.lastLoginAt != null)
                                                InfoMetaChip(
                                                  icon: Icons.login_rounded,
                                                  text:
                                                      'آخر دخول: ${AppFormatters.dateTime(emp.lastLoginAt)}',
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _openPermissionsSheet(emp),
                                                  icon: const Icon(
                                                    Icons.tune_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const Text('الصلاحيات'),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _openResetPasswordSheet(
                                                        emp,
                                                      ),
                                                  icon: const Icon(
                                                    Icons.key_rounded,
                                                    size: 16,
                                                  ),
                                                  label:
                                                      const Text('كلمة المرور'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
