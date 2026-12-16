import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
  late Future<CalendarSummary> _future;
  late Future<Donation?> _upcomingFuture;

  @override
  void initState() {
    super.initState();
    // Default to all Monastery Spaces (monasteryId == null).
    _fetch();
  }

  void _fetch() {
    _future = widget.repo.calendar(
      month,
      monasteryId: monasteryId,
      status: status,
    );
    _upcomingFuture = widget.repo.upcomingDonation(monasteryId: monasteryId);
  }

  void _reload() {
    setState(_fetch);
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

  Future<void> _donate() async {
    if (widget.mine.isEmpty) {
      context.go('/monasteries');
      return;
    }
    final changed = await showDonationForm(
      context,
      widget.repo,
      widget.user,
      widget.mine,
    );
    if (changed && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => LoadView(
    future: _future,
    retry: _reload,
    builder: (summary) => LayoutBuilder(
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
        final calendar = _calendar(summary, wide: wide);
        final agenda = Column(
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
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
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
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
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
                onChanged: _reload,
              ),
          ],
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
              LayoutBuilder(
                builder: (context, headerConstraints) {
                  final enlarged =
                      headerConstraints.maxWidth < 310 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20;
                  final titleBlock = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: enlarged ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'နေ့ရက်အလိုက် ဆွမ်းအလှူများ',
                        maxLines: enlarged ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                  final actionBtn = widget.user.can('Donation.Create')
                      ? TactileFeedbackWrapper(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                            onPressed: _donate,
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(
                              widget.user.isMonk
                                  ? 'ဆွမ်းစာရင်းအသစ်'
                                  : 'လှူဒါန်းရန်',
                            ),
                          ),
                        )
                      : null;
                  if (enlarged) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        titleBlock,
                        if (actionBtn != null) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: actionBtn,
                          ),
                        ],
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: titleBlock),
                      if (actionBtn != null) ...[
                        const SizedBox(width: 12),
                        actionBtn,
                      ],
                    ],
                  );
                },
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
              _heroSummaryCard(summary),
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
    ),
  );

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
      labelStyle: TextStyle(
        color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected ? scheme.primary : scheme.outlineVariant,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
        .where((d) => d['status'] == 0)
        .length;
    final pendingOnly = status == 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [const Color(0xFF3A2414), scheme.surface]
              : [const Color(0xFFFFF7ED), scheme.surface],
        ),
        borderRadius: BorderRadius.circular(18),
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
                      selectedMonastery == null
                          ? 'ကျောင်းတိုက်အားလုံး စုစုပေါင်းအလှူငွေ'
                          : '${selectedMonastery.name} • စုစုပေါင်း',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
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
                              text: burmeseNumber(summary.amount),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontFeatures: [
                                  const FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            TextSpan(
                              text: ' ကျပ်',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'ယခုလ',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${burmeseNumber(summary.count)} ခု',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontFeatures: [const FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(48, 40),
                ),
                onPressed: _filters,
                icon: const Icon(Icons.tune, size: 17),
                label: Text(
                  status != null || monasteryId != null
                      ? 'စစ်ထုတ်ထားသည်'
                      : 'စစ်ထုတ်ရန်',
                ),
              ),
              if (widget.user.isMonk)
                ActionChip(
                  avatar: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: pendingOnly
                          ? scheme.onPrimary
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                  label: Text(
                    'စောင့်ဆိုင်းဆဲ ${burmeseNumber(pendingCount)} ခု',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: pendingOnly
                          ? scheme.onPrimary
                          : (dark
                                ? const Color(0xFFFCD34D)
                                : const Color(0xFF92400E)),
                    ),
                  ),
                  backgroundColor: pendingOnly
                      ? scheme.primary
                      : (dark
                            ? const Color(0xFF3B2A0A)
                            : const Color(0xFFFEF3C7)),
                  side: BorderSide(
                    color: pendingOnly
                        ? scheme.primary
                        : (dark
                              ? const Color(0xFF5C430F)
                              : const Color(0xFFFDE68A)),
                  ),
                  onPressed: () => setState(() {
                    status = pendingOnly ? null : 0;
                    selectedDay = null;
                    _fetch();
                  }),
                ),
              if (status case final activeStatus? when activeStatus != 0)
                RemovableFilterChip(
                  label: donationStatusLabel(activeStatus, widget.statuses),
                  onDeleted: () => setState(() {
                    status = null;
                    _fetch();
                  }),
                ),
            ],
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(
                Icons.upcoming_outlined,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'လာမည့် ဆွမ်းအလှူ မရှိသေးပါ',
                  style: theme.textTheme.bodySmall?.copyWith(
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.upcoming_outlined,
                  size: 20,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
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
                          style: theme.textTheme.labelMedium?.copyWith(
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
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        ?monasteryName,
                        if (upcoming.donorName.isNotEmpty) upcoming.donorName,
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
            ],
          ),
        ),
      );
    },
  );

  Widget _calendar(CalendarSummary summary, {required bool wide}) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday % 7;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: month,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100, 12, 31),
                    );
                    if (picked != null && mounted) {
                      setState(() {
                        month = DateTime(picked.year, picked.month);
                        selectedDay = picked.day;
                        _fetch();
                      });
                    }
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: scheme.onSurface,
                  ),
                  child: Text(
                    burmeseMonthYear(month),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'ယခင်လ',
                onPressed: month.year == 2000 && month.month == 1
                    ? null
                    : () => _shift(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'နောက်လ',
                onPressed: month.year == 2100 && month.month == 12
                    ? null
                    : () => _shift(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 6),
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
                    MediaQuery.textScalerOf(context).scale(16) + 32;
                return Column(
                  children: [
                    Row(
                      children: [
                        for (final label in [
                          'နွေ',
                          'လာ',
                          'ဂါ',
                          'ဟူး',
                          'တေး',
                          'ကြာ',
                          'နေ',
                        ])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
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
                                  : _day(i - offset + 1, summary, wide: wide),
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

  Widget _day(int day, CalendarSummary summary, {required bool wide}) {
    final dayDonations = summary.days
        .where((d) => d['day'] == day)
        .expand((d) => d['donations'] as List? ?? [])
        .toList();
    final count = dayDonations.isNotEmpty
        ? dayDonations.length
        : summary.days
              .where((d) => d['day'] == day)
              .fold<int>(
                0,
                (v, d) => v + ((d['donationsCount'] as num?)?.toInt() ?? 0),
              );
    final hasPending = dayDonations.any((d) => d['status'] == 0);
    final hasConfirmed =
        dayDonations.any(
          (d) => d['status'] != 0 && d['status'] != 4 && d['status'] != 5,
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

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${burmeseDayMonth(DateTime(month.year, month.month, day))} · ${burmeseNumber(count)} လှူဒါန်းမှု',
      excludeSemantics: true,
      onTap: onTapDay,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: selected ? scheme.primary : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isToday && !selected ? scheme.primary : Colors.transparent,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTapDay,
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
    final totalAmount = widget.donations.fold<num>(
      0,
      (sum, d) => sum + (d.amount ?? 0),
    );
    final pendingCount = widget.donations.where((d) => d.status == 0).length;
    final title =
        '${burmeseDayMonth(widget.date)} ${toBurmeseDigits('${widget.date.year}')}';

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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: dark
                            ? [const Color(0xFF3A2414), scheme.surface]
                            : [const Color(0xFFFFF7ED), scheme.surface],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ယနေ့ စုစုပေါင်းအလှူငွေ',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${burmeseNumber(totalAmount)} ကျပ်',
                                style: theme.textTheme.headlineSmall?.copyWith(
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
