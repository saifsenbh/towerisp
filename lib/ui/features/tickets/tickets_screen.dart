import 'package:flutter/material.dart';
import '../../../app/app_controller.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/api_models.dart';
import '../../../data/models/enums.dart';
import '../../core/animations/app_animations.dart';
import '../../core/responsive/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  TicketStatus? _statusFilter;
  List<SupportTicketModel> _tickets = [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchTickets(reset: true));
  }

  Future<void> _fetchTickets({required bool reset}) async {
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
      final res = await app.ticketService.getTickets(
        status: _statusFilter,
        tenantId: app.selectedTenantId,
        page: targetPage,
        pageSize: 30,
      );
      if (!mounted) return;
      setState(() {
        _page = res.page;
        _hasMore = res.hasMore;
        _tickets = reset ? res.items : [..._tickets, ...res.items];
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

  Future<void> _updateTicketStatus(
    SupportTicketModel ticket,
    TicketStatus newStatus,
  ) async {
    try {
      await AppScope.of(context).ticketService.updateStatus(
            ticketId: ticket.id,
            status: newStatus,
          );
      if (!mounted) return;
      showAppSnackBar(
        context,
        'تم تحديث حالة التذكرة إلى "${newStatus.arabicLabel}"',
        type: SnackType.success,
      );
      _fetchTickets(reset: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        AppFormatters.errorMessage(e),
        type: SnackType.error,
      );
    }
  }

  Future<void> _openCreateTicketSheet() async {
    final app = AppScope.of(context);
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    List<SubscriberModel> subscribers = [];
    List<EmployeeModel> technicians = [];
    SubscriberModel? selectedSub;
    EmployeeModel? selectedTech;
    var loadingDeps = true;
    String? loadError;
    var submitting = false;

    final created = await showAppBottomSheet<bool>(
      context: context,
      title: 'فتح تذكرة دعم فني',
      subtitle: 'تسجيل عطل أو طلب صيانة وتعيين فني مختص',
      onDispose: () {
        titleCtrl.dispose();
        descCtrl.dispose();
      },
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          if (loadingDeps && loadError == null && subscribers.isEmpty) {
            Future.wait([
              app.subscriberService
                  .getSubscribers(tenantId: app.selectedTenantId, pageSize: 100)
                  .then((r) => subscribers = r.items),
              app.employeeService
                  .getEmployees(
                    role: UserRole.technician,
                    tenantId: app.selectedTenantId,
                    pageSize: 50,
                  )
                  .then((r) => technicians = r.items)
                  .catchError((_) => <EmployeeModel>[]),
            ]).then((_) {
              if (!ctx.mounted) return;
              setSheetState(() {
                selectedSub = subscribers.isNotEmpty ? subscribers.first : null;
                loadingDeps = false;
              });
            }).catchError((Object e) {
              if (!ctx.mounted) return;
              setSheetState(() {
                loadError = AppFormatters.errorMessage(e);
                loadingDeps = false;
              });
            });
          }

          if (loadingDeps) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (loadError != null) {
            return ErrorStateView(
              message: loadError!,
              onRetry: () => setSheetState(() {
                loadError = null;
                loadingDeps = true;
              }),
            );
          }

          return Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<SubscriberModel>(
                  initialValue: selectedSub,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'المشترك *',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  items: subscribers
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            '${s.fullName} • ${s.sectorName}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSheetState(() => selectedSub = v),
                  validator: (v) => v == null ? 'اختر المشترك' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عنوان المشكلة *',
                    prefixIcon: Icon(Icons.report_problem_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'التفاصيل (اختياري)',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                if (technicians.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<EmployeeModel?>(
                    initialValue: selectedTech,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'تعيين فني (اختياري)',
                      prefixIcon: Icon(Icons.engineering_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<EmployeeModel?>(
                        value: null,
                        child: Text('بدون تعيين حالياً'),
                      ),
                      ...technicians.map(
                        (t) => DropdownMenuItem<EmployeeModel?>(
                          value: t,
                          child: Text(t.fullName),
                        ),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => selectedTech = v),
                  ),
                ],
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
                            await app.ticketService.createTicket(
                              subscriberId: selectedSub!.id,
                              title: titleCtrl.text.trim(),
                              description: descCtrl.text.trim().isEmpty
                                  ? null
                                  : descCtrl.text.trim(),
                              assignedTechnicianId: selectedTech?.id,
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
                      : const Icon(Icons.send_rounded),
                  label: const Text('إنشاء التذكرة'),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (created == true && mounted) {
      showAppSnackBar(context, 'تم فتح التذكرة بنجاح', type: SnackType.success);
      _fetchTickets(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalPadding;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: context.fabBottomPadding),
        child: FloatingActionButton.extended(
          onPressed: _openCreateTicketSheet,
          backgroundColor: AppColors.amber,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_alert_rounded),
          label: const Text('تذكرة جديدة'),
        ),
      ),
      body: ResponsiveContent(
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 4),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: const Text('الكل'),
                      selected: _statusFilter == null,
                      onSelected: (_) {
                        setState(() => _statusFilter = null);
                        _fetchTickets(reset: true);
                      },
                    ),
                  ),
                  for (final st in TicketStatus.values)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        selected: _statusFilter == st,
                        avatar: Icon(st.icon, size: 15, color: st.color),
                        label: Text(st.arabicLabel),
                        onSelected: (_) {
                          setState(() => _statusFilter = st);
                          _fetchTickets(reset: true);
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
                          onRetry: () => _fetchTickets(reset: true),
                        )
                      : _tickets.isEmpty
                          ? const EmptyStateView(
                              icon: Icons.support_agent_rounded,
                              title: 'لا توجد تذاكر دعم فني',
                              subtitle: 'كل الشبكة تعمل بكفاءة دون أعطال مسجلة.',
                            )
                          : RefreshIndicator(
                              onRefresh: () => _fetchTickets(reset: true),
                              child: ResponsiveCardList(
                                itemCount: _tickets.length,
                                minCardWidth: 380,
                                maxColumns: 3,
                                footer: PaginationFooter(
                                  hasMore: _hasMore,
                                  isLoadingMore: _loadingMore,
                                  onLoadMore: () => _fetchTickets(reset: false),
                                ),
                                itemBuilder: (ctx, i) => StaggeredFadeSlide(
                                  index: i,
                                  child: _TicketCard(
                                    ticket: _tickets[i],
                                    onChangeStatus: (st) =>
                                        _updateTicketStatus(_tickets[i], st),
                                  ),
                                ),
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final SupportTicketModel ticket;
  final ValueChanged<TicketStatus> onChangeStatus;

  const _TicketCard({
    required this.ticket,
    required this.onChangeStatus,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accentColor: ticket.status.color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.title,
                  style: context.textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: ticket.status.arabicLabel,
                color: ticket.status.color,
                pulse: ticket.status == TicketStatus.open,
                icon: ticket.status == TicketStatus.open
                    ? null
                    : ticket.status.icon,
              ),
            ],
          ),
          if (ticket.description != null &&
              ticket.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(ticket.description!, style: context.textTheme.bodySmall),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoMetaChip(
                icon: Icons.person_outline_rounded,
                text: ticket.subscriberName,
              ),
              InfoMetaChip(
                icon: Icons.phone_outlined,
                text: ticket.subscriberPhone,
              ),
              InfoMetaChip(
                icon: Icons.cell_tower_rounded,
                text: ticket.sector,
              ),
              if (ticket.assignedTechnicianName != null)
                InfoMetaChip(
                  icon: Icons.engineering_rounded,
                  text: ticket.assignedTechnicianName!,
                  color: AppColors.cyan,
                ),
              if (ticket.deviceType != null && ticket.deviceType!.isNotEmpty)
                InfoMetaChip(
                  icon: Icons.router_outlined,
                  text: ticket.deviceType!,
                ),
              if (ticket.staticIp != null && ticket.staticIp!.isNotEmpty)
                InfoMetaChip(
                  icon: Icons.lan_outlined,
                  text: ticket.staticIp!,
                ),
              if (ticket.macAddress != null && ticket.macAddress!.isNotEmpty)
                InfoMetaChip(
                  icon: Icons.memory_rounded,
                  text: ticket.macAddress!,
                ),
              InfoMetaChip(
                icon: Icons.schedule_rounded,
                text: AppFormatters.dateTime(ticket.createdAt),
              ),
            ],
          ),
          if (ticket.status != TicketStatus.closed) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final next in TicketStatus.values)
                  if (next != ticket.status)
                    OutlinedButton.icon(
                      onPressed: () => onChangeStatus(next),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: next.color,
                        side: BorderSide(color: next.color.withValues(alpha: 0.45)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      icon: Icon(next.icon, size: 15),
                      label: Text(
                        next.arabicLabel,
                        style: const TextStyle(fontSize: 12),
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
