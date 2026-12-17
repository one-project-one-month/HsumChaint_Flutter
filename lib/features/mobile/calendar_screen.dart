import 'package:flutter/material.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';
import 'donations_screen.dart';
import 'donation_form.dart';

class CalendarScreen extends StatefulWidget {
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;
  final VoidCallback onChanged;
  const CalendarScreen({
    super.key,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
    required this.onChanged,
  });
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  int? monasteryId, status, selectedDay;
  bool _stale = false;
  late Future<CalendarSummary> _future;
  late Future<Donation?> _upcomingFuture;

  @override
  void initState() {
    super.initState();
    // Default to all Monastery Spaces (monasteryId == null).
    _fetch();
  }

  void _fetch({bool markStale = true}) {
    if (markStale) _stale = true;
    _future = widget.repo.calendar(
      month,
      monasteryId: monasteryId,
      status: status,
    );
    _upcomingFuture = widget.repo.upcomingDonation(monasteryId: monasteryId);
  }

  void _reload() {
    setState(() => _fetch(markStale: false));
    widget.onChanged();
  }

  void _shift(int delta) {
    final next = DateTime(month.year, month.month + delta);
    if (next.year < 2000 || next.year > 2100) return;
    setState(() {
      month = next;
      selectedDay = null;
      _fetch();
    });
  }

