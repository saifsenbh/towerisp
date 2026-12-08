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

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  ExpenseCategory? _categoryFilter;
  DateTimeRange? _dateRange;

  List<ExpenseModel> _expenses = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchExpenses(reset: true));
  }

  Future<void> _fetchExpenses({required bool reset}) async {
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
      final res = await app.expenseService.getExpenses(
        from: _dateRange?.start,
        to: _dateRange?.end,
        category: _categoryFilter,
        tenantId: app.selectedTenantId,
        page: targetPage,
        pageSize: 30,
      );
      if (!mounted) return;
      setState(() {
        _page = res.page;
        _hasMore = res.hasMore;
        _expenses = reset ? res.items : [..._expenses, ...res.items];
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

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now.add(const Duration(days: 30)),
      initialDateRange: _dateRange,
    );
    if (picked != null && mounted) {
      setState(() => _dateRange = picked);
      _fetchExpenses(reset: true);
    }
  }

  Future<void> _openCreateExpenseSheet() async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    var category = ExpenseCategory.maintenance;
    DateTime expenseDate = DateTime.now();
    int? chosenTenantId = app.selectedTenantId;
    List<TowerModel> towers = [];
    int? selectedTowerId;
    var loadedTowers = false;
    var submitting = false;

    final created = await showAppBottomSheet<bool>(
      context: context,
      title: 'تسجيل مصروف تشغيلي',
      subtitle: 'توثيق مصاريف الطاقة، الصيانة، التزويد أو الرواتب',
      onDispose: () {
        amountCtrl.dispose();
        descCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void fetchTowersFor(int? tenantId) {
            app.towerSectorService.getTowers(tenantId: tenantId).then((list) {
              if (!ctx.mounted) return;
              setSheetState(() {
                towers = list;
                if (!towers.any((t) => t.id == selectedTowerId)) {
                  selectedTowerId = null;
                }
              });
            }).catchError((_) {});
          }

          if (!loadedTowers) {
            loadedTowers = true;
            fetchTowersFor(chosenTenantId);
          }

          return Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SuperAdminTenantField(
                  app: app,
                  selectedTenantId: chosenTenantId,
                  onChanged: (v) {
                    setSheetState(() {
                      chosenTenantId = v;
                      selectedTowerId = null;
                    });
                    fetchTowersFor(v);
                  },
                ),
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'فئة المصروف *',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: ExpenseCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Row(
                            children: [
                              Icon(c.icon, size: 17, color: c.color),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  c.arabicLabel,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'المبلغ *',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    return parsed == null || parsed <= 0
                        ? 'أدخل مبلغاً صحيحاً'
                        : null;
                  },
                ),
                if (towers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    key: ValueKey('tower_${chosenTenantId ?? "all"}_${towers.length}'),
                    initialValue: selectedTowerId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'البرج المرتبط (اختياري)',
                      prefixIcon: Icon(Icons.cell_tower_rounded),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('مصروف عام (كل الشبكة)'),
                      ),
                      ...towers.map(
                        (t) => DropdownMenuItem<int?>(
                          value: t.id,
                          child: Text(t.name),
                        ),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => selectedTowerId = v),
                  ),
                ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: expenseDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 7)),
                    );
                    if (picked != null && ctx.mounted) {
                      setSheetState(() => expenseDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 17),
                  label: Text('التاريخ: ${AppFormatters.date(expenseDate)}'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'الوصف والبيان *',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
                  onPressed: submitting
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          if (app.isSuperAdmin && chosenTenantId == null) {
                            showAppSnackBar(
                              ctx,
                              'يرجى تحديد صاحب البرج (المستأجر) أولاً.',
                              type: SnackType.warning,
                            );
                            return;
                          }
                          setSheetState(() => submitting = true);
                          try {
                            await app.expenseService.createExpense(
                              towerId: selectedTowerId,
                              category: category,
                              amount: double.parse(amountCtrl.text.trim()),
                              expenseDate: expenseDate,
                              description: descCtrl.text.trim(),
                              tenantId: chosenTenantId,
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
                      : const Icon(Icons.save_rounded),
                  label: const Text('حفظ المصروف'),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (created == true && mounted) {
      showAppSnackBar(context, 'تم تسجيل المصروف بنجاح', type: SnackType.success);
      _fetchExpenses(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalAmount = _expenses.fold<double>(0, (s, e) => s + e.amount);
    final hPad = context.horizontalPadding;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: context.fabBottomPadding),
        child: FloatingActionButton.extended(
          onPressed: _openCreateExpenseSheet,
          backgroundColor: AppColors.rose,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('مصروف جديد'),
        ),
      ),
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDateRange,
                      icon: const Icon(Icons.date_range_rounded, size: 18),
                      label: Text(
                        _dateRange == null
                            ? 'تصفية حسب الفترة الزمنية'
                            : '${AppFormatters.date(_dateRange!.start)} ← ${AppFormatters.date(_dateRange!.end)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (_dateRange != null) ...[
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'مسح التاريخ',
                      onPressed: () {
                        setState(() => _dateRange = null);
                        _fetchExpenses(reset: true);
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: hPad),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: const Text('الكل'),
                      selected: _categoryFilter == null,
                      onSelected: (_) {
                        setState(() => _categoryFilter = null);
                        _fetchExpenses(reset: true);
                      },
                    ),
                  ),
                  for (final c in ExpenseCategory.values)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        selected: _categoryFilter == c,
                        avatar: Icon(c.icon, size: 15, color: c.color),
                        label: Text(c.arabicLabel),
                        onSelected: (_) {
                          setState(() => _categoryFilter = c);
                          _fetchExpenses(reset: true);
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
                          onRetry: () => _fetchExpenses(reset: true),
                        )
                      : _expenses.isEmpty
                          ? const EmptyStateView(
                              icon: Icons.receipt_long_outlined,
                              title: 'لا توجد مصاريف مسجلة',
                              subtitle: 'سجّل مصاريفك التشغيلية لحساب صافي الربح بدقة.',
                            )
                          : RefreshIndicator(
                              onRefresh: () => _fetchExpenses(reset: true),
                              child: ResponsiveCardList(
                                itemCount: _expenses.length,
                                minCardWidth: 360,
                                maxColumns: 3,
                                header: GlassCard(
                                  gradient: AppColors.roseGradient,
                                  padding: const EdgeInsets.all(18),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.receipt_long_rounded,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'إجمالي المصاريف المعروضة',
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.85),
                                                fontSize: 12.5,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            AnimatedCounter(
                                              value: totalAmount,
                                              formatter: (v) =>
                                                  AppFormatters.currency(v),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 21,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                footer: PaginationFooter(
                                  hasMore: _hasMore,
                                  isLoadingMore: _loadingMore,
                                  onLoadMore: () =>
                                      _fetchExpenses(reset: false),
                                ),
                                itemBuilder: (ctx, i) {
                                  final item = _expenses[i];
                                  return StaggeredFadeSlide(
                                    index: i,
                                    child: GlassCard(
                                      accentColor: item.category.color,
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: item.category.color
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                                child: Icon(
                                                  item.category.icon,
                                                  color: item.category.color,
                                                  size: 20,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.category.arabicLabel,
                                                      style: ctx
                                                          .textTheme.titleSmall,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      item.description,
                                                      style: ctx
                                                          .textTheme.bodySmall,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Text(
                                                AppFormatters.currency(
                                                  item.amount,
                                                ),
                                                style: ctx.textTheme.titleMedium
                                                    ?.copyWith(
                                                  color: AppColors.rose,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              if (item.towerName.isNotEmpty)
                                                InfoMetaChip(
                                                  icon: Icons.cell_tower_rounded,
                                                  text: item.towerName,
                                                ),
                                              InfoMetaChip(
                                                icon: Icons
                                                    .calendar_today_outlined,
                                                text: AppFormatters.date(
                                                  item.expenseDate,
                                                ),
                                              ),
                                              InfoMetaChip(
                                                icon: Icons
                                                    .person_outline_rounded,
                                                text: item.recordedBy,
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
