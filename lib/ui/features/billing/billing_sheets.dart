import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_controller.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/enums.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

const _uuid = Uuid();

Future<bool> showActivateSubscriptionSheet({
  required BuildContext context,
  SubscriberModel? preselectedSubscriber,
}) async {
  final app = AppScope.of(context);
  final idempotencyKey = _uuid.v4();

  final successMessage = await showAppBottomSheet<String>(
    context: context,
    title: 'تفعيل اشتراك جديد',
    subtitle: preselectedSubscriber != null
        ? '${preselectedSubscriber.fullName} • @${preselectedSubscriber.username}'
        : 'اختر المشترك والباقة وأدخل تفاصيل الدفع',
    builder: (sheetCtx) => _ActivateSubscriptionForm(
      app: app,
      idempotencyKey: idempotencyKey,
      preselectedSubscriber: preselectedSubscriber,
    ),
  );
  if (successMessage != null && context.mounted) {
    showAppSnackBar(context, successMessage, type: SnackType.success);
    return true;
  }
  return false;
}

class _ActivateSubscriptionForm extends StatefulWidget {
  final AppController app;
  final String idempotencyKey;
  final SubscriberModel? preselectedSubscriber;

  const _ActivateSubscriptionForm({
    required this.app,
    required this.idempotencyKey,
    this.preselectedSubscriber,
  });

  @override
  State<_ActivateSubscriptionForm> createState() =>
      _ActivateSubscriptionFormState();
}

class _ActivateSubscriptionFormState extends State<_ActivateSubscriptionForm> {
  final _formKey = GlobalKey<FormState>();
  final _discountCtrl = TextEditingController(text: '0');
  final _paidCtrl = TextEditingController(text: '0');
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _loadingDeps = true;
  String? _loadError;
  bool _submitting = false;

  List<SubscriberModel> _subscribers = [];
  List<PackageModel> _packages = [];
  SubscriberModel? _selectedSubscriber;
  PackageModel? _selectedPackage;
  PaymentMethod _method = PaymentMethod.cash;
  DateTime? _promiseDate;

  @override
  void initState() {
    super.initState();
    _selectedSubscriber = widget.preselectedSubscriber;
    _loadDependencies();
  }