  Future<void> _pickMonthYear() async {
    var draftYear = month.year;
    var draftMonth = month.month;
    final picked = await showAppBottomSheet<DateTime>(
      context: context,
      title: 'လနှင့် နှစ် ရွေးချယ်ရန်',
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final dark = theme.brightness == Brightness.dark;
          final softBg = dark
              ? const Color(0xFF2D2520)
              : const Color(0xFFFFF7ED);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'ယခင်နှစ်',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: draftYear <= 2000
                          ? null
                          : () => update(() => draftYear--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      '${toBurmeseDigits('$draftYear')} ခုနှစ်',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      tooltip: 'နောက်နှစ်',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: draftYear >= 2100
                          ? null
                          : () => update(() => draftYear++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 48,
                ),
                itemCount: burmeseMonths.length,
                itemBuilder: (context, index) {
                  final m = index + 1;
                  final active = m == draftMonth;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () =>
                        Navigator.pop(sheetContext, DateTime(draftYear, m)),
                    child: Container(
                      alignment: Alignment.center,
                      constraints: const BoxConstraints(minHeight: 48),
                      decoration: BoxDecoration(
                        color: active ? scheme.primary : scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: active
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: Text(
                        burmeseMonths[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: active ? scheme.onPrimary : scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        final now = DateTime.now();
                        Navigator.pop(
                          sheetContext,
                          DateTime(now.year, now.month),
                        );
                      },
                      child: const Text('ယခုလသို့'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.pop(
                        sheetContext,
                        DateTime(draftYear, draftMonth),
                      ),
                      child: const Text('အတည်ပြုမည်'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    if (picked == null || !mounted) return;
    if (picked.year == month.year && picked.month == month.month) return;
    setState(() {
      month = DateTime(picked.year, picked.month);
      selectedDay = null;
      _fetch();
    });
  }

  Future<void> _filters() async {
    final result = await showDonationFilters(
      context,
      monasteries: widget.mine,
      monasteryId: monasteryId,
      status: status,
      statuses: widget.statuses,
    );
    if (result == null || !mounted) return;
    setState(() {
      monasteryId = result.$1;
      status = result.$2;
      selectedDay = null;
      _fetch();
    });
  }

  void _today(CalendarSummary summary, bool wide) {
    final now = DateTime.now();
    final changedMonth = month.year != now.year || month.month != now.month;
    setState(() {
      month = DateTime(now.year, now.month);
      selectedDay = now.day;
      if (changedMonth) _fetch();
    });
    if (!wide && !changedMonth) {
      _openDayScreen(now.day, summary);
    }
  }

  Future<void> _openDonationDetail(Donation donation) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationDetailPage(
          donation: donation,
          repo: widget.repo,
          user: widget.user,
          mine: widget.mine,
          statuses: widget.statuses,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  List<Donation> _allDonations(CalendarSummary summary) => summary.days
      .expand(
        (entry) => (entry['donations'] as List? ?? []).map(
          (e) => Donation.fromJson(Json.from(e)),
        ),
      )
      .toList();

  Future<void> _openPendingScreen(CalendarSummary summary) async {
    final pending = _allDonations(
      summary,
    ).where((d) => d.status == DonationStatus.pendingReview).toList();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PendingDonationsScreen(
          month: month,
          donations: pending,
          repo: widget.repo,
          user: widget.user,
          mine: widget.mine,
          statuses: widget.statuses,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openBreakdownScreen(CalendarSummary summary) async {
    final completed = _allDonations(
      summary,
    ).where((d) => d.status == DonationStatus.completed).toList();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MonasteryBreakdownScreen(
          month: month,
          summary: summary,
          completedDonations: completed,
          repo: widget.repo,
          user: widget.user,
          mine: widget.mine,
          statuses: widget.statuses,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _openDayScreen(int day, CalendarSummary summary) async {
    final date = DateTime(month.year, month.month, day);
    final dayDonations = summary.days
        .where((entry) => entry['day'] == day)
        .expand(
          (entry) => (entry['donations'] as List? ?? []).map(
            (e) => Donation.fromJson(Json.from(e)),
          ),
        )
        .toList();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DayDonationsScreen(
          date: date,
          donations: dayDonations,
          repo: widget.repo,
          user: widget.user,
          mine: widget.mine,
          statuses: widget.statuses,
        ),
      ),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _pickMonasterySpace() async {
    final search = TextEditingController();
    final picked = await showAppBottomSheet<int>(
      context: context,
      title: 'ကျောင်းတိုက် ရွေးချယ်ရန်',
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          final q = search.text.trim().toLowerCase();
          final filtered = widget.mine
              .where(
                (m) =>
                    q.isEmpty ||
                    m.name.toLowerCase().contains(q) ||
                    m.address.toLowerCase().contains(q),
              )
              .toList();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: search,
                onChanged: (_) => update(() {}),
                decoration: const InputDecoration(
                  hintText: 'ကျောင်းတိုက်အမည် ရှာရန်...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.apps_outlined),
                      title: const Text('အားလုံး'),
                      trailing: monasteryId == null
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, -1),
                    ),
                    for (final m in filtered)
                      ListTile(
                        leading: const Icon(Icons.temple_buddhist_outlined),
                        title: Text(m.name),
                        subtitle: m.address.isNotEmpty
                            ? Text(
                                m.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : null,
                        trailing: monasteryId == m.id
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, m.id),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    search.dispose();
    if (picked == null || !mounted) return;
    final nextId = picked == -1 ? null : picked;
    if (nextId == monasteryId) return;
    setState(() {
      monasteryId = nextId;
      selectedDay = null;
      _fetch();
    });
  }

  @override
  Widget build(BuildContext context) => LoadView<CalendarSummary>(
    future: _future,
    retry: _reload,
    refreshingBuilder: (previous) => _buildContent(previous, refreshing: true),
    builder: (summary) => _buildContent(summary, refreshing: false),
  );

  Widget _buildContent(CalendarSummary summary, {required bool refreshing}) {
    if (!refreshing) _stale = false;
    final hideData = refreshing && _stale;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;
        final donations = summary.days
            .where((day) => selectedDay == null || day['day'] == selectedDay)
            .expand(
              (day) => (day['donations'] as List? ?? []).map(
                (e) => Donation.fromJson(Json.from(e)),
              ),
            )
            .toList();
        final scheme = Theme.of(context).colorScheme;
        final title = widget.user.isMonk
            ? 'ဆွမ်းအလှူအချိန်ဇယား'
            : 'ဆွမ်းပြက္ခဒိန်';
        final calendar = _calendar(
          summary,
          wide: wide,
          refreshing: refreshing,
          hideData: hideData,
        );
        final agenda = ExcludeSemantics(
          excluding: hideData,
          child: IgnorePointer(
            ignoring: hideData,
            child: AnimatedOpacity(
              opacity: hideData ? 0.45 : 1.0,
              duration: const Duration(milliseconds: 180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          switch (selectedDay) {
                            final day? => burmeseDayMonth(
                              DateTime(month.year, month.month, day),
                            ),
                            null => 'လှူဒါန်းမှုစာရင်း',
                          },
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (selectedDay != null)
                        TextButton(
                          onPressed: () => setState(() => selectedDay = null),
                          child: const Text('ရက်အားလုံး'),
                        ),
                    ],
                  ),
                  Text(
                    '${burmeseNumber(donations.length)} ခု',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (donations.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 32,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'ဤကာလအတွင်း လှူဒါန်းမှု မရှိသေးပါ',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'အခြားရက်ကို ရွေးချယ်၍ ကြည့်ရှုနိုင်ပါသည်။',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  for (final donation in donations)
                    DonationCard(
                      key: ValueKey(donation.id),
                      donation: donation,
                      repo: widget.repo,
                      user: widget.user,
                      mine: widget.mine,
                      statuses: widget.statuses,
                      onChanged: _reload,
                    ),
                ],
              ),
            ),
          ),
        );
        return RefreshIndicator(
          onRefresh: () async {
            _reload();
            await _future;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.all(wide ? 32 : 16),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'နေ့ရက်အလိုက် ဆွမ်းအလှူများ',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (widget.mine.isNotEmpty) ...[
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _spaceChip(
                        label: 'အားလုံး',
                        selected: monasteryId == null,
                        onTap: () {
                          if (monasteryId == null) return;
                          setState(() {
                            monasteryId = null;
                            selectedDay = null;
                            _fetch();
                          });
                        },
                      ),
                      for (final m in widget.mine.take(4)) ...[
                        const SizedBox(width: 8),
                        _spaceChip(
                          label: m.name,
                          selected: monasteryId == m.id,
                          onTap: () {
                            if (monasteryId == m.id) return;
                            setState(() {
                              monasteryId = m.id;
                              selectedDay = null;
                              _fetch();
                            });
                          },
                        ),
                      ],
                      if (widget.mine.length > 4) ...[
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(Icons.search, size: 16),
                          label: Text(
                            '+ ကျန် ${burmeseNumber(widget.mine.length - 4)} ကျောင်း',
                          ),
                          onPressed: _pickMonasterySpace,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ExcludeSemantics(
                excluding: hideData,
                child: IgnorePointer(
                  ignoring: hideData,
                  child: AnimatedOpacity(
                    opacity: hideData ? 0.45 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    child: _heroSummaryCard(summary),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _upcomingCard(),
              const SizedBox(height: 14),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: calendar),
                    const SizedBox(width: 28),
                    Expanded(flex: 5, child: agenda),
                  ],
                )
              else
                calendar,
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _spaceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: scheme.primaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      labelStyle: TextStyle(
        color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected ? scheme.primary : scheme.outlineVariant,
        width: selected ? 1.8 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    );
  }

  Widget _heroSummaryCard(CalendarSummary summary) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final selectedMonastery = monasteryId == null
        ? null
        : widget.mine.where((m) => m.id == monasteryId).firstOrNull;
    final pendingCount = summary.days
        .expand((d) => d['donations'] as List? ?? [])
        .where((d) => d['status'] == DonationStatus.pendingReview)
        .length;
    final greenBg = dark ? const Color(0xFF143521) : const Color(0xFFDCFCE7);
    final greenText = dark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
    final greenDot = dark ? const Color(0xFF22C55E) : const Color(0xFF16A34A);
    final amberBg = dark ? const Color(0xFF3B2A0A) : const Color(0xFFFEF3C7);
    final amberBorder = dark
        ? const Color(0xFF5C430F)
        : const Color(0xFFFDE68A);
    final amberText = dark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: greenDot,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      selectedMonastery == null
                          ? 'ကပ်လှူပြီးစီး စုစုပေါင်းအလှူငွေ'
                          : '${selectedMonastery.name} • ကပ်လှူပြီးစီး',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: greenBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ကပ်လှူပြီး ${burmeseNumber(summary.completedCount)} ခု',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: greenText,
                    fontFeatures: [const FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: burmeseNumber(summary.amount),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFeatures: [const FontFeature.tabularFigures()],
                    ),
                  ),
                  TextSpan(
                    text: ' ကျပ်',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 8),
          if (widget.user.isMonk) ...[
            Material(
              color: amberBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: amberBorder),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openPendingScreen(summary),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'စောင့်ဆိုင်းဆဲ (${burmeseNumber(pendingCount)})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: amberText,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 20, color: amberText),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _filters,
                icon: const Icon(Icons.tune, size: 18),
                label: Text(
                  status != null || monasteryId != null
                      ? 'စစ်ထုတ်ထားသည်'
                      : 'ကျောင်းတိုက်များ',
                ),
              ),
              if (status case final activeStatus?)
                RemovableFilterChip(
                  label: donationStatusLabel(activeStatus, widget.statuses),
                  onDeleted: () => setState(() {
                    status = null;
                    _fetch();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: scheme.primary,
                  textStyle: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => _openBreakdownScreen(summary),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('အသေးစိတ်ကြည့်ရန်'),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _upcomingCard() => FutureBuilder<Donation?>(
    future: _upcomingFuture,
    builder: (context, snapshot) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final upcoming = snapshot.data;
      if (snapshot.connectionState == ConnectionState.waiting &&
          upcoming == null) {
        return const SizedBox.shrink();
      }
      if (upcoming == null) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(
                Icons.upcoming_outlined,
                size: 22,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'လာမည့် ဆွမ်းအလှူ မရှိသေးပါ',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      }
      final monasteryName = widget.mine
          .where((m) => m.id == upcoming.monasteryId)
          .map((m) => m.name)
          .firstOrNull;
      final when = upcoming.pickup ?? upcoming.dropoff;
      final typeTitle = upcoming.type == 5 && upcoming.customType.isNotEmpty
          ? upcoming.customType
          : upcoming.typeLabel;
      final statusLabel = donationStatusLabel(upcoming.status, widget.statuses);
      return Material(
        color: scheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _openDonationDetail(upcoming),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5, color: scheme.primary),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.upcoming_outlined,
                            size: 24,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'လာမည့် အလှူဒါန',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  StatusBadge(
                                    status: upcoming.status,
                                    label: statusLabel,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                upcoming.amount != null
                                    ? '$typeTitle • ${burmeseNumber(upcoming.amount!)} ကျပ်'
                                    : typeTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  ?monasteryName,
                                  if (upcoming.donorName.isNotEmpty)
                                    upcoming.donorName,
                                  dateLabel(when),
                                ].join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 22,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _calendar(
    CalendarSummary summary, {
    required bool wide,
    bool refreshing = false,
    bool hideData = false,
  }) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday % 7;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final softBg = dark ? const Color(0xFF2D2520) : const Color(0xFFFFF7ED);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          if (refreshing)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(2)),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _pickMonthYear,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: softBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              burmeseMonthYear(month),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: scheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'ယခင်လ',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                style: IconButton.styleFrom(
                  backgroundColor: softBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: month.year == 2000 && month.month == 1
                    ? null
                    : () => _shift(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'နောက်လ',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                style: IconButton.styleFrom(
                  backgroundColor: softBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: month.year == 2100 && month.month == 12
                    ? null
                    : () => _shift(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity < -200) _shift(1);
              if (velocity > 200) _shift(-1);
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth / 7;
                final cellHeight =
                    MediaQuery.textScalerOf(context).scale(16) + 36;
                const weekdays = [
                  'Sun',
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                ];
                return Column(
                  children: [
                    Row(
                      children: [
                        for (var idx = 0; idx < weekdays.length; idx++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  weekdays[idx],
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: (idx == 0 || idx == 6)
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      child: Wrap(
                        key: ValueKey('${month.year}-${month.month}'),
                        children: [
                          for (
                            var i = 0;
                            i < ((offset + days + 6) ~/ 7) * 7;
                            i++
                          )
                            SizedBox(
                              width: width,
                              height: cellHeight,
                              child: i < offset || i >= offset + days
                                  ? null
                                  : _day(
                                      i - offset + 1,
                                      summary,
                                      wide: wide,
                                      hideData: hideData,
                                    ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => _today(summary, wide),
                icon: const Icon(Icons.today_outlined, size: 18),
                label: const Text('ယနေ့'),
              ),
              _dotLegend(const Color(0xFFF59E0B), 'စောင့်ဆိုင်းဆဲ'),
              _dotLegend(
                Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF6EE7B7)
                    : const Color(0xFF059669),
                'အတည်ပြုပြီး',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dotLegend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ],
  );

  Widget _day(
    int day,
    CalendarSummary summary, {
    required bool wide,
    bool hideData = false,
  }) {
    final dayDonations = hideData
        ? const []
        : summary.days
              .where((d) => d['day'] == day)
              .expand((d) => d['donations'] as List? ?? [])
              .toList();
    final count = hideData
        ? 0
        : dayDonations.isNotEmpty
        ? dayDonations.length
        : summary.days
              .where((d) => d['day'] == day)
              .fold<int>(
                0,
                (v, d) => v + ((d['donationsCount'] as num?)?.toInt() ?? 0),
              );
    final hasPending = dayDonations.any(
      (d) => d['status'] == DonationStatus.pendingReview,
    );
    final hasConfirmed =
        dayDonations.any(
          (d) =>
              d['status'] != DonationStatus.pendingReview &&
              d['status'] != DonationStatus.rejected &&
              d['status'] != DonationStatus.cancelled,
        ) ||
        (count > 0 && dayDonations.isEmpty);
    final today = DateTime.now();
    final isToday =
        month.year == today.year &&
        month.month == today.month &&
        day == today.day;
    final selected = selectedDay == day;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    void onTapDay() {
      if (wide) {
        setState(() => selectedDay = selected ? null : day);
      } else {
        setState(() => selectedDay = day);
        _openDayScreen(day, summary);
      }
    }

    final hasAny = hasPending || hasConfirmed;
    final cellBg = selected
        ? scheme.primary
        : hasAny
        ? (hasPending
              ? (dark
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.14)
                    : const Color(0xFFFEF3C7).withValues(alpha: 0.78))
              : (dark
                    ? const Color(0xFF6EE7B7).withValues(alpha: 0.10)
                    : const Color(0xFFECFDF5).withValues(alpha: 0.85)))
        : Colors.transparent;
    final cellBorder = isToday && !selected
        ? BorderSide(color: scheme.primary, width: 1.5)
        : hasAny && !selected
        ? BorderSide(
            color: hasPending
                ? const Color(0xFFF59E0B).withValues(alpha: dark ? 0.28 : 0.26)
                : (dark
                      ? const Color(0xFF6EE7B7).withValues(alpha: 0.22)
                      : const Color(0xFF059669).withValues(alpha: 0.20)),
          )
        : const BorderSide(color: Colors.transparent);

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${burmeseDayMonth(DateTime(month.year, month.month, day))} · ${burmeseNumber(count)} လှူဒါန်းမှု',
      excludeSemantics: true,
      onTap: hideData ? null : onTapDay,
      child: Padding(
        padding: const EdgeInsets.all(2.5),
        child: Material(
          color: cellBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: cellBorder,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: hideData ? null : onTapDay,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    toBurmeseDigits('$day'),
                    maxLines: 1,
                    style: TextStyle(
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                      fontWeight: selected || isToday
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                if (hasPending || hasConfirmed)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (hasPending)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? scheme.onPrimary
                                : const Color(0xFFF59E0B),
                          ),
                        ),
                      if (hasConfirmed)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? scheme.onPrimary
                                : (dark
                                      ? const Color(0xFF6EE7B7)
                                      : const Color(0xFF059669)),
                          ),
                        ),
                    ],
                  )
                else
                  const SizedBox(height: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dedicated screen displaying a single day's total donations summary and cards.
class DayDonationsScreen extends StatefulWidget {
  final DateTime date;
  final List<Donation> donations;
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;
  const DayDonationsScreen({
    super.key,
    required this.date,
    required this.donations,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
  });

  @override
  State<DayDonationsScreen> createState() => _DayDonationsScreenState();
}

class _DayDonationsScreenState extends State<DayDonationsScreen> {
  bool _changed = false;

  Future<void> _donate() async {
    final created = await showDonationForm(
      context,
      widget.repo,
      widget.user,
      widget.mine,
    );
    if (created && mounted) {
      _changed = true;
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final completedDonations = widget.donations
        .where((d) => d.status == DonationStatus.completed)
        .toList();
    final totalAmount = completedDonations.fold<num>(
      0,
      (sum, d) => sum + (d.amount ?? 0),
    );
    final hasAnyCompletedAmount = completedDonations.any(
      (d) => d.amount != null,
    );
    final pendingCount = widget.donations
        .where((d) => d.status == DonationStatus.pendingReview)
        .length;
    final title = burmeseDayMonth(widget.date);

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'နောက်သို့',
            onPressed: () => Navigator.pop(context, _changed),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            if (widget.user.can('Donation.Create'))
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: _donate,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(
                    widget.user.isMonk ? 'ဆွမ်းစာရင်းအသစ်' : 'လှူဒါန်းရန်',
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ယနေ့ ကပ်လှူပြီးစီး အလှူငွေ',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                completedDonations.isEmpty &&
                                        widget.donations.isNotEmpty
                                    ? 'ကပ်လှူပြီးစီး မရှိသေးပါ'
                                    : (completedDonations.isNotEmpty &&
                                              !hasAnyCompletedAmount
                                          ? 'အလှူငွေ မသတ်မှတ်ထားပါ'
                                          : '${burmeseNumber(totalAmount)} ကျပ်'),
                                style:
                                    ((completedDonations.isEmpty &&
                                                    widget
                                                        .donations
                                                        .isNotEmpty) ||
                                                (completedDonations
                                                        .isNotEmpty &&
                                                    !hasAnyCompletedAmount)
                                            ? theme.textTheme.titleMedium
                                            : theme.textTheme.headlineSmall)
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontFeatures: [
                                            const FontFeature.tabularFigures(),
                                          ],
                                        ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${burmeseNumber(widget.donations.length)} ခု',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (widget.user.isMonk && pendingCount > 0)
                              Text(
                                'စောင့်ဆိုင်းဆဲ ${burmeseNumber(pendingCount)} ခု',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: dark
                                      ? const Color(0xFFFCD34D)
                                      : const Color(0xFF92400E),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.donations.isEmpty)
                    const EmptyStateView(
                      icon: Icons.event_available_outlined,
                      title: 'ဤရက်အတွင်း လှူဒါန်းမှု မရှိသေးပါ',
                      description:
                          'အခြားရက်ကို ရွေးချယ်ကြည့်ရှုနိုင်ပြီး လှူဒါန်းမှုအသစ် ထည့်သွင်းနိုင်ပါသည်။',
                    )
                  else
                    for (final donation in widget.donations)
                      DonationCard(
                        key: ValueKey(donation.id),
                        donation: donation,
                        repo: widget.repo,
                        user: widget.user,
                        mine: widget.mine,
                        statuses: widget.statuses,
                        onChanged: () {
                          _changed = true;
                          Navigator.pop(context, true);
                        },
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PendingDonationsScreen extends StatefulWidget {
  final DateTime month;
  final List<Donation> donations;
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;

  const PendingDonationsScreen({
    super.key,
    required this.month,
    required this.donations,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
  });

  @override
  State<PendingDonationsScreen> createState() => _PendingDonationsScreenState();
}

class _PendingDonationsScreenState extends State<PendingDonationsScreen> {
  late List<Donation> _items;
  int? _monasteryFilter;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _items = List<Donation>.from(widget.donations);
  }

  String _monasteryName(int monasteryId) {
    for (final m in widget.mine) {
      if (m.id == monasteryId) return m.name;
    }
    return 'ကျောင်းတိုက် ${burmeseNumber(monasteryId)}';
  }

  Future<void> _openDetail(Donation donation) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationDetailPage(
          donation: donation,
          repo: widget.repo,
          user: widget.user,
          mine: widget.mine,
          statuses: widget.statuses,
        ),
      ),
    );
    if (updated == true && mounted) {
      setState(() {
        _changed = true;
        _items.removeWhere((d) => d.id == donation.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final spaceIds = _items.map((d) => d.monasteryId).toSet().toList();
    final filtered = _monasteryFilter == null
        ? _items
        : _items.where((d) => d.monasteryId == _monasteryFilter).toList();

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'နောက်သို့',
            onPressed: () => Navigator.pop(context, _changed),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'စောင့်ဆိုင်းဆဲ အလှူများ (${burmeseNumber(_items.length)})',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                burmeseMonthYear(widget.month),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xFF3B2A0A)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: dark
                            ? const Color(0xFF5C430F)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'အတည်ပြုရန် စောင့်ဆိုင်းဆဲ ${burmeseNumber(_items.length)} ခု',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: dark
                                ? const Color(0xFFFCD34D)
                                : const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ကပ်လှူပြီးစီးမှသာ စုစုပေါင်းအလှူငွေတွင် ထည့်တွက်ပါမည်။',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: dark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (spaceIds.length > 1) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(
                              'အားလုံး (${burmeseNumber(_items.length)})',
                            ),
                            selected: _monasteryFilter == null,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setState(() => _monasteryFilter = null),
                          ),
                          for (final id in spaceIds) ...[
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(_monasteryName(id)),
                              selected: _monasteryFilter == id,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  setState(() => _monasteryFilter = id),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const EmptyStateView(
                      icon: Icons.check_circle_outline,
                      title: 'စောင့်ဆိုင်းဆဲ အလှူမရှိတော့ပါ',
                      description:
                          'ယခုလအတွက် စောင့်ဆိုင်းဆဲ အလှူအားလုံးကို စစ်ဆေးပြီးပါပြီ။',
                    )
                  else
                    for (final donation in filtered)
                      GestureDetector(
                        onTap: () => _openDetail(donation),
                        child: DonationCard(
                          key: ValueKey(donation.id),
                          donation: donation,
                          repo: widget.repo,
                          user: widget.user,
                          mine: widget.mine,
                          statuses: widget.statuses,
                          onChanged: () {
                            setState(() {
                              _changed = true;
                              _items.removeWhere((d) => d.id == donation.id);
                            });
                          },
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MonasteryBreakdownScreen extends StatefulWidget {
  final DateTime month;
  final CalendarSummary summary;
  final List<Donation> completedDonations;
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;

  const MonasteryBreakdownScreen({
    super.key,
    required this.month,
    required this.summary,
    required this.completedDonations,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
  });

  @override
  State<MonasteryBreakdownScreen> createState() =>
      _MonasteryBreakdownScreenState();
}

class _MonasteryBreakdownScreenState extends State<MonasteryBreakdownScreen> {
  static const _palette = [
    Color(0xFFD97706),
    Color(0xFF16A34A),
    Color(0xFF0284C7),
    Color(0xFF9333EA),
    Color(0xFFDC2626),
    Color(0xFF0D9488),
  ];

  int? _expandedMonasteryId;
  bool _changed = false;

  late final List<MonasteryBreakdown> _rows;

  @override
  void initState() {
    super.initState();
    if (widget.summary.monasteryBreakdown.isNotEmpty) {
      _rows = widget.summary.monasteryBreakdown;
    } else {
      // Fallback grouping if summary came from a test fixture without breakdown
      final grouped = <int, List<Donation>>{};
      for (final d in widget.completedDonations) {
        grouped.putIfAbsent(d.monasteryId, () => []).add(d);
      }
      _rows =
          grouped.entries.map((e) {
            final matched = widget.mine.where((m) => m.id == e.key).firstOrNull;
            return MonasteryBreakdown(
              monasterySpaceId: e.key,
              monasteryName:
                  matched?.name ?? 'ကျောင်းတိုက် ${burmeseNumber(e.key)}',
              completedCount: e.value.length,
              completedAmount: e.value.fold<num>(
                0,
                (sum, d) => sum + (d.amount ?? 0),
              ),
            );
          }).toList()..sort(
            (a, b) => b.completedAmount.compareTo(a.completedAmount),
          );
    }
    if (_rows.isNotEmpty) {
      _expandedMonasteryId = _rows.first.monasterySpaceId;
    }
  }

  Future<void> _openDetail(Donation donation) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DonationDetailPage(
          donation: donation,
          repo: widget.repo,
          user: widget.user,
          mine: widget.mine,
          statuses: widget.statuses,
        ),
      ),
    );
    if (updated == true && mounted) {
      _changed = true;
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final greenBg = dark ? const Color(0xFF143521) : const Color(0xFFDCFCE7);
    final greenText = dark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
    final grandTotal = _rows.fold<num>(0, (s, r) => s + r.completedAmount);
    final grandCount = _rows.fold<int>(0, (s, r) => s + r.completedCount);

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'နောက်သို့',
            onPressed: () => Navigator.pop(context, _changed),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ကျောင်းတိုက်အလိုက် အလှူငွေ အသေးစိတ်',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                burmeseMonthYear(widget.month),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ကပ်လှူပြီးစီး စုစုပေါင်းအလှူငွေ',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: burmeseNumber(grandTotal),
                                            style: theme.textTheme.headlineSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  fontFeatures: [
                                                    const FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                          TextSpan(
                                            text: ' ကျပ်',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: greenBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'ကပ်လှူပြီး',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: greenText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${burmeseNumber(grandCount)} ခု',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: greenText,
                                      fontWeight: FontWeight.bold,
                                      fontFeatures: [
                                        const FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_rows.isNotEmpty && grandTotal > 0) ...[
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              height: 14,
                              child: Row(
                                children: [
                                  for (var i = 0; i < _rows.length; i++)
                                    if (_rows[i].completedAmount > 0)
                                      Expanded(
                                        flex: (_rows[i].completedAmount * 100)
                                            .round()
                                            .clamp(1, 100000000),
                                        child: Container(
                                          color: _palette[i % _palette.length],
                                        ),
                                      ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 6,
                            children: [
                              for (var i = 0; i < _rows.length; i++)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _palette[i % _palette.length],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${_rows[i].monasteryName} (${burmeseNumber((_rows[i].completedAmount / grandTotal * 100).round())}%)',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.user.isMonk
                        ? 'ကျောင်းတိုက်အလိုက် ဝင်ငွေခွဲခြမ်းစိတ်ဖြာချက် (${burmeseNumber(_rows.length)} ကျောင်း)'
                        : 'ကျောင်းတိုက်အလိုက် လှူဒါန်းမှု အသေးစိတ် (${burmeseNumber(_rows.length)} ကျောင်း)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_rows.isEmpty)
                    const EmptyStateView(
                      icon: Icons.bar_chart_outlined,
                      title: 'ယခုလအတွက် ကပ်လှူပြီးစီး အလှူမရှိသေးပါ',
                      description:
                          'အလှူများ ကပ်လှူပြီးစီး (Completed) ဖြစ်ပြီးပါက ကျောင်းတိုက်အလိုက် အသေးစိတ်ကို ဤနေရာတွင် ကြည့်ရှုနိုင်ပါမည်။',
                    )
                  else
                    for (var i = 0; i < _rows.length; i++)
                      _monasteryCard(
                        context,
                        row: _rows[i],
                        color: _palette[i % _palette.length],
                        grandTotal: grandTotal,
                        greenText: greenText,
                      ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'ကပ်လှူပြီးစီး (Completed) ဖြစ်ပြီးသော အလှူများ၏ ပမာဏကိုသာ စုစုပေါင်းအလှူငွေတွင် ထည့်တွက်ထားပါသည်။ စောင့်ဆိုင်းဆဲနှင့် ပယ်ဖျက်ပြီး အလှူများ မပါဝင်ပါ။',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _monasteryCard(
    BuildContext context, {
    required MonasteryBreakdown row,
    required Color color,
    required num grandTotal,
    required Color greenText,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pct = grandTotal > 0
        ? (row.completedAmount / grandTotal).clamp(0.0, 1.0)
        : 0.0;
    final pctInt = (pct * 100).round();
    final expanded = _expandedMonasteryId == row.monasterySpaceId;
    final items = widget.completedDonations
        .where((d) => d.monasteryId == row.monasterySpaceId)
        .toList();
    final monastery = widget.mine
        .where((m) => m.id == row.monasterySpaceId)
        .firstOrNull;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() {
              _expandedMonasteryId = expanded ? null : row.monasterySpaceId;
            }),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: color,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    row.monasteryName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (monastery != null &&
                                monastery.address.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Padding(
                                padding: const EdgeInsets.only(left: 18),
                                child: Text(
                                  monastery.address,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${burmeseNumber(row.completedAmount)} ကျပ်',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontFeatures: [
                                const FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ကပ်လှူပြီး ${burmeseNumber(row.completedCount)} ခု${grandTotal > 0 ? ' • ${burmeseNumber(pctInt)}%' : ''}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: greenText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (grandTotal > 0) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: scheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        expanded
                            ? 'အလှူမှတ်တမ်းများ ပိတ်ရန်'
                            : 'အလှူမှတ်တမ်းများ ကြည့်ရန် (${burmeseNumber(items.length)})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            Divider(height: 1, color: scheme.outlineVariant),
            Container(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: scheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _openDetail(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.donorName.isNotEmpty ? item.donorName : 'အလှူရှင်'} • ${item.typeLabel}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        dateLabel(
                                          item.pickup ??
                                              item.completed ??
                                              item.created,
                                        ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  item.amount != null
                                      ? '+${burmeseNumber(item.amount!)} ကျပ်'
                                      : '—',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: greenText,
                                    fontFeatures: [
                                      const FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
