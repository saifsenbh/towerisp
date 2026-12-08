import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/enums.dart';
import '../../core/animations/app_animations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/tenant_selector.dart';
import '../audit_logs/audit_logs_screen.dart';
import '../billing/billing_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../employees/employees_screen.dart';
import '../expenses/expenses_screen.dart';
import '../infrastructure/infrastructure_screen.dart';
import '../subscribers/subscribers_screen.dart';
import '../tenants/tenants_screen.dart';
import '../tickets/tickets_screen.dart';

enum AppSection {
  dashboard('الرئيسية', Icons.space_dashboard_rounded, AppColors.cyan),
  subscribers('المشتركين', Icons.people_alt_rounded, AppColors.emerald),
  billing('المالية والجباية', Icons.account_balance_wallet_rounded, AppColors.indigo),
  infrastructure('الأبراج والباقات', Icons.cell_tower_rounded, AppColors.violet),
  tickets('الدعم الفني', Icons.support_agent_rounded, AppColors.amber),
  expenses('المصاريف', Icons.receipt_long_rounded, AppColors.rose),
  employees('الموظفين', Icons.badge_rounded, AppColors.cyanLight),
  tenants('المستأجرين', Icons.business_rounded, AppColors.violet),
  auditLogs('سجل التدقيق', Icons.history_rounded, Color(0xFF64748B));

  final String label;
  final IconData icon;
  final Color color;
  const AppSection(this.label, this.icon, this.color);
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  AppSection _active = AppSection.dashboard;
  bool? _sidebarExpandedOverride;

  List<AppSection> _permittedSections(AppController app) {
    final sections = <AppSection>[AppSection.dashboard];

    if (app.isSuperAdmin ||
        app.isTowerOwner ||
        app.can(PermissionCode.activateSubscription) ||
        app.can(PermissionCode.collectPayment) ||
        app.can(PermissionCode.manageSupportTickets)) {
      sections.add(AppSection.subscribers);
    }

    if (app.can(PermissionCode.viewFinancialReports) ||
        app.can(PermissionCode.activateSubscription) ||
        app.can(PermissionCode.collectPayment) ||
        app.can(PermissionCode.receiveCollectorHandover)) {
      sections.add(AppSection.billing);
    }

    if (app.can(PermissionCode.manageTowersAndSectors) ||
        app.can(PermissionCode.managePackages)) {
      sections.add(AppSection.infrastructure);
    }

    if (app.can(PermissionCode.manageSupportTickets)) {
      sections.add(AppSection.tickets);
    }

    if (app.can(PermissionCode.manageExpenses)) {
      sections.add(AppSection.expenses);
    }

    if (app.can(PermissionCode.manageEmployees)) {
      sections.add(AppSection.employees);
    }

    if (app.isSuperAdmin) {
      sections.add(AppSection.tenants);
    }

    if (app.isSuperAdmin || app.isTowerOwner) {
      sections.add(AppSection.auditLogs);
    }

    return sections;
  }

  void _navigate(AppSection section) {
    if (_active == section) return;
    setState(() => _active = section);
  }

  Widget _buildActiveScreen(AppSection section) {
    return switch (section) {
      AppSection.dashboard => DashboardScreen(onNavigate: _navigate),
      AppSection.subscribers => const SubscribersScreen(),
      AppSection.billing => const BillingScreen(),
      AppSection.infrastructure => const InfrastructureScreen(),
      AppSection.tickets => const TicketsScreen(),
      AppSection.expenses => const ExpensesScreen(),
      AppSection.employees => const EmployeesScreen(),
      AppSection.tenants => TenantsScreen(
          onSelectTenantFilter: () => _navigate(AppSection.dashboard),
        ),
      AppSection.auditLogs => const AuditLogsScreen(),
    };
  }

  Future<void> _openChangePasswordSheet() async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var saving = false;

    await showAppBottomSheet<void>(
      context: context,
      title: 'تغيير كلمة المرور',
      subtitle: 'سيتم تسجيل خروجك تلقائياً بعد تحديث كلمة المرور',
      onDispose: () {
        currentCtrl.dispose();
        newCtrl.dispose();
        confirmCtrl.dispose();
      },
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: currentCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور الحالية',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور الجديدة',
                      prefixIcon: Icon(Icons.vpn_key_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.length < 6) {
                        return 'يجب أن تكون 6 أحرف على الأقل';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'تأكيد كلمة المرور الجديدة',
                      prefixIcon: Icon(Icons.check_circle_outline_rounded),
                    ),
                    validator: (v) => v != newCtrl.text
                        ? 'كلمتا المرور غير متطابقتين'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              final app = AppScope.of(context);
                              await app.changePassword(
                                currentPassword: currentCtrl.text,
                                newPassword: newCtrl.text,
                              );
                              if (sheetCtx.mounted) {
                                Navigator.of(sheetCtx).pop();
                              }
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
                        : const Text('حفظ كلمة المرور'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من رغبتك في تسجيل الخروج من النظام؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await AppScope.of(context).logout();
    }
  }