  @override
  void dispose() {
    _discountCtrl.dispose();
    _paidCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDependencies() async {
    setState(() {
      _loadingDeps = true;
      _loadError = null;
    });
    try {
      final tenantId = widget.app.selectedTenantId;
      final pkgsFuture = widget.app.packageService.getPackages(
        includeInactive: false,
        tenantId: tenantId,
      );
      final subsFuture = widget.preselectedSubscriber != null
          ? Future.value(<SubscriberModel>[widget.preselectedSubscriber!])
          : widget.app.subscriberService
              .getSubscribers(tenantId: tenantId, pageSize: 100)
              .then((r) => r.items);

      final pkgs = await pkgsFuture;
      final subs = await subsFuture;
      if (!mounted) return;
      setState(() {
        _packages = pkgs.where((p) => p.isActive).toList();
        _subscribers = subs;
        if (_packages.isNotEmpty) {
          _selectedPackage = _packages.first;
          _paidCtrl.text = _packages.first.sellingPrice.toStringAsFixed(0);
        }
        if (_selectedSubscriber == null && _subscribers.isNotEmpty) {
          _selectedSubscriber = _subscribers.first;
        }
        _loadingDeps = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = AppFormatters.errorMessage(e);
        _loadingDeps = false;
      });
    }
  }

  double get _sellingPrice => _selectedPackage?.sellingPrice ?? 0;
  double get _discount => double.tryParse(_discountCtrl.text.trim()) ?? 0;
  double get _netAmount => (_sellingPrice - _discount).clamp(0, double.infinity);
  double get _paid => double.tryParse(_paidCtrl.text.trim()) ?? 0;
  double get _remaining => (_netAmount - _paid).clamp(0, double.infinity);

  Future<void> _pickPromiseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _promiseDate ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null && mounted) {
      setState(() => _promiseDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedSubscriber == null || _selectedPackage == null) return;

    setState(() => _submitting = true);
    try {
      final res = await widget.app.billingService.activateSubscription(
        idempotencyKey: widget.idempotencyKey,
        subscriberId: _selectedSubscriber!.id,
        packageId: _selectedPackage!.id,
        discountAmount: _discount,
        initialPaidAmount: _paid,
        paymentMethod: _method,
        referenceNumber:
            _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        promiseToPayDate: _promiseDate,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        'تم تفعيل الاشتراك بنجاح • ينتهي في ${AppFormatters.date(res.endDate)} (${res.paymentStatus.arabicLabel})',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingDeps) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return ErrorStateView(message: _loadError!, onRetry: _loadDependencies);
    }
    if (_packages.isEmpty) {
      return const EmptyStateView(
        icon: Icons.inventory_2_outlined,
        title: 'لا توجد باقات فعالة',
        subtitle: 'يرجى إضافة أو تفعيل باقة واحدة على الأقل قبل تفعيل الاشتراكات.',
      );
    }

    final canDiscount = widget.app.can(PermissionCode.applyDiscount);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.preselectedSubscriber == null) ...[
            DropdownButtonFormField<SubscriberModel>(
              initialValue: _selectedSubscriber,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'المشترك',
                prefixIcon: Icon(Icons.person_rounded),
              ),
              items: _subscribers
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(
                        '${s.fullName} (@${s.username})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedSubscriber = v),
              validator: (v) => v == null ? 'اختر المشترك' : null,
            ),
            const SizedBox(height: 14),
          ],
          Text('اختر الباقة', style: context.textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _packages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (ctx, i) {
                final pkg = _packages[i];
                final selected = _selectedPackage?.id == pkg.id;
                return SizedBox(
                  width: 162,
                  child: GlassCard(
                    onTap: () {
                      setState(() {
                        _selectedPackage = pkg;
                        _paidCtrl.text =
                            (pkg.sellingPrice - _discount).clamp(0, double.infinity).toStringAsFixed(0);
                      });
                    },
                    accentColor: selected ? AppColors.cyan : null,
                    padding: const EdgeInsets.all(12),
                    radius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                pkg.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ctx.textTheme.titleSmall?.copyWith(
                                  color: selected ? AppColors.cyan : null,
                                ),
                              ),
                            ),
                            if (selected)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.cyan,
                                size: 17,
                              ),
                          ],
                        ),
                        Text(
                          AppFormatters.currency(pkg.sellingPrice),
                          style: ctx.textTheme.titleMedium?.copyWith(
                            color: AppColors.emerald,
                            fontSize: 14.5,
                          ),
                        ),
                        Text(
                          '${pkg.durationDays} يوم${pkg.speedMbps != null ? ' • ${pkg.speedMbps} Mbps' : ''}',
                          style: ctx.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (canDiscount)
            ResponsiveFormRow(
              first: TextFormField(
                controller: _paidCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'المبلغ المدفوع',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed < 0) return 'قيمة غير صالحة';
                  return null;
                },
              ),
              second: TextFormField(
                controller: _discountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'الخصم',
                  prefixIcon: Icon(Icons.discount_outlined),
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed < 0) return 'قيمة غير صالحة';
                  return null;
                },
              ),
            )
          else
            TextFormField(
              controller: _paidCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'المبلغ المدفوع',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (v) {
                final parsed = double.tryParse(v?.trim() ?? '');
                if (parsed == null || parsed < 0) return 'قيمة غير صالحة';
                return null;
              },
            ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            accentColor: _remaining > 0 ? AppColors.amber : AppColors.emerald,
            radius: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MiniCalcCol(
                  label: 'الصافي',
                  value: AppFormatters.currency(_netAmount),
                ),
                _MiniCalcCol(
                  label: 'المدفوع',
                  value: AppFormatters.currency(_paid),
                  color: AppColors.emerald,
                ),
                _MiniCalcCol(
                  label: 'المتبقي (دين)',
                  value: AppFormatters.currency(_remaining),
                  color: _remaining > 0 ? AppColors.rose : AppColors.emerald,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('طريقة الدفع', style: context.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PaymentMethod.values.map((m) {
              final selected = _method == m;
              return ChoiceChip(
                selected: selected,
                avatar: Icon(
                  m.icon,
                  size: 16,
                  color: selected ? AppColors.cyan : context.subtleText,
                ),
                label: Text(m.arabicLabel),
                onSelected: (_) => setState(() => _method = m),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (_method != PaymentMethod.cash) ...[
            TextFormField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'رقم الحوالة / المرجع (اختياري)',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_remaining > 0) ...[
            OutlinedButton.icon(
              onPressed: _pickPromiseDate,
              icon: const Icon(Icons.event_available_rounded, size: 18),
              label: Text(
                _promiseDate == null
                    ? 'تحديد موعد وعد بالسداد (اختياري)'
                    : 'موعد الوعد بالسداد: ${AppFormatters.date(_promiseDate)}',
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'ملاحظات (اختياري)',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.bolt_rounded),
            label: const Text('تأكيد وتفعيل الاشتراك'),
          ),
        ],
      ),
    );
  }
}

class _MiniCalcCol extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _MiniCalcCol({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.labelSmall),
        const SizedBox(height: 3),
        Text(
          value,
          style: context.textTheme.titleSmall?.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

Future<bool> showRecordPaymentSheet({
  required BuildContext context,
  SubscriberModel? preselectedSubscriber,
}) async {
  final app = AppScope.of(context);
  final idempotencyKey = _uuid.v4();

  final successMessage = await showAppBottomSheet<String>(
    context: context,
    title: 'تحصيل دفعة مالية',
    subtitle: preselectedSubscriber != null
        ? '${preselectedSubscriber.fullName} • الدين الحالي: ${AppFormatters.currency(preselectedSubscriber.totalDebt)}'
        : 'تسجيل دفعة جديدة وتسديد الديون تلقائياً',
    builder: (sheetCtx) => _RecordPaymentForm(
      app: app,
      idempotencyKey: idempotencyKey,
      preselectedSubscriber: preselectedSubscriber,
    ),
  );
  if (successMessage != null && context.mounted) {
    showAppSnackBar(context, successMessage, type: SnackType.success);
    return true;
  }
  return false;
}

class _RecordPaymentForm extends StatefulWidget {
  final AppController app;
  final String idempotencyKey;
  final SubscriberModel? preselectedSubscriber;

  const _RecordPaymentForm({
    required this.app,
    required this.idempotencyKey,
    this.preselectedSubscriber,
  });

  @override
  State<_RecordPaymentForm> createState() => _RecordPaymentFormState();
}

class _RecordPaymentFormState extends State<_RecordPaymentForm> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _loadingSubs = false;
  bool _submitting = false;
  List<SubscriberModel> _subscribers = [];
  SubscriberModel? _selectedSubscriber;
  PaymentMethod _method = PaymentMethod.cash;

  @override
  void initState() {
    super.initState();
    _selectedSubscriber = widget.preselectedSubscriber;
    if (_selectedSubscriber != null && _selectedSubscriber!.totalDebt > 0) {
      _amountCtrl.text = _selectedSubscriber!.totalDebt.toStringAsFixed(0);
    }
    if (widget.preselectedSubscriber == null) {
      _loadSubscribers();
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSubscribers() async {
    setState(() => _loadingSubs = true);
    try {
      final res = await widget.app.subscriberService.getSubscribers(
        tenantId: widget.app.selectedTenantId,
        pageSize: 100,
      );
      if (!mounted) return;
      setState(() {
        _subscribers = res.items;
        if (_subscribers.isNotEmpty) {
          _selectedSubscriber = _subscribers.first;
          if (_selectedSubscriber!.totalDebt > 0) {
            _amountCtrl.text =
                _selectedSubscriber!.totalDebt.toStringAsFixed(0);
          }
        }
        _loadingSubs = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingSubs = false);
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedSubscriber == null) return;

    setState(() => _submitting = true);
    try {
      final amount = double.parse(_amountCtrl.text.trim());
      await widget.app.billingService.recordPayment(
        idempotencyKey: widget.idempotencyKey,
        subscriberId: _selectedSubscriber!.id,
        amount: amount,
        method: _method,
        referenceNumber:
            _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        'تم تحصيل ${AppFormatters.currency(amount)} من ${_selectedSubscriber!.fullName}',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingSubs) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final currentDebt = _selectedSubscriber?.totalDebt ?? 0;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.preselectedSubscriber == null) ...[
            DropdownButtonFormField<SubscriberModel>(
              initialValue: _selectedSubscriber,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'المشترك',
                prefixIcon: Icon(Icons.person_rounded),
              ),
              items: _subscribers
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(
                        '${s.fullName} • دين: ${AppFormatters.currency(s.totalDebt)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _selectedSubscriber = v;
                  if (v != null && v.totalDebt > 0) {
                    _amountCtrl.text = v.totalDebt.toStringAsFixed(0);
                  }
                });
              },
              validator: (v) => v == null ? 'اختر المشترك' : null,
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'مبلغ الدفعة',
              prefixIcon: const Icon(Icons.attach_money_rounded),
              suffixIcon: currentDebt > 0
                  ? TextButton(
                      onPressed: () {
                        _amountCtrl.text = currentDebt.toStringAsFixed(0);
                      },
                      child: const Text('كامل الدين'),
                    )
                  : null,
            ),
            validator: (v) {
              final parsed = double.tryParse(v?.trim() ?? '');
              if (parsed == null || parsed <= 0) {
                return 'أدخل مبلغاً أكبر من صفر';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          Text('طريقة الدفع', style: context.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PaymentMethod.values.map((m) {
              final selected = _method == m;
              return ChoiceChip(
                selected: selected,
                avatar: Icon(
                  m.icon,
                  size: 16,
                  color: selected ? AppColors.cyan : context.subtleText,
                ),
                label: Text(m.arabicLabel),
                onSelected: (_) => setState(() => _method = m),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (_method != PaymentMethod.cash) ...[
            TextFormField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'رقم المرجع (اختياري)',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'ملاحظات (اختياري)',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(backgroundColor: AppColors.emerald),
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_rounded),
            label: const Text('تسجيل الدفعة'),
          ),
        ],
      ),
    );
  }
}

Future<bool> showSettleCustodySheet({
  required BuildContext context,
  required CollectorCustodyModel custody,
}) async {
  final app = AppScope.of(context);
  final notesCtrl = TextEditingController();
  var expectedAmount = custody.pendingCash;
  var idempotencyKey = _uuid.v4();
  var submitting = false;

  final settled = await showAppBottomSheet<bool>(
    context: context,
    title: 'استلام عهدة الجابي',
    subtitle: '${custody.collectorName} • ${custody.paymentsCount} دفعة معلقة',
    onDispose: notesCtrl.dispose,
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          Future<void> performSettle() async {
            setSheetState(() => submitting = true);
            try {
              await app.handoverService.settleCollectorCash(
                idempotencyKey: idempotencyKey,
                collectorId: custody.collectorId,
                expectedAmount: expectedAmount,
                notes: notesCtrl.text.trim().isEmpty
                    ? null
                    : notesCtrl.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.of(sheetCtx).pop(true);
              showAppSnackBar(
                context,
                'تم استلام عهدة ${custody.collectorName} (${AppFormatters.currency(expectedAmount)}) بنجاح',
                type: SnackType.success,
              );
            } on ApiException catch (e) {
              if (!ctx.mounted) return;
              setSheetState(() => submitting = false);

              final rawActual = e.details?['actualPendingAmount'];
              if (e.isConflict && rawActual is num) {
                final updatedAmount = rawActual.toDouble();
                final acceptNew = await showDialog<bool>(
                  context: ctx,
                  builder: (dCtx) => AlertDialog(
                    title: const Text('تحديث في مبلغ العهدة'),
                    content: Text(
                      'تغير المبلغ المعلق لدى ${custody.collectorName} أثناء الاستلام:\n\n'
                      'المبلغ السابق: ${AppFormatters.currency(expectedAmount)}\n'
                      'المبلغ الفعلي الآن: ${AppFormatters.currency(updatedAmount)}\n\n'
                      'هل تريد تأكيد الاستلام بالمبلغ الفعلي الجديد؟',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dCtx).pop(false),
                        child: const Text('إلغاء'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(dCtx).pop(true),
                        child: const Text('تأكيد بالمبلغ الجديد'),
                      ),
                    ],
                  ),
                );
                if (acceptNew == true && ctx.mounted) {
                  setSheetState(() {
                    expectedAmount = updatedAmount;
                    idempotencyKey = _uuid.v4();
                  });
                  await performSettle();
                }
                return;
              }
              showAppSnackBar(ctx, e.message, type: SnackType.error);
            } catch (e) {
              if (!ctx.mounted) return;
              setSheetState(() => submitting = false);
              showAppSnackBar(
                ctx,
                AppFormatters.errorMessage(e),
                type: SnackType.error,
              );
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassCard(
                accentColor: AppColors.emerald,
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(
                      'المبلغ المتوقع استلامه',
                      style: ctx.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppFormatters.currency(expectedAmount),
                      style: ctx.textTheme.headlineMedium?.copyWith(
                        color: AppColors.emerald,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات الاستلام (اختياري)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: submitting ? null : performSettle,
                style: FilledButton.styleFrom(backgroundColor: AppColors.emerald),
                icon: submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.handshake_rounded),
                label: const Text('تأكيد استلام العهدة'),
              ),
            ],
          );
        },
      );
    },
  );

  return settled == true;
}
