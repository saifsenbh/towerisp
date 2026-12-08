import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/enums.dart';
import '../../core/animations/app_animations.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  final _entityCtrl = TextEditingController();
  Timer? _debounce;

  AuditAction? _actionFilter;
  DateTimeRange? _dateRange;

  List<AuditLogModel> _logs = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchLogs(reset: true));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _entityCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchLogs({required bool reset}) async {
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
      final res = await app.auditLogService.getAuditLogs(
        tenantId: app.selectedTenantId,
        entityName: _entityCtrl.text.trim(),
        action: _actionFilter,
        from: _dateRange?.start,
        to: _dateRange?.end,
        page: targetPage,
        pageSize: 30,
      );
      if (!mounted) return;
      setState(() {
        _page = res.page;
        _hasMore = res.hasMore;
        _logs = reset ? res.items : [..._logs, ...res.items];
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
      firstDate: DateTime(now.year - 2),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: _dateRange,
    );
    if (picked != null && mounted) {
      setState(() => _dateRange = picked);
      _fetchLogs(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalPadding;
    return ResponsiveContent(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
            child: Row(
              children: [
                Expanded(
                  child: AppSearchBar(
                    controller: _entityCtrl,
                    hint: 'البحث حسب اسم الكيان...',
                    onChanged: (_) {
                      _debounce?.cancel();
                      _debounce = Timer(
                        const Duration(milliseconds: 400),
                        () => _fetchLogs(reset: true),
                      );
                    },
                    onClear: () => _fetchLogs(reset: true),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'تصفية بالتاريخ',
                  onPressed: _pickDateRange,
                  icon: Icon(
                    Icons.date_range_rounded,
                    color: _dateRange != null ? AppColors.cyan : null,
                  ),
                ),
                if (_dateRange != null)
                  IconButton(
                    tooltip: 'مسح التاريخ',
                    onPressed: () {
                      setState(() => _dateRange = null);
                      _fetchLogs(reset: true);
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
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
                    label: const Text('كل العمليات'),
                    selected: _actionFilter == null,
                    onSelected: (_) {
                      setState(() => _actionFilter = null);
                      _fetchLogs(reset: true);
                    },
                  ),
                ),
                for (final a in AuditAction.values)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      selected: _actionFilter == a,
                      avatar: Icon(a.icon, size: 15, color: a.color),
                      label: Text(a.arabicLabel),
                      onSelected: (_) {
                        setState(() => _actionFilter = a);
                        _fetchLogs(reset: true);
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
                        onRetry: () => _fetchLogs(reset: true),
                      )
                    : _logs.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.history_rounded,
                            title: 'لا توجد سجلات تدقيق',
                            subtitle: 'ستظهر هنا جميع حركات التعديل والإنشاء في النظام.',
                          )
                        : RefreshIndicator(
                            onRefresh: () => _fetchLogs(reset: true),
                            child: ResponsiveCardList(
                              itemCount: _logs.length,
                              minCardWidth: 440,
                              maxColumns: 2,
                              spacing: 10,
                              footer: PaginationFooter(
                                hasMore: _hasMore,
                                isLoadingMore: _loadingMore,
                                onLoadMore: () => _fetchLogs(reset: false),
                              ),
                              itemBuilder: (ctx, i) => StaggeredFadeSlide(
                                index: i,
                                child: _AuditLogCard(log: _logs[i]),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _AuditLogCard extends StatefulWidget {
  final AuditLogModel log;

  const _AuditLogCard({required this.log});

  @override
  State<_AuditLogCard> createState() => _AuditLogCardState();
}

class _AuditLogCardState extends State<_AuditLogCard> {
  bool _expanded = false;

  String _prettyJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final log = widget.log;
    final hasDiff = (log.oldValuesJson != null &&
            log.oldValuesJson!.trim().isNotEmpty) ||
        (log.newValuesJson != null && log.newValuesJson!.trim().isNotEmpty);

    return GlassCard(
      onTap: hasDiff ? () => setState(() => _expanded = !_expanded) : null,
      accentColor: log.action.color,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: log.action.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(log.action.icon, color: log.action.color, size: 18),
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
                            '${log.entityName} #${log.entityId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill(
                          label: log.action.arabicLabel,
                          color: log.action.color,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${log.actorName} • ${AppFormatters.dateTime(log.createdAt)}',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (hasDiff)
                AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: const Icon(Icons.expand_more_rounded),
                ),
            ],
          ),
          if (log.ipAddress != null && log.ipAddress!.isNotEmpty) ...[
            const SizedBox(height: 8),
            InfoMetaChip(
              icon: Icons.public_rounded,
              text: 'IP: ${log.ipAddress}',
            ),
          ],
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 240),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (log.oldValuesJson != null &&
                      log.oldValuesJson!.trim().isNotEmpty) ...[
                    Text(
                      'القيم السابقة:',
                      style: context.textTheme.labelSmall
                          ?.copyWith(color: AppColors.rose),
                    ),
                    const SizedBox(height: 4),
                    _JsonCodeBox(text: _prettyJson(log.oldValuesJson!)),
                    const SizedBox(height: 8),
                  ],
                  if (log.newValuesJson != null &&
                      log.newValuesJson!.trim().isNotEmpty) ...[
                    Text(
                      'القيم الجديدة:',
                      style: context.textTheme.labelSmall
                          ?.copyWith(color: AppColors.emerald),
                    ),
                    const SizedBox(height: 4),
                    _JsonCodeBox(text: _prettyJson(log.newValuesJson!)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JsonCodeBox extends StatelessWidget {
  final String text;

  const _JsonCodeBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.cardElevatedBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.borderColor),
        ),
        child: SelectableText(
          text,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11.5,
            color: context.textTheme.bodyMedium?.color,
          ),
        ),
      ),
    );
  }
}
