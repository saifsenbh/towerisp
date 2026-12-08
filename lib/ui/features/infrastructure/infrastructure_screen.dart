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

class InfrastructureScreen extends StatefulWidget {
  const InfrastructureScreen({super.key});

  @override
  State<InfrastructureScreen> createState() => _InfrastructureScreenState();
}

class _InfrastructureScreenState extends State<InfrastructureScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  List<TowerModel> _towers = [];
  bool _towersLoading = true;
  String? _towersError;

  List<PackageModel> _packages = [];
  bool _packagesLoading = true;
  String? _packagesError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTowers();
      _loadPackages();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTowers() async {
    if (!mounted) return;
    final app = AppScope.of(context);
    setState(() {
      _towersLoading = true;
      _towersError = null;
    });
    try {
      final list = await app.towerSectorService.getTowers(
        tenantId: app.selectedTenantId,
      );
      if (!mounted) return;
      setState(() {
        _towers = list;
        _towersLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _towersError = AppFormatters.errorMessage(e);
        _towersLoading = false;
      });
    }
  }

  Future<void> _loadPackages() async {
    if (!mounted) return;
    final app = AppScope.of(context);
    setState(() {
      _packagesLoading = true;
      _packagesError = null;
    });
    try {
      final list = await app.packageService.getPackages(
        includeInactive: true,
        tenantId: app.selectedTenantId,
      );
      if (!mounted) return;
      setState(() {
        _packages = list;
        _packagesLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _packagesError = AppFormatters.errorMessage(e);
        _packagesLoading = false;
      });
    }
  }

  Future<void> _openTowerSheet({TowerModel? existing}) async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    int? chosenTenantId = app.selectedTenantId;
    var saving = false;

    final saved = await showAppBottomSheet<bool>(
      context: context,
      title: existing == null ? 'إضافة برج جديد' : 'تعديل البرج',
      onDispose: () {
        nameCtrl.dispose();
        locCtrl.dispose();
        notesCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (existing == null)
                SuperAdminTenantField(
                  app: app,
                  selectedTenantId: chosenTenantId,
                  onChanged: (v) => setSheetState(() => chosenTenantId = v),
                ),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم البرج *',
                  prefixIcon: Icon(Icons.cell_tower_rounded),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: locCtrl,
                decoration: const InputDecoration(
                  labelText: 'الموقع (اختياري)',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات (اختياري)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        if (existing == null &&
                            app.isSuperAdmin &&
                            chosenTenantId == null) {
                          showAppSnackBar(
                            ctx,
                            'يرجى تحديد صاحب البرج (المستأجر) أولاً.',
                            type: SnackType.warning,
                          );
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          if (existing == null) {
                            await app.towerSectorService.createTower(
                              name: nameCtrl.text.trim(),
                              location: locCtrl.text.trim().isEmpty
                                  ? null
                                  : locCtrl.text.trim(),
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                              tenantId: chosenTenantId,
                            );
                          } else {
                            await app.towerSectorService.updateTower(
                              id: existing.id,
                              name: nameCtrl.text.trim(),
                              location: locCtrl.text.trim().isEmpty
                                  ? null
                                  : locCtrl.text.trim(),
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                            );
                          }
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
                    : Text(existing == null ? 'حفظ البرج' : 'تحديث البرج'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      showAppSnackBar(
        context,
        existing == null ? 'تمت إضافة البرج' : 'تم تحديث بيانات البرج',
        type: SnackType.success,
      );
      _loadTowers();
    }
  }

  Future<void> _openSectorSheet({
    required TowerModel tower,
    SectorModel? existing,
  }) async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final ipCtrl = TextEditingController(text: existing?.ipAddress ?? '');
    final freqCtrl = TextEditingController(text: existing?.frequency ?? '');
    var saving = false;

    final saved = await showAppBottomSheet<bool>(
      context: context,
      title: existing == null ? 'إضافة سكتر جديد' : 'تعديل السكتر',
      subtitle: 'البرج: ${tower.name}',
      onDispose: () {
        nameCtrl.dispose();
        ipCtrl.dispose();
        freqCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم السكتر *',
                  prefixIcon: Icon(Icons.settings_input_antenna_rounded),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                first: TextFormField(
                  controller: ipCtrl,
                  decoration: const InputDecoration(
                    labelText: 'IP Address',
                    prefixIcon: Icon(Icons.lan_outlined),
                  ),
                ),
                second: TextFormField(
                  controller: freqCtrl,
                  decoration: const InputDecoration(
                    labelText: 'التردد',
                    prefixIcon: Icon(Icons.waves_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        setSheetState(() => saving = true);
                        try {
                          if (existing == null) {
                            await app.towerSectorService.createSector(
                              towerId: tower.id,
                              name: nameCtrl.text.trim(),
                              ipAddress: ipCtrl.text.trim().isEmpty
                                  ? null
                                  : ipCtrl.text.trim(),
                              frequency: freqCtrl.text.trim().isEmpty
                                  ? null
                                  : freqCtrl.text.trim(),
                            );
                          } else {
                            await app.towerSectorService.updateSector(
                              sectorId: existing.id,
                              name: nameCtrl.text.trim(),
                              ipAddress: ipCtrl.text.trim().isEmpty
                                  ? null
                                  : ipCtrl.text.trim(),
                              frequency: freqCtrl.text.trim().isEmpty
                                  ? null
                                  : freqCtrl.text.trim(),
                            );
                          }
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
                    : Text(existing == null ? 'حفظ السكتر' : 'تحديث السكتر'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      showAppSnackBar(
        context,
        existing == null ? 'تمت إضافة السكتر' : 'تم تحديث السكتر',
        type: SnackType.success,
      );
      _loadTowers();
    }
  }

  Future<void> _confirmDeleteTower(TowerModel tower) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف البرج'),
        content: Text('هل تريد حذف البرج "${tower.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AppScope.of(context).towerSectorService.deleteTower(tower.id);
      if (!mounted) return;
      showAppSnackBar(context, 'تم حذف البرج', type: SnackType.success);
      _loadTowers();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  Future<void> _confirmDeleteSector(SectorModel sector) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف السكتر'),
        content: Text('هل تريد حذف السكتر "${sector.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AppScope.of(context).towerSectorService.deleteSector(sector.id);
      if (!mounted) return;
      showAppSnackBar(context, 'تم حذف السكتر', type: SnackType.success);
      _loadTowers();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  Future<void> _openPackageSheet({PackageModel? existing}) async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final costCtrl = TextEditingController(
      text: existing?.costPrice?.toStringAsFixed(0) ?? '',
    );
    final sellCtrl = TextEditingController(
      text: existing?.sellingPrice.toStringAsFixed(0) ?? '',
    );
    final daysCtrl = TextEditingController(
      text: existing?.durationDays.toString() ?? '30',
    );
    final speedCtrl = TextEditingController(
      text: existing?.speedMbps?.toString() ?? '',
    );
    int? chosenTenantId = app.selectedTenantId;
    var saving = false;

    final saved = await showAppBottomSheet<bool>(
      context: context,
      title: existing == null ? 'إضافة باقة جديدة' : 'تعديل الباقة',
      onDispose: () {
        nameCtrl.dispose();
        costCtrl.dispose();
        sellCtrl.dispose();
        daysCtrl.dispose();
        speedCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (existing == null)
                SuperAdminTenantField(
                  app: app,
                  selectedTenantId: chosenTenantId,
                  onChanged: (v) => setSheetState(() => chosenTenantId = v),
                ),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الباقة *',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                first: TextFormField(
                  controller: costCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'سعر التكلفة *',
                    prefixIcon: Icon(Icons.price_change_outlined),
                  ),
                  validator: (v) =>
                      double.tryParse(v?.trim() ?? '') == null
                          ? 'غير صالح'
                          : null,
                ),
                second: TextFormField(
                  controller: sellCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'سعر البيع *',
                    prefixIcon: Icon(Icons.sell_outlined),
                  ),
                  validator: (v) =>
                      double.tryParse(v?.trim() ?? '') == null
                          ? 'غير صالح'
                          : null,
                ),
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                first: TextFormField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'المدة (بالأيام) *',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  validator: (v) {
                    final d = int.tryParse(v?.trim() ?? '');
                    return d == null || d <= 0 ? 'غير صالح' : null;
                  },
                ),
                second: TextFormField(
                  controller: speedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'السرعة (Mbps)',
                    prefixIcon: Icon(Icons.speed_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) return;
                        if (existing == null &&
                            app.isSuperAdmin &&
                            chosenTenantId == null) {
                          showAppSnackBar(
                            ctx,
                            'يرجى تحديد صاحب البرج (المستأجر) أولاً.',
                            type: SnackType.warning,
                          );
                          return;
                        }
                        setSheetState(() => saving = true);
                        try {
                          final cost = double.parse(costCtrl.text.trim());
                          final sell = double.parse(sellCtrl.text.trim());
                          final days = int.parse(daysCtrl.text.trim());
                          final speed = int.tryParse(speedCtrl.text.trim());
                          if (existing == null) {
                            await app.packageService.createPackage(
                              name: nameCtrl.text.trim(),
                              costPrice: cost,
                              sellingPrice: sell,
                              durationDays: days,
                              speedMbps: speed,
                              tenantId: chosenTenantId,
                            );
                          } else {
                            await app.packageService.updatePackage(
                              id: existing.id,
                              name: nameCtrl.text.trim(),
                              costPrice: cost,
                              sellingPrice: sell,
                              durationDays: days,
                              speedMbps: speed,
                            );
                          }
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
                    : Text(existing == null ? 'حفظ الباقة' : 'تحديث الباقة'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      showAppSnackBar(
        context,
        existing == null ? 'تمت إضافة الباقة' : 'تم تحديث الباقة',
        type: SnackType.success,
      );
      _loadPackages();
    }
  }

  Future<void> _togglePackageStatus(PackageModel pkg, bool active) async {
    try {
      await AppScope.of(context)
          .packageService
          .toggleStatus(id: pkg.id, isActive: active);
      if (!mounted) return;
      _loadPackages();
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
    final app = AppScope.of(context);
    final isTowersTab = _tabController.index == 0;
    final canManageTowers = app.can(PermissionCode.manageTowersAndSectors);
    final canManagePackages = app.can(PermissionCode.managePackages);

    final showFab =
        (isTowersTab && canManageTowers) || (!isTowersTab && canManagePackages);

    final hPad = context.horizontalPadding;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: showFab
          ? Padding(
              padding: EdgeInsets.only(bottom: context.fabBottomPadding),
              child: FloatingActionButton.extended(
                onPressed: isTowersTab
                    ? () => _openTowerSheet()
                    : () => _openPackageSheet(),
                backgroundColor: isTowersTab ? AppColors.violet : AppColors.cyan,
                foregroundColor: Colors.white,
                icon: Icon(
                  isTowersTab
                      ? Icons.add_location_alt_rounded
                      : Icons.add_box_rounded,
                ),
                label: Text(isTowersTab ? 'برج جديد' : 'باقة جديدة'),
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
                    Tab(text: 'الأبراج والسكترات (${_towers.length})'),
                    Tab(text: 'الباقات (${_packages.length})'),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTowersTab(canManageTowers),
                  _buildPackagesTab(canManagePackages),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTowersTab(bool canManage) {
    if (_towersLoading) return const ShimmerListPlaceholder();
    if (_towersError != null) {
      return ErrorStateView(message: _towersError!, onRetry: _loadTowers);
    }
    if (_towers.isEmpty) {
      return const EmptyStateView(
        icon: Icons.cell_tower_rounded,
        title: 'لا توجد أبراج مسجلة',
        subtitle: 'أضف أول برج وسكتراته للبدء بتوزيع المشتركين.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTowers,
      child: ResponsiveCardList(
        itemCount: _towers.length,
        minCardWidth: 440,
        maxColumns: 2,
        spacing: 14,
        footer: SizedBox(height: context.listBottomPadding),
        itemBuilder: (ctx, i) {
          final t = _towers[i];
          final totalSubs =
              t.sectors.fold<int>(0, (s, sec) => s + sec.subscribersCount);
          return StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              accentColor: AppColors.violet,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.violet.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.cell_tower_rounded,
                          color: AppColors.violet,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.name, style: ctx.textTheme.titleMedium),
                            if (t.location != null && t.location!.isNotEmpty)
                              Text(t.location!, style: ctx.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      StatusPill(
                        label: '$totalSubs مشترك',
                        color: AppColors.cyan,
                        compact: true,
                      ),
                      if (canManage)
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'sector') _openSectorSheet(tower: t);
                            if (v == 'edit') _openTowerSheet(existing: t);
                            if (v == 'delete') _confirmDeleteTower(t);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'sector',
                              child: Text('إضافة سكتر'),
                            ),
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('تعديل البرج'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'حذف البرج',
                                style: TextStyle(color: AppColors.rose),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  if (t.notes != null && t.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(t.notes!, style: ctx.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'السكترات (${t.sectors.length})',
                        style: ctx.textTheme.labelLarge?.copyWith(fontSize: 12.5),
                      ),
                      const Spacer(),
                      if (canManage)
                        TextButton.icon(
                          onPressed: () => _openSectorSheet(tower: t),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('سكتر'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
                  if (t.sectors.isEmpty)
                    Text(
                      'لا توجد سكترات مضافة لهذا البرج بعد.',
                      style: ctx.textTheme.bodySmall,
                    )
                  else
                    Column(
                      children: t.sectors
                          .map(
                            (sec) => Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: ctx.cardElevatedBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: ctx.borderColor),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.settings_input_antenna_rounded,
                                    size: 18,
                                    color: AppColors.cyan,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sec.name,
                                          style: ctx.textTheme.titleSmall,
                                        ),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            if (sec.ipAddress != null &&
                                                sec.ipAddress!.isNotEmpty)
                                              Text(
                                                'IP: ${sec.ipAddress}',
                                                style: ctx.textTheme.labelSmall,
                                              ),
                                            if (sec.frequency != null &&
                                                sec.frequency!.isNotEmpty)
                                              Text(
                                                'تردد: ${sec.frequency}',
                                                style: ctx.textTheme.labelSmall,
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusPill(
                                    label: '${sec.subscribersCount}',
                                    icon: Icons.people_outline_rounded,
                                    color: AppColors.emerald,
                                    compact: true,
                                  ),
                                  if (canManage) ...[
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _openSectorSheet(
                                        tower: t,
                                        existing: sec,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _confirmDeleteSector(sec),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.rose,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPackagesTab(bool canManage) {
    if (_packagesLoading) return const ShimmerListPlaceholder();
    if (_packagesError != null) {
      return ErrorStateView(message: _packagesError!, onRetry: _loadPackages);
    }
    if (_packages.isEmpty) {
      return const EmptyStateView(
        icon: Icons.inventory_2_outlined,
        title: 'لا توجد باقات مسجلة',
        subtitle: 'أنشئ باقات الإنترنت مع أسعار البيع والمدة لتفعيل الاشتراكات.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPackages,
      child: ResponsiveCardList(
        itemCount: _packages.length,
        minCardWidth: 340,
        maxColumns: 3,
        footer: SizedBox(height: context.listBottomPadding),
        itemBuilder: (ctx, i) {
          final p = _packages[i];
          return StaggeredFadeSlide(
            index: i,
            child: GlassCard(
              accentColor: p.isActive ? AppColors.cyan : null,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: (p.isActive ? AppColors.cyan : Colors.grey)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.wifi_tethering_rounded,
                          color: p.isActive ? AppColors.cyan : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: ctx.textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${p.durationDays} يوم${p.speedMbps != null ? ' • سرعة ${p.speedMbps} Mbps' : ''}',
                              style: ctx.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (canManage)
                        Switch(
                          value: p.isActive,
                          onChanged: (val) => _togglePackageStatus(p, val),
                        )
                      else
                        StatusPill(
                          label: p.isActive ? 'فعالة' : 'متوقفة',
                          color: p.isActive ? AppColors.emerald : Colors.grey,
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
                        icon: Icons.sell_outlined,
                        text: 'البيع: ${AppFormatters.currency(p.sellingPrice)}',
                        color: AppColors.cyan,
                      ),
                      if (p.costPrice != null)
                        InfoMetaChip(
                          icon: Icons.price_change_outlined,
                          text: 'التكلفة: ${AppFormatters.currency(p.costPrice!)}',
                          color: AppColors.amber,
                        ),
                      if (p.profitMargin != null)
                        InfoMetaChip(
                          icon: Icons.trending_up_rounded,
                          text: 'الربح: ${AppFormatters.currency(p.profitMargin!)}',
                          color: AppColors.emerald,
                        ),
                    ],
                  ),
                  if (canManage) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: OutlinedButton.icon(
                        onPressed: () => _openPackageSheet(existing: p),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('تعديل الباقة'),
                      ),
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
