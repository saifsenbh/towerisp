import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/enums.dart';
import '../../core/animations/app_animations.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/financial_charts.dart';
import '../billing/billing_sheets.dart';
import '../shell/main_shell.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<AppSection> onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;

  MonthlyProfitLossReport? _report;
  List<ExpiringSubscriberModel> _expiring = [];
  int _expiringTotal = 0;
  int _subscribersTotal = 0;
  List<CollectorCustodyModel> _custodies = [];
  List<SupportTicketModel> _openTickets = [];
  int _openTicketsTotal = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final app = AppScope.of(context);
    final tenantId = app.selectedTenantId;
    final now = DateTime.now();

    MonthlyProfitLossReport? report;
    List<ExpiringSubscriberModel> expiring = [];
    int expiringTotal = 0;
    int subscribersTotal = 0;
    List<CollectorCustodyModel> custodies = [];
    List<SupportTicketModel> openTickets = [];
    int openTicketsTotal = 0;
    String? firstError;

    final futures = <Future<void>>[];

    if (app.can(PermissionCode.viewFinancialReports)) {
      futures.add(
        app.billingService
            .getMonthlyProfitLoss(
              year: now.year,
              month: now.month,
              tenantId: tenantId,
            )
            .then<void>((r) {
          report = r;
        }).catchError((Object e) {
          firstError ??= AppFormatters.errorMessage(e);
        }),
      );
    }

    if (app.isSuperAdmin ||
        app.isTowerOwner ||
        app.can(PermissionCode.activateSubscription) ||
        app.can(PermissionCode.collectPayment)) {
      futures.add(
        app.subscriberService
            .getSubscribers(tenantId: tenantId, page: 1, pageSize: 1)
            .then<void>((r) {
          subscribersTotal = r.total;
        }).catchError((Object e) {
          firstError ??= AppFormatters.errorMessage(e);
        }),
      );
      futures.add(
        app.subscriberService
            .getExpiringSubscribers(
              withinDays: 3,
              tenantId: tenantId,
              page: 1,
              pageSize: 5,
            )
            .then<void>((r) {
          expiring = r.items;
          expiringTotal = r.total;
        }).catchError((Object e) {
          firstError ??= AppFormatters.errorMessage(e);
        }),
      );
    }

    if (app.can(PermissionCode.receiveCollectorHandover) ||
        app.can(PermissionCode.viewFinancialReports)) {
      futures.add(
        app.billingService
            .getCollectorsCustody(tenantId: tenantId)
            .then<void>((r) {
          custodies = r;
        }).catchError((Object e) {
          firstError ??= AppFormatters.errorMessage(e);
        }),
      );
    }

    if (app.can(PermissionCode.manageSupportTickets)) {
      futures.add(
        app.ticketService
            .getTickets(
              status: TicketStatus.open,
              tenantId: tenantId,
              page: 1,
              pageSize: 4,
            )
            .then<void>((r) {
          openTickets = r.items;
          openTicketsTotal = r.total;
        }).catchError((Object e) {
          firstError ??= AppFormatters.errorMessage(e);
        }),
      );
    }

    await Future.wait(futures);
    if (!mounted) return;

    final hasAnyData = report != null ||
        expiring.isNotEmpty ||
        custodies.isNotEmpty ||
        openTickets.isNotEmpty ||
        subscribersTotal > 0;

    setState(() {
      _report = report;
      _expiring = expiring;
      _expiringTotal = expiringTotal;
      _subscribersTotal = subscribersTotal;
      _custodies = custodies;
      _openTickets = openTickets;
      _openTicketsTotal = openTicketsTotal;
      _error = hasAnyData ? null : firstError;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();

    if (_loading) {
      return _buildSkeleton();
    }

    if (_error != null) {
      return ErrorStateView(message: _error!, onRetry: _loadData);
    }

    final totalPendingCustody =
        _custodies.fold<double>(0, (sum, c) => sum + c.pendingCash);

    final hPad = context.horizontalPadding;
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ResponsiveContent(
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, context.listBottomPadding),
          children: [
              // Executive Hero Banner
              StaggeredFadeSlide(
                index: 0,
                child: _HeroBanner(
                  displayName: app.displayName,
                  role: app.userRole,
                  monthLabel: '${AppFormatters.monthName(now.month)} ${now.year}',
                  netProfit: _report?.netProfit,
                  subscriptionsCount: _report?.subscriptionsCount,
                  onRefresh: _loadData,
                ),
              ),
              const SizedBox(height: 18),

              // Quick Actions
              StaggeredFadeSlide(
                index: 1,
                child: _QuickActionsRow(
                  app: app,
                  onNavigate: widget.onNavigate,
                  onActionSuccess: _loadData,
                ),
              ),
              const SizedBox(height: 22),

              // KPI Grid
              SectionHeader(
                title: 'مؤشرات الأداء الفورية',
                subtitle: 'ملخص حالة الشبكة والتحصيل للشهر الحالي',
                trailing: app.can(PermissionCode.viewFinancialReports)
                    ? TextButton(
                        onPressed: () => widget.onNavigate(AppSection.billing),
                        child: const Text('التقرير الكامل'),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (ctx, constraints) {
                  final cols = constraints.maxWidth >= 900
                      ? 4
                      : constraints.maxWidth >= 560
                          ? 3
                          : 2;
                  final metrics = <Widget>[
                    if (_report != null) ...[
                      KpiMetricCard(
                        index: 0,
                        title: 'إجمالي الإيرادات',
                        value: _report!.totalRevenue,
                        formatter: (v) => AppFormatters.currency(v),
                        icon: Icons.trending_up_rounded,
                        color: AppColors.cyan,
                        subtitle: '${_report!.subscriptionsCount} اشتراك هذا الشهر',
                        onTap: () => widget.onNavigate(AppSection.billing),
                      ),
                      KpiMetricCard(
                        index: 1,
                        title: 'صافي الربح',
                        value: _report!.netProfit,
                        formatter: (v) => AppFormatters.currency(v),
                        icon: Icons.auto_graph_rounded,
                        color: _report!.netProfit >= 0
                            ? AppColors.emerald
                            : AppColors.rose,
                        subtitle:
                            'الربح الإجمالي ${AppFormatters.currency(_report!.grossProfit)}',
                        onTap: () => widget.onNavigate(AppSection.billing),
                      ),
                      KpiMetricCard(
                        index: 2,
                        title: 'النقد المحصّل',
                        value: _report!.collectedCash,
                        formatter: (v) => AppFormatters.currency(v),
                        icon: Icons.account_balance_wallet_rounded,
                        color: AppColors.indigo,
                        subtitle:
                            'ديون غير مسددة ${AppFormatters.currency(_report!.unpaidDebt)}',
                        onTap: () => widget.onNavigate(AppSection.billing),
                      ),
                    ],
                    KpiMetricCard(
                      index: 3,
                      title: 'المشتركين',
                      value: _subscribersTotal.toDouble(),
                      formatter: (v) => AppFormatters.number(v.round()),
                      icon: Icons.people_alt_rounded,
                      color: AppColors.emerald,
                      subtitle: '$_expiringTotal قارب على الانتهاء',
                      onTap: () => widget.onNavigate(AppSection.subscribers),
                    ),
                    if (_custodies.isNotEmpty)
                      KpiMetricCard(
                        index: 4,
                        title: 'عهدة الجباة',
                        value: totalPendingCustody,
                        formatter: (v) => AppFormatters.currency(v),
                        icon: Icons.handshake_rounded,
                        color: AppColors.amber,
                        subtitle: '${_custodies.length} جابي لديه عهدة',
                        onTap: () => widget.onNavigate(AppSection.billing),
                      ),
                    if (app.can(PermissionCode.manageSupportTickets))
                      KpiMetricCard(
                        index: 5,
                        title: 'تذاكر مفتوحة',
                        value: _openTicketsTotal.toDouble(),
                        formatter: (v) => AppFormatters.number(v.round()),
                        icon: Icons.support_agent_rounded,
                        color: AppColors.rose,
                        subtitle: 'بانتظار المعالجة الفنية',
                        onTap: () => widget.onNavigate(AppSection.tickets),
                      ),
                  ];

                  return GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 148,
                    ),
                    children: metrics,
                  );
                },
              ),

              // Visual Financial Breakdown & Collection Gauge
              if (_report != null) ...[
                const SizedBox(height: 22),
                LayoutBuilder(
                  builder: (ctx, constraints) {
                    final barCard = GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تحليل الأرباح والمصاريف',
                            style: ctx.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'مقارنة الإيرادات والتكاليف لشهر ${AppFormatters.monthName(_report!.month)}',
                            style: ctx.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 18),
                          AnimatedFinancialBarChart(
                            items: [
                              FinancialBarItem(
                                label: 'إجمالي الإيرادات',
                                value: _report!.totalRevenue,
                                color: AppColors.cyan,
                              ),
                              FinancialBarItem(
                                label: 'تكلفة الباقات',
                                value: _report!.packageCosts,
                                color: AppColors.amber,
                              ),
                              FinancialBarItem(
                                label: 'المصاريف التشغيلية',
                                value: _report!.operatingExpenses,
                                color: AppColors.rose,
                              ),
                              FinancialBarItem(
                                label: 'صافي الربح',
                                value: _report!.netProfit,
                                color: AppColors.emerald,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );

                    final gaugeCard = GlassCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              'كفاءة التحصيل',
                              style: ctx.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 16),
                          AnimatedCollectionGauge(
                            paidAmount: _report!.monthSalesPaidAmount,
                            unpaidAmount: _report!.unpaidDebt,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _LegendDot(
                                label: 'مدفوع',
                                value: AppFormatters.currency(
                                  _report!.monthSalesPaidAmount,
                                ),
                                color: AppColors.emerald,
                              ),
                              _LegendDot(
                                label: 'دين متبقي',
                                value: AppFormatters.currency(_report!.unpaidDebt),
                                color: AppColors.rose,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );

                    if (constraints.maxWidth >= 780) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: barCard),
                          const SizedBox(width: 14),
                          Expanded(flex: 2, child: gaugeCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        barCard,
                        const SizedBox(height: 14),
                        gaugeCard,
                      ],
                    );
                  },
                ),
              ],

              // Responsive operational sections (2-column on wide screens, stacked on compact)
              if (_expiring.isNotEmpty ||
                  _custodies.isNotEmpty ||
                  _openTickets.isNotEmpty) ...[
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (ctx, constraints) {
                    final expiringWidget = _expiring.isEmpty
                        ? null
                        : _buildExpiringSection(ctx);
                    final custodyWidget = _custodies.isEmpty
                        ? null
                        : _buildCustodySection(ctx, app);
                    final ticketsWidget = _openTickets.isEmpty
                        ? null
                        : _buildTicketsSection(ctx);

                    final panels = <Widget>[
                      ?expiringWidget,
                      ?custodyWidget,
                      ?ticketsWidget,
                    ];

                    if (constraints.maxWidth >= 900 && panels.length >= 2) {
                      return Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: panels[0]),
                              const SizedBox(width: 16),
                              Expanded(child: panels[1]),
                            ],
                          ),
                          if (panels.length == 3) ...[
                            const SizedBox(height: 18),
                            panels[2],
                          ],
                        ],
                      );
                    }

                    return Column(
                      children: [
                        for (var i = 0; i < panels.length; i++) ...[
                          if (i > 0) const SizedBox(height: 18),
                          panels[i],
                        ],
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      );
  }

  Widget _buildExpiringSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'اشتراكات قاربت على الانتهاء',
          subtitle: 'تنتهي خلال 3 أيام قادمة',
          trailing: TextButton(
            onPressed: () => widget.onNavigate(AppSection.subscribers),
            child: Text('عرض الكل ($_expiringTotal)'),
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _expiring.length; i++) ...[
          StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              accentColor: AppColors.amber,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      color: AppColors.amber,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _expiring[i].fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_expiring[i].packageName} • ${_expiring[i].phone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusPill(
                        label: AppFormatters.daysRemaining(_expiring[i].endDate),
                        color: AppColors.amber,
                        pulse: true,
                        compact: true,
                      ),
                      if (_expiring[i].remainingAmount > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          'متبقي ${AppFormatters.currency(_expiring[i].remainingAmount)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.rose,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (i != _expiring.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildCustodySection(BuildContext context, AppController app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'عهدة الجباة بانتظار التسليم',
          trailing: TextButton(
            onPressed: () => widget.onNavigate(AppSection.billing),
            child: const Text('إدارة العهد'),
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _custodies.length; i++) ...[
          StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.emerald.withValues(alpha: 0.16),
                    child: const Icon(
                      Icons.payments_rounded,
                      color: AppColors.emerald,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _custodies[i].collectorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleSmall,
                        ),
                        Text(
                          '${_custodies[i].paymentsCount} دفعة نقدية معلقة',
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    AppFormatters.currency(_custodies[i].pendingCash),
                    style: context.textTheme.titleSmall?.copyWith(
                      color: AppColors.emerald,
                    ),
                  ),
                  if (app.can(PermissionCode.receiveCollectorHandover) &&
                      _custodies[i].pendingCash > 0) ...[
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        final ok = await showSettleCustodySheet(
                          context: context,
                          custody: _custodies[i],
                        );
                        if (ok) _loadData();
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      child: const Text('استلام'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (i != _custodies.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildTicketsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'أحدث تذاكر الدعم المفتوحة',
          trailing: TextButton(
            onPressed: () => widget.onNavigate(AppSection.tickets),
            child: Text('الكل ($_openTicketsTotal)'),
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _openTickets.length; i++) ...[
          StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              onTap: () => widget.onNavigate(AppSection.tickets),
              accentColor: AppColors.rose,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const PulseDot(color: AppColors.rose, size: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _openTickets[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${_openTickets[i].subscriberName} • ${_openTickets[i].sector}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppFormatters.date(_openTickets[i].createdAt),
                    style: context.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
          if (i != _openTickets.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildSkeleton() {
    final hPad = context.horizontalPadding;
    return ResponsiveContent(
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final cols = constraints.maxWidth >= 900
              ? 4
              : constraints.maxWidth >= 560
                  ? 3
                  : 2;
          return ListView(
            padding: EdgeInsets.all(hPad),
            children: [
              const ShimmerBox(height: 152, radius: 24),
              const SizedBox(height: 16),
              const ShimmerBox(height: 76, radius: 18),
              const SizedBox(height: 20),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 140,
                ),
                children: [
                  for (var i = 0; i < cols; i++)
                    const ShimmerBox(height: 140, radius: 20),
                ],
              ),
              const SizedBox(height: 16),
              const ShimmerBox(height: 210, radius: 20),
            ],
          );
        },
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final String displayName;
  final UserRole? role;
  final String monthLabel;
  final double? netProfit;
  final int? subscriptionsCount;
  final VoidCallback onRefresh;

  const _HeroBanner({
    required this.displayName,
    required this.role,
    required this.monthLabel,
    required this.netProfit,
    required this.subscriptionsCount,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.heroCardGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.cyan.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: -24,
            bottom: -36,
            child: Icon(
              Icons.cell_tower_rounded,
              size: 148,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PulseDot(color: Color(0xFF34D399), size: 7),
                        const SizedBox(width: 6),
                        Text(
                          monthLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'تحديث',
                    onPressed: onRefresh,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (ctx, constraints) {
                  final greeting = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أهلاً بك، $displayName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        role != null
                            ? 'لوحة قيادة ${role!.arabicLabel} • متابعة فورية للأبراج والمالية'
                            : 'متابعة فورية للأبراج والمشتركين والمالية',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  );

                  final profitBox = netProfit == null
                      ? null
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'صافي ربح الشهر',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.78),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    AnimatedCounter(
                                      value: netProfit!,
                                      formatter: (v) => AppFormatters.currency(v),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (subscriptionsCount != null) ...[
                                const SizedBox(width: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '$subscriptionsCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        'تفعيل شهري',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.82),
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );

                  if (constraints.maxWidth >= 660 && profitBox != null) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: greeting),
                        const SizedBox(width: 18),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 260, maxWidth: 360),
                          child: profitBox,
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      greeting,
                      if (profitBox != null) ...[
                        const SizedBox(height: 16),
                        profitBox,
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  final AppController app;
  final ValueChanged<AppSection> onNavigate;
  final VoidCallback onActionSuccess;

  const _QuickActionsRow({
    required this.app,
    required this.onNavigate,
    required this.onActionSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final actions = <_QuickActionData>[
      if (app.can(PermissionCode.activateSubscription))
        _QuickActionData(
          label: 'تفعيل اشتراك',
          icon: Icons.bolt_rounded,
          color: AppColors.cyan,
          onTap: () async {
            final ok = await showActivateSubscriptionSheet(context: context);
            if (ok) onActionSuccess();
          },
        ),
      if (app.can(PermissionCode.collectPayment))
        _QuickActionData(
          label: 'تحصيل دفعة',
          icon: Icons.payments_rounded,
          color: AppColors.emerald,
          onTap: () async {
            final ok = await showRecordPaymentSheet(context: context);
            if (ok) onActionSuccess();
          },
        ),
      if (app.can(PermissionCode.manageSupportTickets))
        _QuickActionData(
          label: 'تذاكر الدعم',
          icon: Icons.support_agent_rounded,
          color: AppColors.amber,
          onTap: () => onNavigate(AppSection.tickets),
        ),
      if (app.can(PermissionCode.manageTowersAndSectors) ||
          app.can(PermissionCode.managePackages))
        _QuickActionData(
          label: 'الأبراج والباقات',
          icon: Icons.cell_tower_rounded,
          color: AppColors.violet,
          onTap: () => onNavigate(AppSection.infrastructure),
        ),
      if (app.can(PermissionCode.manageExpenses))
        _QuickActionData(
          label: 'المصاريف',
          icon: Icons.receipt_long_rounded,
          color: AppColors.rose,
          onTap: () => onNavigate(AppSection.expenses),
        ),
    ];

    if (actions.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (ctx, constraints) {
        Widget buildTile(_QuickActionData a) => GlassCard(
              onTap: a.onTap,
              accentColor: a.color,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              radius: 18,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: a.color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(a.icon, color: a.color, size: 20),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    a.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ctx.textTheme.labelSmall?.copyWith(
                      color: ctx.textTheme.bodyMedium?.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );

        if (constraints.maxWidth >= actions.length * 130) {
          return SizedBox(
            height: 86,
            child: Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: buildTile(actions[i])),
                ],
              ],
            ),
          );
        }

        return SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: actions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(
              width: 122,
              child: buildTile(actions[i]),
            ),
          ),
        );
      },
    );
  }
}

class _QuickActionData {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionData({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

class _LegendDot extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _LegendDot({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(label, style: context.textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 3),
        Text(value, style: context.textTheme.titleSmall),
      ],
    );
  }
}
