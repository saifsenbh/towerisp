import 'dart:async';
import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/enums.dart';
import '../../core/animations/app_animations.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../billing/billing_sheets.dart';

class SubscribersScreen extends StatefulWidget {
  const SubscribersScreen({super.key});

  @override
  State<SubscribersScreen> createState() => _SubscribersScreenState();
}

class _SubscribersScreenState extends State<SubscribersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  // All Subscribers tab state
  SubscriberStatus? _statusFilter;
  List<SubscriberModel> _subscribers = [];
  int _total = 0;
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  // Expiring tab state
  int _withinDays = 2;
  List<ExpiringSubscriberModel> _expiring = [];
  int _expiringPage = 1;
  bool _expiringHasMore = false;
  bool _expiringLoading = true;
  bool _expiringLoadingMore = false;
  String? _expiringError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchSubscribers(reset: true);
      _fetchExpiring(reset: true);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchSubscribers({required bool reset}) async {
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
      final res = await app.subscriberService.getSubscribers(
        search: _searchCtrl.text.trim(),
        status: _statusFilter,
        tenantId: app.selectedTenantId,
        page: targetPage,
        pageSize: 25,
      );
      if (!mounted) return;
      setState(() {
        _page = res.page;
        _total = res.total;
        _hasMore = res.hasMore;
        if (reset) {
          _subscribers = res.items;
        } else {
          _subscribers = [..._subscribers, ...res.items];
        }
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

  Future<void> _fetchExpiring({required bool reset}) async {
    if (!mounted) return;
    final app = AppScope.of(context);
    final targetPage = reset ? 1 : _expiringPage + 1;

    setState(() {
      if (reset) {
        _expiringLoading = true;
        _expiringError = null;
      } else {
        _expiringLoadingMore = true;
      }
    });

    try {
      final res = await app.subscriberService.getExpiringSubscribers(
        withinDays: _withinDays,
        tenantId: app.selectedTenantId,
        page: targetPage,
        pageSize: 30,
      );
      if (!mounted) return;
      setState(() {
        _expiringPage = res.page;
        _expiringHasMore = res.hasMore;
        if (reset) {
          _expiring = res.items;
        } else {
          _expiring = [..._expiring, ...res.items];
        }
        _expiringLoading = false;
        _expiringLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _expiringError = AppFormatters.errorMessage(e);
        _expiringLoading = false;
        _expiringLoadingMore = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 380), () {
      _fetchSubscribers(reset: true);
    });
  }

  Future<void> _openCreateSubscriberSheet() async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final deviceCtrl = TextEditingController();
    final macCtrl = TextEditingController();
    final ipCtrl = TextEditingController();
    final creditCtrl = TextEditingController();

    List<({int id, String label})> sectors = [];
    int? selectedSectorId;
    var loadingSectors = true;
    String? sectorError;
    var submitting = false;

    final created = await showAppBottomSheet<bool>(
      context: context,
      title: 'إضافة مشترك جديد',
      subtitle: 'ربط المشترك بالسكتر وتحديد بيانات الاتصال والجهاز',
      onDispose: () {
        nameCtrl.dispose();
        userCtrl.dispose();
        phoneCtrl.dispose();
        addressCtrl.dispose();
        deviceCtrl.dispose();
        macCtrl.dispose();
        ipCtrl.dispose();
        creditCtrl.dispose();
      },
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            if (loadingSectors && sectorError == null && sectors.isEmpty) {
              app.towerSectorService
                  .getTowers(tenantId: app.selectedTenantId)
                  .then((towers) {
                final list = <({int id, String label})>[];
                for (final t in towers) {
                  for (final s in t.sectors) {
                    list.add((id: s.id, label: '${t.name} — ${s.name}'));
                  }
                }
                if (!ctx.mounted) return;
                setSheetState(() {
                  sectors = list;
                  selectedSectorId = list.isNotEmpty ? list.first.id : null;
                  loadingSectors = false;
                });
              }).catchError((Object e) {
                if (!ctx.mounted) return;
                setSheetState(() {
                  sectorError = AppFormatters.errorMessage(e);
                  loadingSectors = false;
                });
              });
            }

            if (loadingSectors) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (sectorError != null) {
              return ErrorStateView(
                message: sectorError!,
                onRetry: () => setSheetState(() {
                  sectorError = null;
                  loadingSectors = true;
                }),
              );
            }
            if (sectors.isEmpty) {
              return const EmptyStateView(
                icon: Icons.cell_tower_rounded,
                title: 'لا توجد سكترات متاحة',
                subtitle: 'يرجى إنشاء برج وسكتر واحد على الأقل أولاً.',
              );
            }

            return Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                        labelText: 'اليوزر (PPPoE) *',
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
                  DropdownButtonFormField<int>(
                    initialValue: selectedSectorId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'البرج / السكتر *',
                      prefixIcon: Icon(Icons.settings_input_antenna_rounded),
                    ),
                    items: sectors
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.label, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setSheetState(() => selectedSectorId = v),
                    validator: (v) => v == null ? 'اختر السكتر' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'العنوان (اختياري)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ResponsiveFormRow(
                    first: TextFormField(
                      controller: deviceCtrl,
                      decoration: const InputDecoration(
                        labelText: 'نوع الجهاز (اختياري)',
                        prefixIcon: Icon(Icons.router_outlined),
                      ),
                    ),
                    second: TextFormField(
                      controller: creditCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'سقف الدين',
                        prefixIcon: Icon(Icons.credit_score_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ResponsiveFormRow(
                    first: TextFormField(
                      controller: macCtrl,
                      decoration: const InputDecoration(
                        labelText: 'MAC Address',
                        prefixIcon: Icon(Icons.memory_rounded),
                      ),
                    ),
                    second: TextFormField(
                      controller: ipCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Static IP',
                        prefixIcon: Icon(Icons.lan_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            setSheetState(() => submitting = true);
                            try {
                              await app.subscriberService.createSubscriber(
                                fullName: nameCtrl.text.trim(),
                                username: userCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                sectorId: selectedSectorId!,
                                address: addressCtrl.text.trim().isEmpty
                                    ? null
                                    : addressCtrl.text.trim(),
                                deviceType: deviceCtrl.text.trim().isEmpty
                                    ? null
                                    : deviceCtrl.text.trim(),
                                macAddress: macCtrl.text.trim().isEmpty
                                    ? null
                                    : macCtrl.text.trim(),
                                staticIp: ipCtrl.text.trim().isEmpty
                                    ? null
                                    : ipCtrl.text.trim(),
                                creditLimit: double.tryParse(
                                  creditCtrl.text.trim(),
                                ),
                              );
                              if (!ctx.mounted) return;
                              Navigator.of(sheetCtx).pop(true);
                            } catch (e) {
                              if (!ctx.mounted) return;
                              setSheetState(() => submitting = false);
                              showAppSnackBar(
                                ctx,
                                AppFormatters.errorMessage(e),
                                type: SnackType.error,
                              );
                            }
                          },
                    icon: submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('حفظ المشترك'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (created == true && mounted) {
      showAppSnackBar(
        context,
        'تمت إضافة المشترك بنجاح',
        type: SnackType.success,
      );
      _fetchSubscribers(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final canAdd = app.isSuperAdmin ||
        app.isTowerOwner ||
        app.can(PermissionCode.activateSubscription);

    final hPad = context.horizontalPadding;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: canAdd
          ? Padding(
              padding: EdgeInsets.only(bottom: context.fabBottomPadding),
              child: FloatingActionButton.extended(
                onPressed: _openCreateSubscriberSheet,
                backgroundColor: AppColors.cyan,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('مشترك جديد'),
              ),
            )
          : null,
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 10),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.borderColor),
                ),
                child: TabBar(
                  controller: _tabController,
                  tabs: [
                    Tab(text: 'كل المشتركين ($_total)'),
                    Tab(text: 'قاربت على الانتهاء (${_expiring.length})'),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAllSubscribersTab(app),
                  _buildExpiringTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllSubscribersTab(AppController app) {
    final hPad = context.horizontalPadding;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 8),
          child: AppSearchBar(
            controller: _searchCtrl,
            hint: 'ابحث بالاسم، اليوزر، أو رقم الهاتف...',
            onChanged: _onSearchChanged,
            onClear: () => _fetchSubscribers(reset: true),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad),
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: const Text('الكل'),
                  selected: _statusFilter == null,
                  onSelected: (_) {
                    setState(() => _statusFilter = null);
                    _fetchSubscribers(reset: true);
                  },
                ),
              ),
              for (final st in SubscriberStatus.values)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    selected: _statusFilter == st,
                    avatar: Icon(st.icon, size: 15, color: st.color),
                    label: Text(st.arabicLabel),
                    onSelected: (_) {
                      setState(() => _statusFilter = st);
                      _fetchSubscribers(reset: true);
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const ShimmerListPlaceholder()
              : _error != null
                  ? ErrorStateView(
                      message: _error!,
                      onRetry: () => _fetchSubscribers(reset: true),
                    )
                  : _subscribers.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.people_outline_rounded,
                          title: 'لا يوجد مشتركين مطابقين',
                          subtitle: 'جرّب تغيير البحث أو إضافة مشترك جديد.',
                        )
                      : RefreshIndicator(
                          onRefresh: () => _fetchSubscribers(reset: true),
                          child: ResponsiveCardList(
                            itemCount: _subscribers.length,
                            minCardWidth: 360,
                            maxColumns: 3,
                            footer: PaginationFooter(
                              hasMore: _hasMore,
                              isLoadingMore: _loadingMore,
                              onLoadMore: () => _fetchSubscribers(reset: false),
                            ),
                            itemBuilder: (ctx, i) => StaggeredFadeSlide(
                              index: i,
                              child: _SubscriberCard(
                                subscriber: _subscribers[i],
                                canActivate:
                                    app.can(PermissionCode.activateSubscription),
                                canCollect:
                                    app.can(PermissionCode.collectPayment),
                                onChanged: () {
                                  _fetchSubscribers(reset: true);
                                  _fetchExpiring(reset: true);
                                },
                              ),
                            ),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildExpiringTab() {
    const dayOptions = [1, 2, 3, 5, 7];
    final hPad = context.horizontalPadding;
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
            children: [
              for (final d in dayOptions)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    selected: _withinDays == d,
                    label: Text(d == 1 ? 'خلال يوم' : 'خلال $d أيام'),
                    onSelected: (_) {
                      setState(() => _withinDays = d);
                      _fetchExpiring(reset: true);
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _expiringLoading
              ? const ShimmerListPlaceholder()
              : _expiringError != null
                  ? ErrorStateView(
                      message: _expiringError!,
                      onRetry: () => _fetchExpiring(reset: true),
                    )
                  : _expiring.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.verified_rounded,
                          title: 'لا توجد اشتراكات على وشك الانتهاء',
                          subtitle: 'جميع الاشتراكات في النطاق الزمني المحدد مستقرة.',
                        )
                      : RefreshIndicator(
                          onRefresh: () => _fetchExpiring(reset: true),
                          child: ResponsiveCardList(
                            itemCount: _expiring.length,
                            minCardWidth: 350,
                            maxColumns: 3,
                            footer: PaginationFooter(
                              hasMore: _expiringHasMore,
                              isLoadingMore: _expiringLoadingMore,
                              onLoadMore: () => _fetchExpiring(reset: false),
                            ),
                            itemBuilder: (ctx, i) {
                              final item = _expiring[i];
                              return StaggeredFadeSlide(
                                index: i,
                                child: GlassCard(
                                  accentColor: AppColors.amber,
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.fullName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: ctx.textTheme.titleMedium,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusPill(
                                            label: AppFormatters.daysRemaining(
                                              item.endDate,
                                            ),
                                            color: AppColors.amber,
                                            pulse: true,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          InfoMetaChip(
                                            icon: Icons.inventory_2_outlined,
                                            text: item.packageName,
                                          ),
                                          InfoMetaChip(
                                            icon: Icons.phone_outlined,
                                            text: item.phone,
                                          ),
                                          InfoMetaChip(
                                            icon: Icons.event_outlined,
                                            text:
                                                'ينتهي ${AppFormatters.date(item.endDate)}',
                                          ),
                                          if (item.remainingAmount > 0)
                                            InfoMetaChip(
                                              icon: Icons.warning_amber_rounded,
                                              text:
                                                  'متبقي ${AppFormatters.currency(item.remainingAmount)}',
                                              color: AppColors.rose,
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
    );
  }
}

class _SubscriberCard extends StatelessWidget {
  final SubscriberModel subscriber;
  final bool canActivate;
  final bool canCollect;
  final VoidCallback onChanged;

  const _SubscriberCard({
    required this.subscriber,
    required this.canActivate,
    required this.canCollect,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasDebt = subscriber.totalDebt > 0;
    return GlassCard(
      accentColor: hasDebt ? AppColors.rose : subscriber.status.color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor:
                    subscriber.status.color.withValues(alpha: 0.16),
                child: Icon(
                  subscriber.status.icon,
                  color: subscriber.status.color,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            subscriber.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleMedium,
                          ),
                        ),
                        if (subscriber.tag != SubscriberTag.normal) ...[
                          const SizedBox(width: 6),
                          StatusPill(
                            label: subscriber.tag.arabicLabel,
                            color: subscriber.tag.color,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${subscriber.username} • ${subscriber.phone}',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: subscriber.status.arabicLabel,
                color: subscriber.status.color,
                pulse: subscriber.status == SubscriberStatus.active,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (subscriber.sectorName.isNotEmpty)
                InfoMetaChip(
                  icon: Icons.cell_tower_rounded,
                  text: subscriber.sectorName,
                ),
              InfoMetaChip(
                icon: hasDebt
                    ? Icons.account_balance_wallet_outlined
                    : Icons.check_circle_outline_rounded,
                text: hasDebt
                    ? 'الدين: ${AppFormatters.currency(subscriber.totalDebt)}'
                    : 'الرصيد مسدد',
                color: hasDebt ? AppColors.rose : AppColors.emerald,
              ),
              if (subscriber.creditLimit > 0)
                InfoMetaChip(
                  icon: Icons.credit_score_rounded,
                  text: 'سقف: ${AppFormatters.currency(subscriber.creditLimit)}',
                ),
              if (subscriber.promiseToPayDate != null)
                InfoMetaChip(
                  icon: Icons.event_note_rounded,
                  text:
                      'وعد سداد: ${AppFormatters.date(subscriber.promiseToPayDate)}',
                  color: AppColors.amber,
                ),
            ],
          ),
          if (canActivate || canCollect) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (canActivate)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final ok = await showActivateSubscriptionSheet(
                          context: context,
                          preselectedSubscriber: subscriber,
                        );
                        if (ok) onChanged();
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.bolt_rounded, size: 17),
                      label: const Text('تفعيل اشتراك'),
                    ),
                  ),
                if (canActivate && canCollect) const SizedBox(width: 10),
                if (canCollect)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final ok = await showRecordPaymentSheet(
                          context: context,
                          preselectedSubscriber: subscriber,
                        );
                        if (ok) onChanged();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        foregroundColor: AppColors.emerald,
                        side: BorderSide(
                          color: AppColors.emerald.withValues(alpha: 0.45),
                        ),
                      ),
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: const Text('تحصيل دفعة'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