  void _openMoreSheet(List<AppSection> allSections) {
    final app = AppScope.of(context);
    showAppBottomSheet<void>(
      context: context,
      title: 'أقسام النظام',
      subtitle: '${app.displayName} • ${app.userRole?.arabicLabel ?? ''}',
      builder: (sheetCtx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allSections.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (ctx, i) {
                final sec = allSections[i];
                final isSelected = sec == _active;
                return GlassCard(
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _navigate(sec);
                  },
                  accentColor: isSelected ? sec.color : null,
                  padding: const EdgeInsets.all(10),
                  radius: 18,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: sec.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(sec.icon, color: sec.color, size: 22),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        sec.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: ctx.textTheme.labelSmall?.copyWith(
                          color: isSelected ? sec.color : ctx.textTheme.bodyMedium?.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      _openChangePasswordSheet();
                    },
                    icon: const Icon(Icons.key_rounded, size: 18),
                    label: const Text('تغيير كلمة المرور'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.rose,
                      side: BorderSide(color: AppColors.rose.withValues(alpha: 0.4)),
                    ),
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      _confirmLogout();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('تسجيل الخروج'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final sections = _permittedSections(app);
    final current = sections.contains(_active) ? _active : sections.first;
    final screenContent = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey('${current.name}_${app.selectedTenantId ?? "all"}'),
        child: _buildActiveScreen(current),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isTabletOrDesktop = width >= 640;
        if (isTabletOrDesktop) {
          final defaultExpanded = width >= 1080;
          final expanded = _sidebarExpandedOverride ?? defaultExpanded;
          return Scaffold(
            body: Row(
              children: [
                _AdaptiveSideNavigation(
                  sections: sections,
                  active: current,
                  expanded: expanded,
                  onToggleExpanded: () {
                    setState(() => _sidebarExpandedOverride = !expanded);
                  },
                  onSelect: _navigate,
                  onChangePassword: _openChangePasswordSheet,
                  onLogout: _confirmLogout,
                ),
                Expanded(
                  child: Column(
                    children: [
                      _TopHeaderBar(
                        active: current,
                        showBrand: false,
                        onChangePassword: _openChangePasswordSheet,
                        onLogout: _confirmLogout,
                      ),
                      Expanded(child: screenContent),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final primaryTabs = sections.take(4).toList();
        final hasExtra = sections.length > 4;

        return Scaffold(
          extendBody: true,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(68),
            child: SafeArea(
              bottom: false,
              child: _TopHeaderBar(
                active: current,
                showBrand: true,
                onChangePassword: _openChangePasswordSheet,
                onLogout: _confirmLogout,
              ),
            ),
          ),
          body: screenContent,
          bottomNavigationBar: _FloatingPillNavBar(
            primaryTabs: primaryTabs,
            active: current,
            hasExtra: hasExtra,
            onSelect: _navigate,
            onOpenMore: () => _openMoreSheet(sections),
          ),
        );
      },
    );
  }
}

class _TopHeaderBar extends StatelessWidget {
  final AppSection active;
  final bool showBrand;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;

  const _TopHeaderBar({
    required this.active,
    required this.showBrand,
    required this.onChangePassword,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.userRole;

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: context.borderColor)),
      ),
      child: Row(
        children: [
          if (showBrand) ...[
            const TowerBrandMark(size: 38, animate: false),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    active.label,
                    key: ValueKey(active.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleLarge?.copyWith(fontSize: 18),
                  ),
                ),
                if (app.isSuperAdmin)
                  GestureDetector(
                    onTap: () => showTenantSwitcherSheet(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          app.selectedTenantId != null
                              ? Icons.filter_alt_rounded
                              : Icons.business_rounded,
                          size: 13,
                          color: AppColors.violet,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            app.selectedTenantId != null
                                ? 'المستأجر: ${app.selectedTenantName ?? "#${app.selectedTenantId}"} ▾'
                                : 'جميع المستأجرين ▾',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.violet,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (role != null)
                  Text(
                    '${app.displayName} • ${role.arabicLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelSmall,
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.isDark ? 'الوضع النهاري' : 'الوضع الليلي',
            onPressed: app.toggleTheme,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Icon(
                context.isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                key: ValueKey(context.isDark),
                size: 21,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'الحساب',
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: context.borderColor),
            ),
            onSelected: (v) {
              if (v == 'pwd') onChangePassword();
              if (v == 'logout') onLogout();
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.displayName, style: ctx.textTheme.titleSmall),
                    if (role != null)
                      Text(
                        role.arabicLabel,
                        style: ctx.textTheme.labelSmall?.copyWith(color: role.color),
                      ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'pwd',
                child: Row(
                  children: [
                    Icon(Icons.key_rounded, size: 18),
                    SizedBox(width: 10),
                    Text('تغيير كلمة المرور'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18, color: AppColors.rose),
                    SizedBox(width: 10),
                    Text(
                      'تسجيل الخروج',
                      style: TextStyle(color: AppColors.rose),
                    ),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.brandGradient,
              ),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: context.cardBg,
                child: Icon(
                  role?.icon ?? Icons.person_rounded,
                  size: 18,
                  color: role?.color ?? AppColors.cyan,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdaptiveSideNavigation extends StatelessWidget {
  final List<AppSection> sections;
  final AppSection active;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<AppSection> onSelect;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;

  const _AdaptiveSideNavigation({
    required this.sections,
    required this.active,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onSelect,
    required this.onChangePassword,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final role = app.userRole;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      width: expanded ? 264 : 84,
      decoration: BoxDecoration(
        color: context.cardBg,
        border: Border(left: BorderSide(color: context.borderColor)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                expanded ? 14 : 8,
                16,
                expanded ? 16 : 8,
                14,
              ),
              child: expanded
                  ? Row(
                      children: [
                        const TowerBrandMark(size: 40, animate: false),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TowerISP',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.titleLarge,
                              ),
                              Text(
                                'إدارة الشبكة والأبراج',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'طي القائمة',
                          onPressed: onToggleExpanded,
                          icon: const Icon(Icons.chevron_right_rounded, size: 20),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        const TowerBrandMark(size: 40, animate: false),
                        const SizedBox(height: 8),
                        IconButton(
                          tooltip: 'توسيع القائمة',
                          onPressed: onToggleExpanded,
                          icon: const Icon(Icons.chevron_left_rounded, size: 20),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
            ),
            Divider(height: 1, color: context.borderColor),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.symmetric(
                  horizontal: expanded ? 12 : 10,
                  vertical: 12,
                ),
                itemCount: sections.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (ctx, i) {
                  final sec = sections[i];
                  final selected = sec == active;
                  final tile = AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: selected
                          ? sec.color.withValues(alpha: context.isDark ? 0.16 : 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: selected
                            ? sec.color.withValues(alpha: 0.35)
                            : Colors.transparent,
                      ),
                    ),
                    child: expanded
                        ? ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                            leading: Icon(
                              sec.icon,
                              size: 21,
                              color: selected ? sec.color : context.subtleText,
                            ),
                            title: Text(
                              sec.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight:
                                    selected ? FontWeight.w800 : FontWeight.w600,
                                color: selected
                                    ? sec.color
                                    : context.textTheme.bodyMedium?.color,
                              ),
                            ),
                            onTap: () => onSelect(sec),
                          )
                        : InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: () => onSelect(sec),
                            child: SizedBox(
                              height: 48,
                              child: Center(
                                child: Icon(
                                  sec.icon,
                                  size: 22,
                                  color: selected ? sec.color : context.subtleText,
                                ),
                              ),
                            ),
                          ),
                  );
                  return expanded
                      ? tile
                      : Tooltip(message: sec.label, child: tile);
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.all(expanded ? 12 : 10),
              child: expanded
                  ? GlassCard(
                      padding: const EdgeInsets.all(12),
                      radius: 16,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: (role?.color ?? AppColors.cyan)
                                    .withValues(alpha: 0.18),
                                child: Icon(
                                  role?.icon ?? Icons.person_rounded,
                                  color: role?.color ?? AppColors.cyan,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      app.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textTheme.titleSmall,
                                    ),
                                    if (role != null)
                                      Text(
                                        role.arabicLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.textTheme.labelSmall
                                            ?.copyWith(color: role.color),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: onChangePassword,
                                  icon: const Icon(Icons.key_rounded, size: 15),
                                  label: const Text(
                                    'المرور',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.rose,
                                  ),
                                  onPressed: onLogout,
                                  icon:
                                      const Icon(Icons.logout_rounded, size: 15),
                                  label: const Text(
                                    'خروج',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'تغيير كلمة المرور',
                          onPressed: onChangePassword,
                          icon: const Icon(Icons.key_rounded, size: 18),
                        ),
                        const SizedBox(height: 8),
                        IconButton.filledTonal(
                          tooltip: 'تسجيل الخروج',
                          style: IconButton.styleFrom(
                            foregroundColor: AppColors.rose,
                          ),
                          onPressed: onLogout,
                          icon: const Icon(Icons.logout_rounded, size: 18),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingPillNavBar extends StatelessWidget {
  final List<AppSection> primaryTabs;
  final AppSection active;
  final bool hasExtra;
  final ValueChanged<AppSection> onSelect;
  final VoidCallback onOpenMore;

  const _FloatingPillNavBar({
    required this.primaryTabs,
    required this.active,
    required this.hasExtra,
    required this.onSelect,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    final isMoreActive = hasExtra && !primaryTabs.contains(active);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: context.cardBg.withValues(alpha: context.isDark ? 0.96 : 0.98),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: context.isDark ? 0.45 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (final tab in primaryTabs)
                Expanded(
                  child: _NavPillItem(
                    icon: tab.icon,
                    label: tab.label.split(' ').first,
                    color: tab.color,
                    selected: active == tab,
                    onTap: () => onSelect(tab),
                  ),
                ),
              if (hasExtra)
                Expanded(
                  child: _NavPillItem(
                    icon: Icons.grid_view_rounded,
                    label: 'المزيد',
                    color: AppColors.cyan,
                    selected: isMoreActive,
                    onTap: onOpenMore,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: context.isDark ? 0.18 : 0.13)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 220),
              child: Icon(
                icon,
                size: 21,
                color: selected ? color : context.subtleText,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? color : context.subtleText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
