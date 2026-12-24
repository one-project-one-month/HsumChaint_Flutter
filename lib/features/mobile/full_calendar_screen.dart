import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/utils/myanmar_date.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import 'calendar_screen.dart';
import 'common.dart';

class FullCalendarScreen extends StatefulWidget {
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;
  final DateTime initialMonth;
  final int? initialDay;
  final CalendarSummary? initialSummary;
  final int? monasteryId;
  final int? status;

  const FullCalendarScreen({
    super.key,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
    required this.initialMonth,
    this.initialDay,
    this.initialSummary,
    this.monasteryId,
    this.status,
  });

  @override
  State<FullCalendarScreen> createState() => _FullCalendarScreenState();
}

class _FullCalendarScreenState extends State<FullCalendarScreen> {
  late DateTime _month;
  late int _selectedDay;
  late Future<CalendarSummary> _future;
  bool _stale = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.initialMonth.year, widget.initialMonth.month);
    _selectedDay = widget.initialDay ?? _defaultDayFor(_month);
    if (widget.initialSummary != null) {
      _future = Future.value(widget.initialSummary!);
    } else {
      _fetch(markStale: false);
    }
  }

  int _defaultDayFor(DateTime m) {
    final now = myanmarToday();
    if (m.year == now.year && m.month == now.month) return now.day;
    return 1;
  }

  void _fetch({bool markStale = true}) {
    if (markStale) _stale = true;
    _future = widget.repo.calendar(
      _month,
      monasteryId: widget.monasteryId,
      status: widget.status,
    );
  }

  void _shift(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    if (next.year < 2000 || next.year > 2100) return;
    setState(() {
      _month = next;
      _selectedDay = _defaultDayFor(next);
      _fetch();
    });
  }

  Future<void> _pickMonth() async {
    final picked = await pickCalendarMonth(context, _month);
    if (picked == null || !mounted) return;
    if (picked.year == _month.year && picked.month == _month.month) return;
    setState(() {
      _month = DateTime(picked.year, picked.month);
      _selectedDay = _defaultDayFor(_month);
      _fetch();
    });
  }

  void _goToday() {
    final now = myanmarToday();
    final changedMonth = _month.year != now.year || _month.month != now.month;
    setState(() {
      _month = DateTime(now.year, now.month);
      _selectedDay = now.day;
      if (changedMonth) _fetch();
    });
  }

  Future<void> _openDayScreen(List<Donation> dayDonations) async {
    final date = DateTime(_month.year, _month.month, _selectedDay);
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
    if (changed == true && mounted) {
      _changed = true;
      setState(() => _fetch(markStale: false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selectedDate = DateTime(_month.year, _month.month, _selectedDay);
    final mmSelected = myanmarDateFromGregorian(selectedDate);
    final weekdayName = DateFormat.EEEE('my').format(selectedDate);
    final monasteryLabel = widget.monasteryId == null
        ? null
        : widget.mine
              .where((m) => m.id == widget.monasteryId)
              .firstOrNull
              ?.name;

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
          centerTitle: false,
          excludeHeaderSemantics: true,
          title: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (monasteryLabel != null)
                  Text(
                    monasteryLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (widget.status != null)
                  Text(
                    donationStatusLabel(widget.status!, widget.statuses),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      container: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              toBurmeseDigits('$_selectedDay'),
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontSize: 96,
                                fontWeight: FontWeight.bold,
                                // Padauk digits span about 1.35em.
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: _pickMonth,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        burmeseMonths[_month.month - 1],
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      Text(
                                        toBurmeseDigits('${_month.year}'),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    weekdayName,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mmSelected.fullLabel,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _goToday,
                          child: const Text('ယနေ့'),
                        ),
                        IconButton(
                          tooltip: 'ယခင်လ',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: _month.year == 2000 && _month.month == 1
                              ? null
                              : () => _shift(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        IconButton(
                          tooltip: 'နောက်လ',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: _month.year == 2100 && _month.month == 12
                              ? null
                              : () => _shift(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LoadView<CalendarSummary>(
                      future: _future,
                      retry: () => setState(() => _fetch(markStale: _stale)),
                      refreshingBuilder: (previous) =>
                          _buildBody(context, previous, refreshing: true),
                      builder: (summary) =>
                          _buildBody(context, summary, refreshing: false),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CalendarSummary summary, {
    required bool refreshing,
  }) {
    if (!refreshing) _stale = false;
    final hideData = refreshing && _stale;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = _month.weekday % 7;
    final dayDonations = hideData
        ? const <Donation>[]
        : donationsOnDay(
            summary,
            _selectedDay,
            includeCancelled: !widget.user.isMonk,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (refreshing)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -200) _shift(1);
            if (v > 200) _shift(-1);
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth / 7;
              final cellHeight =
                  MediaQuery.textScalerOf(context).scale(22) + 46;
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
                      for (final w in weekdays)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                w,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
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
                      key: ValueKey('${_month.year}-${_month.month}'),
                      children: [
                        for (
                          var i = 0;
                          i < ((offset + daysInMonth + 6) ~/ 7) * 7;
                          i++
                        )
                          SizedBox(
                            width: width,
                            height: cellHeight,
                            child: i < offset || i >= offset + daysInMonth
                                ? null
                                : _dayCircle(
                                    i - offset + 1,
                                    summary,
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
        if (!hideData) ...[
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _dayDetails(context, dayDonations),
        ],
      ],
    );
  }

  Widget _dayCircle(
    int day,
    CalendarSummary summary, {
    required bool hideData,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final cellDate = DateTime(_month.year, _month.month, day);
    final isToday = cellDate == todayDate;
    final isPast = cellDate.isBefore(todayDate);
    final isSelected = _selectedDay == day;

    final rawDonations = hideData
        ? const []
        : summary.days
              .where((d) => d['day'] == day)
              .expand((d) => d['donations'] as List? ?? [])
              .toList();
    final count = hideData
        ? 0
        : rawDonations.isNotEmpty
        ? rawDonations.length
        : summary.days
              .where((d) => d['day'] == day)
              .fold<int>(
                0,
                (v, d) => v + ((d['donationsCount'] as num?)?.toInt() ?? 0),
              );

    final statusCounts = <int, int>{};
    for (final s in trackedDonationStatuses) {
      final n = rawDonations.where((d) => d['status'] == s).length;
      if (n > 0) statusCounts[s] = n;
    }
    final hasCountOnly = count > 0 && rawDonations.isEmpty;

    final Color fillColor;
    final Color textColor;
    final BoxBorder? circleBorder;
    if (isToday) {
      fillColor = scheme.primary;
      textColor = scheme.onPrimary;
      circleBorder = null;
    } else if (isPast) {
      fillColor = dark ? scheme.surfaceContainerHighest : scheme.onSurface;
      textColor = dark ? scheme.onSurface : theme.scaffoldBackgroundColor;
      circleBorder = null;
    } else {
      fillColor = Colors.transparent;
      textColor = scheme.onSurface;
      circleBorder = Border.all(color: scheme.outline, width: 1.5);
    }

    final mm = myanmarDateFromGregorian(cellDate);
    final statusSummary = statusCounts.isNotEmpty
        ? statusCounts.entries
              .map(
                (e) =>
                    '${donationStatusLabel(e.key, widget.statuses)} ${burmeseNumber(e.value)} ခု',
              )
              .join('၊ ')
        : '${burmeseNumber(count)} လှူဒါန်းမှု';

    final semanticParts = [
      burmeseDayMonth(cellDate),
      mm.fullLabel,
      if (isToday) 'ယနေ့',
      if (isSelected) 'ရွေးချယ်ထားသည်',
      statusSummary,
    ];

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticParts.join(' · '),
      excludeSemantics: true,
      onTap: () => setState(() => _selectedDay = day),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => setState(() => _selectedDay = day),
        child: Column(
          children: [
            const SizedBox(height: 2),
            // Same height with or without the ring, so every row lines up.
            SizedBox(
              height: 42,
              child: Center(
                child: Container(
                  padding: isSelected
                      ? const EdgeInsets.all(2)
                      : EdgeInsets.zero,
                  decoration: isSelected
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: scheme.primary, width: 2),
                        )
                      : null,
                  child: Container(
                    width: isSelected ? 34 : 38,
                    height: isSelected ? 34 : 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: fillColor,
                      border: circleBorder,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        toBurmeseDigits('$day'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: textColor,
                          fontWeight: isSelected || isToday
                              ? FontWeight.bold
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (mm.isSabbath) ...[
              const SizedBox(height: 1),
              Text(
                mm.shortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
            ],
            const SizedBox(height: 2),
            if (statusCounts.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final s in statusCounts.keys)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: donationStatusColors(context, s).dot,
                      ),
                    ),
                ],
              )
            else if (hasCountOnly)
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }

  Widget _dayDetails(BuildContext context, List<Donation> dayDonations) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = DateTime(_month.year, _month.month, _selectedDay);
    final allStatusCounts = <int, int>{};
    for (var s = 0; s <= 5; s++) {
      final n = dayDonations.where((d) => d.status == s).length;
      if (n > 0) allStatusCounts[s] = n;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                burmeseDayMonth(date),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${burmeseNumber(dayDonations.length)} ခု',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (dayDonations.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'ဤရက်အတွင်း လှူဒါန်းမှု မရှိသေးပါ',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          for (final entry in allStatusCounts.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: donationStatusColors(context, entry.key).dot,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      donationStatusLabel(entry.key, widget.statuses),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    '${burmeseNumber(entry.value)} ခု',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          for (final d in dayDonations.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                _donationSummaryLine(d),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (dayDonations.length > 3)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Text(
                'နောက်ထပ် ${burmeseNumber(dayDonations.length - 3)} ခု',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _openDayScreen(dayDonations),
          child: const Text('ဤနေ့၏ အလှူစာရင်း ကြည့်ရန်'),
        ),
      ],
    );
  }

  String _donationSummaryLine(Donation d) {
    final typeTitle = d.type == 5 && d.customType.isNotEmpty
        ? d.customType
        : d.typeLabel;
    final pickup = d.pickup == null ? null : utcToMyanmar(d.pickup!);
    final schedule = pickup != null
        ? burmeseTime(pickup.hour, pickup.minute)
        : d.dropoff != null
        ? 'ပြန်ပို့: ${dateLabel(d.dropoff)}'
        : dateLabel(null);
    return [
      typeTitle,
      if (d.donorName.isNotEmpty) d.donorName,
      schedule,
    ].join(' · ');
  }
}
