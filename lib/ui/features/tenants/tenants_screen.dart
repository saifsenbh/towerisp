import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../core/animations/app_animations.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

class TenantsScreen extends StatefulWidget {
  final VoidCallback onSelectTenantFilter;

  const TenantsScreen({super.key, required this.onSelectTenantFilter});

  @override
  State<TenantsScreen> createState() => _TenantsScreenState();
}

class _TenantsScreenState extends State<TenantsScreen> {
  List<TenantOverview> _tenants = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchTenants(reset: true));
  }

  Future<void> _fetchTenants({required bool reset}) async {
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
      final res = await app.adminTenantsService.getTenants(
        page: targetPage,
        pageSize: 25,
      );
      if (!mounted) return;
      setState(() {
        _page = res.page;
        _hasMore = res.hasMore;
        _tenants = reset ? res.items : [..._tenants, ...res.items];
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

  Future<void> _openCreateTenantSheet() async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final businessCtrl = TextEditingController();
    final ownerCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    DateTime? expiryDate;
    var saving = false;

    final created = await showAppBottomSheet<bool>(
      context: context,
      title: 'إضافة مستأجر (شبكة برج) جديد',
      subtitle: 'إنشاء حساب المالك وإعداد الترخيص',
      onDispose: () {
        businessCtrl.dispose();
        ownerCtrl.dispose();
        phoneCtrl.dispose();
        cityCtrl.dispose();
        userCtrl.dispose();
        passCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: businessCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الشبكة / المشروع *',
                  prefixIcon: Icon(Icons.business_rounded),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                first: TextFormField(
                  controller: ownerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم المالك *',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                second: TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'الهاتف *',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'المدينة (اختياري)',
                  prefixIcon: Icon(Icons.location_city_rounded),
                ),
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                first: TextFormField(
                  controller: userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'يوزر المالك *',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                second: TextFormField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'كلمة المرور *',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (v) => v == null || v.length < 6
                      ? '6 أحرف على الأقل'
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: expiryDate ?? now.add(const Duration(days: 365)),
                    firstDate: now,
                    lastDate: DateTime(now.year + 10),
                  );
                  if (picked != null && ctx.mounted) {
                    setSheetState(() => expiryDate = picked);
                  }
                },
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: Text(
                  expiryDate == null
                      ? 'تاريخ انتهاء الترخيص (اختياري)'
                      : 'انتهاء الترخيص: ${AppFormatters.date(expiryDate)}',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        setSheetState(() => saving = true);
                        try {
                          await app.adminTenantsService.createTenant(
                            businessName: businessCtrl.text.trim(),
                            ownerName: ownerCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            city: cityCtrl.text.trim().isEmpty
                                ? null
                                : cityCtrl.text.trim(),
                            ownerUsername: userCtrl.text.trim(),
                            ownerPassword: passCtrl.text,
                            licenseExpiryDate: expiryDate,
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
                    : const Icon(Icons.add_business_rounded),
                label: const Text('إنشاء المستأجر'),
              ),
            ],
          ),
        ),
      ),
    );

    if (created == true && mounted) {
      showAppSnackBar(
        context,
        'تم إنشاء المستأجر بنجاح',
        type: SnackType.success,
      );
      AppScope.of(context).loadTenantsIfNeeded(force: true);
      _fetchTenants(reset: true);
    }
  }

  Future<void> _openUpdateStatusSheet(TenantOverview t) async {
    final app = AppScope.of(context);
    var isActive = t.isActive;
    DateTime? expiry = t.licenseExpiryDate;
    var saving = false;

    final updated = await showAppBottomSheet<bool>(
      context: context,
      title: 'حالة وترخيص المستأجر',
      subtitle: t.businessName,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('حساب المستأجر نشط'),
              subtitle: const Text('إيقاف الحساب يمنع تسجيل دخول جميع موظفيه'),
              value: isActive,
              onChanged: (v) => setSheetState(() => isActive = v),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: ctx,
                  initialDate: expiry ?? now.add(const Duration(days: 180)),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(now.year + 10),
                );
                if (picked != null && ctx.mounted) {
                  setSheetState(() => expiry = picked);
                }
              },
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text(
                expiry == null
                    ? 'تحديد تاريخ انتهاء الترخيص'
                    : 'تاريخ الانتهاء: ${AppFormatters.date(expiry)}',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setSheetState(() => saving = true);
                      try {
                        await app.adminTenantsService.updateStatus(
                          tenantId: t.id,
                          isActive: isActive,
                          licenseExpiryDate: expiry,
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
                  : const Text('حفظ التعديلات'),
            ),
          ],
        ),
      ),
    );

    if (updated == true && mounted) {
      showAppSnackBar(
        context,
        'تم تحديث حالة المستأجر',
        type: SnackType.success,
      );
      _fetchTenants(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: context.fabBottomPadding),
        child: FloatingActionButton.extended(
          onPressed: _openCreateTenantSheet,
          backgroundColor: AppColors.violet,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_business_rounded),
          label: const Text('مستأجر جديد'),
        ),
      ),
      body: ResponsiveContent(
        child: _loading
            ? const ShimmerListPlaceholder()
            : _error != null
                ? ErrorStateView(
                    message: _error!,
                    onRetry: () => _fetchTenants(reset: true),
                  )
                : _tenants.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.business_outlined,
                        title: 'لا يوجد مستأجرون مسجلون',
                        subtitle: 'أضف أول شبكة/مستأجر لإدارتها عبر المنصة.',
                      )
                    : RefreshIndicator(
                        onRefresh: () => _fetchTenants(reset: true),
                        child: ResponsiveCardList(
                          itemCount: _tenants.length,
                          minCardWidth: 380,
                          maxColumns: 3,
                          footer: PaginationFooter(
                            hasMore: _hasMore,
                            isLoadingMore: _loadingMore,
                            onLoadMore: () => _fetchTenants(reset: false),
                          ),
                          itemBuilder: (ctx, i) {
                            final t = _tenants[i];
                            final isSelected = app.selectedTenantId == t.id;
                            return StaggeredFadeSlide(
                              index: i,
                              child: GlassCard(
                                accentColor: isSelected
                                    ? AppColors.violet
                                    : t.isActive
                                        ? AppColors.emerald
                                        : AppColors.rose,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(11),
                                          decoration: BoxDecoration(
                                            color: AppColors.violet
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: const Icon(
                                            Icons.business_rounded,
                                            color: AppColors.violet,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                t.businessName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: ctx.textTheme.titleMedium,
                                              ),
                                              Text(
                                                '${t.ownerName} • ${t.phone}${t.city != null ? ' • ${t.city}' : ''}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: ctx.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        StatusPill(
                                          label: t.isActive ? 'نشط' : 'موقوف',
                                          color: t.isActive
                                              ? AppColors.emerald
                                              : AppColors.rose,
                                          pulse: t.isActive,
                                          compact: true,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        InfoMetaChip(
                                          icon: Icons.cell_tower_rounded,
                                          text: '${t.towersCount} برج',
                                        ),
                                        InfoMetaChip(
                                          icon: Icons.people_outline_rounded,
                                          text:
                                              '${t.activeSubscribers} / ${t.subscribersCount} مشترك نشط',
                                          color: AppColors.cyan,
                                        ),
                                        InfoMetaChip(
                                          icon: Icons
                                              .account_balance_wallet_outlined,
                                          text:
                                              'ديون: ${AppFormatters.currency(t.totalPendingDebt)}',
                                          color: t.totalPendingDebt > 0
                                              ? AppColors.rose
                                              : AppColors.emerald,
                                        ),
                                        if (t.licenseExpiryDate != null)
                                          InfoMetaChip(
                                            icon: Icons.verified_outlined,
                                            text:
                                                'الترخيص: ${AppFormatters.date(t.licenseExpiryDate)}',
                                            color: AppColors.amber,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: FilledButton.icon(
                                            onPressed: () {
                                              app.setSelectedTenant(
                                                t.id,
                                                t.businessName,
                                              );
                                              widget.onSelectTenantFilter();
                                            },
                                            style: FilledButton.styleFrom(
                                              backgroundColor: AppColors.violet,
                                            ),
                                            icon: const Icon(
                                              Icons.visibility_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('معاينة البيانات'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: () =>
                                                _openUpdateStatusSheet(t),
                                            icon: const Icon(
                                              Icons.settings_outlined,
                                              size: 16,
                                            ),
                                            label: const Text('الحالة والترخيص'),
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
    );
  }
}
