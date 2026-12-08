import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

/// Required tenant dropdown rendered automatically inside create forms for SuperAdmin.
class SuperAdminTenantField extends StatefulWidget {
  final AppController app;
  final int? selectedTenantId;
  final ValueChanged<int?> onChanged;

  const SuperAdminTenantField({
    super.key,
    required this.app,
    required this.selectedTenantId,
    required this.onChanged,
  });

  @override
  State<SuperAdminTenantField> createState() => _SuperAdminTenantFieldState();
}

class _SuperAdminTenantFieldState extends State<SuperAdminTenantField> {
  List<TenantOverview> _tenants = const [];
  bool _loading = false;
  String? _error;
  int _autoSelectVersion = 0;

  @override
  void initState() {
    super.initState();
    if (widget.app.isSuperAdmin) {
      _tenants = widget.app.cachedTenants;
      if (_tenants.isEmpty) {
        _loadTenants();
      } else {
        _autoSelectIfNeeded(_tenants);
      }
    }
  }

  void _autoSelectIfNeeded(List<TenantOverview> list) {
    if (widget.selectedTenantId != null) return;
    if (list.isEmpty) return;
    final defaultId = widget.app.selectedTenantId ??
        (list.length == 1 ? list.first.id : null);
    if (defaultId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.selectedTenantId == null) {
          setState(() => _autoSelectVersion++);
          widget.onChanged(defaultId);
        }
      });
    }
  }

  Future<void> _loadTenants() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.app.loadTenantsIfNeeded();
      if (!mounted) return;
      setState(() {
        _tenants = list;
        _loading = false;
      });
      _autoSelectIfNeeded(list);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AppFormatters.errorMessage(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.app.isSuperAdmin) return const SizedBox.shrink();

    if (_loading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: context.cardElevatedBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(
                'جاري تحميل قائمة أصحاب الأبراج...',
                style: context.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          accentColor: AppColors.rose,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          radius: 16,
          child: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.rose, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _error!,
                  style: context.textTheme.bodySmall?.copyWith(color: AppColors.rose),
                ),
              ),
              TextButton(
                onPressed: _loadTenants,
                child: const Text('إعادة'),
              ),
            ],
          ),
        ),
      );
    }

    if (_tenants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GlassCard(
          accentColor: AppColors.amber,
          padding: const EdgeInsets.all(12),
          radius: 16,
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'لا يوجد أصحاب أبراج (مستأجرون) مسجلون بعد. يرجى إضافة مستأجر أولاً من قسم المستأجرين.',
                  style: context.textTheme.bodySmall?.copyWith(color: AppColors.amber),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final validValue = _tenants.any((t) => t.id == widget.selectedTenantId)
        ? widget.selectedTenantId
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        key: ValueKey('tenants_${_tenants.length}_$_autoSelectVersion'),
        initialValue: validValue,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'صاحب البرج (المستأجر) *',
          prefixIcon: Icon(Icons.business_rounded, color: AppColors.violet),
        ),
        items: _tenants
            .map(
              (t) => DropdownMenuItem<int>(
                value: t.id,
                child: Text(
                  '${t.businessName} — ${t.ownerName}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: widget.onChanged,
        validator: (v) =>
            v == null ? 'يرجى تحديد صاحب البرج (المستأجر)' : null,
      ),
    );
  }
}

/// Quick bottom sheet for SuperAdmin to switch or clear the active tenant scope.
Future<void> showTenantSwitcherSheet(BuildContext context) async {
  final app = AppScope.of(context);
  if (!app.isSuperAdmin) return;

  var loading = app.cachedTenants.isEmpty;
  var tenants = app.cachedTenants;
  String? error;

  await showAppBottomSheet<void>(
    context: context,
    title: 'اختيار صاحب البرج (المستأجر)',
    subtitle: 'تحديد نطاق البيانات والعمليات للمدير العام',
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        if (loading && error == null) {
          app.loadTenantsIfNeeded().then((list) {
            if (!ctx.mounted) return;
            setSheetState(() {
              tenants = list;
              loading = false;
            });
          }).catchError((Object e) {
            if (!ctx.mounted) return;
            setSheetState(() {
              error = AppFormatters.errorMessage(e);
              loading = false;
            });
          });
        }

        if (loading) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (error != null) {
          return ErrorStateView(
            message: error!,
            onRetry: () => setSheetState(() {
              error = null;
              loading = true;
            }),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              onTap: () {
                app.setSelectedTenant(null);
                Navigator.of(sheetCtx).pop();
              },
              accentColor:
                  app.selectedTenantId == null ? AppColors.cyan : null,
              padding: const EdgeInsets.all(14),
              radius: 16,
              child: Row(
                children: [
                  const Icon(Icons.public_rounded, color: AppColors.cyan),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('جميع المستأجرين', style: ctx.textTheme.titleSmall),
                        Text(
                          'عرض عام للنظام بالكامل',
                          style: ctx.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (app.selectedTenantId == null)
                    const Icon(Icons.check_circle_rounded, color: AppColors.cyan),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final t in tenants) ...[
              GlassCard(
                onTap: () {
                  app.setSelectedTenant(t.id, t.businessName);
                  Navigator.of(sheetCtx).pop();
                },
                accentColor:
                    app.selectedTenantId == t.id ? AppColors.violet : null,
                padding: const EdgeInsets.all(14),
                radius: 16,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          AppColors.violet.withValues(alpha: 0.16),
                      child: const Icon(
                        Icons.business_rounded,
                        color: AppColors.violet,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.businessName, style: ctx.textTheme.titleSmall),
                          Text(
                            '${t.ownerName} • ${t.towersCount} برج • ${t.subscribersCount} مشترك',
                            style: ctx.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (app.selectedTenantId == t.id)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.violet,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    ),
  );
}
