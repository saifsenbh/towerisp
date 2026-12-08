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
import 'billing_sheets.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Report state
  late int _year;
  late int _month;
  MonthlyProfitLossReport? _report;
  bool _reportLoading = true;
  String? _reportError;

  // Custody state
  List<CollectorCustodyModel> _custodies = [];
  bool _custodyLoading = true;
  String? _custodyError;

  // Handovers state
  List<HandoverModel> _handovers = [];
  int _handoverPage = 1;
  bool _handoverHasMore = false;
  bool _handoverLoading = true;
  bool _handoverLoadingMore = false;
  String? _handoverError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _loadReport(),
      _loadCustodies(),
      _loadHandovers(reset: true),
    ]);
  }

  Future<void> _loadReport() async {
    if (!mounted) return;
    final app = AppScope.of(context);
    if (!app.can(PermissionCode.viewFinancialReports)) {
      setState(() {
        _reportLoading = false;
        _reportError = 'ليس لديك صلاحية عرض التقارير المالية.';
      });
      return;
    }

    setState(() {
      _reportLoading = true;
      _reportError = null;
    });
    try {
      final r = await app.billingService.getMonthlyProfitLoss(
        year: _year,
        month: _month,
        tenantId: app.selectedTenantId,
      );
      if (!mounted) return;
      setState(() {
        _report = r;
        _reportLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reportError = AppFormatters.errorMessage(e);
        _reportLoading = false;
      });
    }
  }

  Future<void> _loadCustodies() async {
    if (!mounted) return;
    final app = AppScope.of(context);
    setState(() {
      _custodyLoading = true;
      _custodyError = null;
    });
    try {
      final list = await app.billingService.getCollectorsCustody(
        tenantId: app.selectedTenantId,
      );
      if (!mounted) return;
      setState(() {
        _custodies = list;
        _custodyLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _custodyError = AppFormatters.errorMessage(e);
        _custodyLoading = false;
      });
    }
  }

  Future<void> _loadHandovers({required bool reset}) async {
    if (!mounted) return;
    final app = AppScope.of(context);
    final targetPage = reset ? 1 : _handoverPage + 1;
    setState(() {
      if (reset) {
        _handoverLoading = true;
        _handoverError = null;
      } else {
        _handoverLoadingMore = true;
      }
    });
    try {
      final res = await app.handoverService.getHandovers(
        tenantId: app.selectedTenantId,
        page: targetPage,
        pageSize: 30,
      );
      if (!mounted) return;
      setState(() {
        _handoverPage = res.page;
        _handoverHasMore = res.hasMore;
        _handovers = reset ? res.items : [..._handovers, ...res.items];
        _handoverLoading = false;
        _handoverLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _handoverError = AppFormatters.errorMessage(e);
        _handoverLoading = false;
        _handoverLoadingMore = false;
      });
    }
  }

  void _shiftMonth(int delta) {
    final dt = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = dt.year;
      _month = dt.month;
    });
    _loadReport();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);

    final hPad = context.horizontalPadding;
    return ResponsiveContent(
      child: Column(
        children: [
          // Quick Billing Action Strip
          if (app.can(PermissionCode.activateSubscription) ||
              app.can(PermissionCode.collectPayment))
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 6),
              child: Row(
                children: [
                  if (app.can(PermissionCode.activateSubscription))
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final ok = await showActivateSubscriptionSheet(
                            context: context,
                          );
                          if (ok) _refreshAll();
                        },
                        icon: const Icon(Icons.bolt_rounded, size: 18),
                        label: const Text('تفعيل اشتراك'),
                      ),
                    ),
                  if (app.can(PermissionCode.activateSubscription) &&
                      app.can(PermissionCode.collectPayment))
                    const SizedBox(width: 10),
                  if (app.can(PermissionCode.collectPayment))
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emerald,
                        ),
                        onPressed: () async {
                          final ok =
                              await showRecordPaymentSheet(context: context);
                          if (ok) _refreshAll();
                        },
                        icon: const Icon(Icons.payments_rounded, size: 18),
                        label: const Text('تحصيل دفعة'),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.borderColor),
              ),
              child: TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'الأرباح والخسائر'),
                  Tab(text: 'عهدة الجباة'),
                  Tab(text: 'سجل التسليمات'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProfitLossTab(),
                _buildCustodyTab(app),
                _buildHandoversTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitLossTab() {
    final hPad = context.horizontalPadding;
    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: EdgeInsets.fromLTRB(hPad, 6, hPad, context.listBottomPadding),
        children: [
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            radius: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'الشهر السابق',
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: Text(
                    '${AppFormatters.monthName(_month)} $_year',
                    key: ValueKey('$_year-$_month'),
                    style: context.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'الشهر التالي',
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_reportLoading) ...[
            const ShimmerBox(height: 120, radius: 20),
            const SizedBox(height: 12),
            const ShimmerBox(height: 220, radius: 20),
          ] else if (_reportError != null) ...[
            ErrorStateView(message: _reportError!, onRetry: _loadReport),
          ] else if (_report != null) ...[
            LayoutBuilder(
              builder: (ctx, constraints) {
                final cols = constraints.maxWidth >= 760 ? 3 : 2;
                return GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 146,
                  ),
                  children: [
                    KpiMetricCard(
                      index: 0,
                      title: 'صافي الربح',
                      value: _report!.netProfit,
                      formatter: (v) => AppFormatters.currency(v),
                      icon: Icons.auto_graph_rounded,
                      color: _report!.netProfit >= 0
                          ? AppColors.emerald
                          : AppColors.rose,
                    ),
                    KpiMetricCard(
                      index: 1,
                      title: 'إجمالي الإيرادات',
                      value: _report!.totalRevenue,
                      formatter: (v) => AppFormatters.currency(v),
                      icon: Icons.trending_up_rounded,
                      color: AppColors.cyan,
                      subtitle: '${_report!.subscriptionsCount} اشتراك',
                    ),
                    KpiMetricCard(
                      index: 2,
                      title: 'الربح الإجمالي',
                      value: _report!.grossProfit,
                      formatter: (v) => AppFormatters.currency(v),
                      icon: Icons.stacked_line_chart_rounded,
                      color: AppColors.indigo,
                    ),
                    KpiMetricCard(
                      index: 3,
                      title: 'تكلفة الباقات',
                      value: _report!.packageCosts,
                      formatter: (v) => AppFormatters.currency(v),
                      icon: Icons.inventory_2_rounded,
                      color: AppColors.amber,
                    ),
                    KpiMetricCard(
                      index: 4,
                      title: 'المصاريف التشغيلية',
                      value: _report!.operatingExpenses,
                      formatter: (v) => AppFormatters.currency(v),
                      icon: Icons.receipt_long_rounded,
                      color: AppColors.rose,
                    ),
                    KpiMetricCard(
                      index: 5,
                      title: 'النقد المحصّل',
                      value: _report!.collectedCash,
                      formatter: (v) => AppFormatters.currency(v),
                      icon: Icons.account_balance_wallet_rounded,
                      color: AppColors.emerald,
                      subtitle:
                          'غير مسدد: ${AppFormatters.currency(_report!.unpaidDebt)}',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (ctx, constraints) {
                final barsCard = GlassCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'التوزيع المالي الشهري',
                        style: ctx.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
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
                            label: 'النقد المحصّل',
                            value: _report!.collectedCash,
                            color: AppColors.indigo,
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

                final summaryCard = GlassCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      AnimatedCollectionGauge(
                        paidAmount: _report!.monthSalesPaidAmount,
                        unpaidAmount: _report!.unpaidDebt,
                        size: 120,
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ملخص التحصيل',
                              style: ctx.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            _SummaryLine(
                              label: 'المدفوع من مبيعات الشهر',
                              value: AppFormatters.currency(
                                _report!.monthSalesPaidAmount,
                              ),
                              color: AppColors.emerald,
                            ),
                            const SizedBox(height: 6),
                            _SummaryLine(
                              label: 'الديون غير المسددة',
                              value: AppFormatters.currency(_report!.unpaidDebt),
                              color: AppColors.rose,
                            ),
                            const SizedBox(height: 6),
                            _SummaryLine(
                              label: 'إجمالي النقد المحصّل',
                              value:
                                  AppFormatters.currency(_report!.collectedCash),
                              color: AppColors.cyan,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );

                if (constraints.maxWidth >= 820) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: barsCard),
                      const SizedBox(width: 14),
                      Expanded(flex: 2, child: summaryCard),
                    ],
                  );
                }

                return Column(
                  children: [
                    barsCard,
                    const SizedBox(height: 14),
                    summaryCard,
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCustodyTab(AppController app) {
    if (_custodyLoading) return const ShimmerListPlaceholder();
    if (_custodyError != null) {
      return ErrorStateView(message: _custodyError!, onRetry: _loadCustodies);
    }
    if (_custodies.isEmpty) {
      return const EmptyStateView(
        icon: Icons.handshake_outlined,
        title: 'لا توجد عهد نقدية معلقة',
        subtitle: 'جميع المبالغ المحصّلة لدى الجباة تم تسليمها بالكامل.',
      );
    }

    final totalCash = _custodies.fold<double>(0, (s, c) => s + c.pendingCash);
    final canSettle = app.can(PermissionCode.receiveCollectorHandover);

    return RefreshIndicator(
      onRefresh: _loadCustodies,
      child: ResponsiveCardList(
        itemCount: _custodies.length,
        minCardWidth: 360,
        maxColumns: 3,
        header: GlassCard(
          gradient: AppColors.emeraldGradient,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 32,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'إجمالي العهد المعلقة لدى الجباة',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedCounter(
                      value: totalCash,
                      formatter: (v) => AppFormatters.currency(v),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        footer: SizedBox(height: context.listBottomPadding),
        itemBuilder: (ctx, i) {
          final c = _custodies[i];
          return StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              accentColor: c.pendingCash > 0 ? AppColors.emerald : null,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.emerald.withValues(alpha: 0.16),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.collectorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ctx.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${c.paymentsCount} دفعة نقدية غير مسلّمة',
                          style: ctx.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.currency(c.pendingCash),
                        style: ctx.textTheme.titleMedium?.copyWith(
                          color: AppColors.emerald,
                        ),
                      ),
                      if (canSettle && c.pendingCash > 0) ...[
                        const SizedBox(height: 6),
                        FilledButton.icon(
                          onPressed: () async {
                            final ok = await showSettleCustodySheet(
                              context: context,
                              custody: c,
                            );
                            if (ok) _refreshAll();
                          },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                          ),
                          icon: const Icon(Icons.handshake_rounded, size: 16),
                          label: const Text('استلام'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHandoversTab() {
    if (_handoverLoading) return const ShimmerListPlaceholder();
    if (_handoverError != null) {
      return ErrorStateView(
        message: _handoverError!,
        onRetry: () => _loadHandovers(reset: true),
      );
    }
    if (_handovers.isEmpty) {
      return const EmptyStateView(
        icon: Icons.receipt_long_outlined,
        title: 'لا توجد عمليات تسليم مسجلة',
        subtitle: 'ستظهر هنا جميع عمليات تسليم عهد الجباة فور إتمامها.',
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadHandovers(reset: true),
      child: ResponsiveCardList(
        itemCount: _handovers.length,
        minCardWidth: 360,
        maxColumns: 3,
        footer: PaginationFooter(
          hasMore: _handoverHasMore,
          isLoadingMore: _handoverLoadingMore,
          onLoadMore: () => _loadHandovers(reset: false),
        ),
        itemBuilder: (ctx, i) {
          final h = _handovers[i];
          return StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.handshake_rounded,
                          color: AppColors.cyan,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.collectorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ctx.textTheme.titleMedium,
                            ),
                            Text(
                              'المستلم: ${h.receivedBy}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ctx.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AppFormatters.currency(h.totalAmount),
                        style: ctx.textTheme.titleMedium?.copyWith(
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      InfoMetaChip(
                        icon: Icons.payments_outlined,
                        text: '${h.paymentsCount} دفعة',
                      ),
                      InfoMetaChip(
                        icon: Icons.schedule_rounded,
                        text: AppFormatters.dateTime(h.handoverDate),
                      ),
                    ],
                  ),
                  if (h.notes != null && h.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      h.notes!,
                      style: ctx.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryLine({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.labelSmall,
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.titleSmall?.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
