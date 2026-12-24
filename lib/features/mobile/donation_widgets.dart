import 'package:flutter/material.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';

typedef _ActionMeta = ({String label, String? subtitle, IconData icon});

const Map<String, _ActionMeta> _donationActionMeta = {
  'detail': (
    label: 'အသေးစိတ် ကြည့်ရန်',
    subtitle: null,
    icon: Icons.visibility_outlined,
  ),
  'review': (
    label: 'လက်ခံရန် သို့မဟုတ် ငြင်းပယ်ရန်',
    subtitle: 'မှတ်ချက် ထည့်နိုင်သည်',
    icon: Icons.fact_check_outlined,
  ),
  'schedule': (
    label: 'ကြိုယူ/ပြန်ပို့ချိန် သတ်မှတ်ရန်',
    subtitle: null,
    icon: Icons.schedule_outlined,
  ),
  'complete': (
    label: 'ကပ်လှူပြီးကြောင်း မှတ်သားရန်',
    subtitle: 'မှတ်သားပြီးပါက ပြန်ပြင်၍ မရပါ',
    icon: Icons.check_circle_outline,
  ),
  'status': (
    label: 'အခြေအနေကို ပြင်ဆင်ရန်',
    subtitle: 'မှားယွင်းမှတ်သားမိပါက အသုံးပြုရန်',
    icon: Icons.sync_alt_outlined,
  ),
  'cancel': (
    label: 'အလှူကို ပယ်ဖျက်ရန်',
    subtitle: 'မှတ်တမ်း ဆက်လက်ကျန်ရှိမည်',
    icon: Icons.cancel_outlined,
  ),
  'delete': (
    label: 'မှတ်တမ်းကို အပြီးဖယ်ရှားရန်',
    subtitle: 'ပြန်လည်ရယူ၍ မရပါ',
    icon: Icons.delete_outline,
  ),
};

class _DonationMenuRow extends StatelessWidget {
  final _ActionMeta meta;
  final bool destructive;
  const _DonationMenuRow({required this.meta, this.destructive = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = destructive ? scheme.error : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(meta.icon, size: 18, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  meta.label,
                  style: theme.textTheme.bodyMedium?.copyWith(color: fg),
                ),
                if (meta.subtitle != null)
                  Text(
                    meta.subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: destructive
                          ? scheme.error.withValues(alpha: 0.85)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _confirmAccept(BuildContext context, Donation d) {
  final type = d.type == 5 && d.customType.isNotEmpty
      ? d.customType
      : d.typeLabel;
  final donor = d.donorName.trim();
  final prefix = donor.isEmpty ? '' : '$donor ၏ ';
  final notify = d.donorId != null ? ' အလှူရှင်ထံ အသိပေးပါမည်။' : '';
  return confirmAction(
    context,
    'ဤအလှူကို လက်ခံမည်လား။',
    message: '$prefix$type အလှူကို လက်ခံပါမည်။$notify',
    confirmLabel: 'လက်ခံမည်',
  );
}

Future<bool> _confirmDonationAction(
  BuildContext context,
  Donation d,
  String action,
) {
  final idText = toBurmeseDigits('${d.id}');
  return switch (action) {
    'delete' => confirmAction(
      context,
      'မှတ်တမ်းကို အပြီးဖယ်ရှားမည်လား။',
      message: 'အလှူမှတ်တမ်း $idText ကို အပြီးဖယ်ရှားပါမည်။ ပြန်လည်ရယူ၍ မရပါ။',
      confirmLabel: 'အပြီးဖယ်ရှားမည်',
      destructive: true,
    ),
    'cancel' => confirmAction(
      context,
      'ဤအလှူကို ပယ်ဖျက်မည်လား။',
      message:
          'အလှူမှတ်တမ်း $idText ကို ပယ်ဖျက်ပြီးအဖြစ် ပြောင်းပါမည်။ မှတ်တမ်းမှာ စာရင်းတွင် ဆက်လက်ကျန်ရှိပါမည်။',
      confirmLabel: 'အလှူကို ပယ်ဖျက်မည်',
    ),
    _ => confirmAction(
      context,
      'ကပ်လှူပြီးကြောင်း မှတ်သားမည်လား။',
      message:
          'အလှူမှတ်တမ်း $idText ကို ကပ်လှူပြီးစီးအဖြစ် မှတ်သားပါမည်။ နောက်ပိုင်းတွင် ပြန်ပြင်၍ မရပါ။',
      confirmLabel: 'မှတ်သားမည်',
    ),
  };
}

class DonationCard extends StatefulWidget {
  final Donation donation;
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;
  final VoidCallback onChanged;
  const DonationCard({
    super.key,
    required this.donation,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
    required this.onChanged,
  });
  @override
  State<DonationCard> createState() => _DonationCardState();
}

class _DonationCardState extends State<DonationCard> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final d = widget.donation;
    final matches = widget.mine.where((m) => m.id == d.monasteryId);
    final monastery = matches.isEmpty ? null : matches.first;
    final canReview = monastery?.hasSpacePermission('Donation.Review') == true;
    final canSchedule =
        monastery?.hasSpacePermission('Donation.Schedule') == true;
    final canCancel = monastery?.hasSpacePermission('Donation.Cancel') == true;
    final canDelete = monastery?.hasSpacePermission('Donation.Delete') == true;
    final primaryActions = <String>[
      'detail',
      if (canReview &&
          widget.user.can('Donation.Review') &&
          d.status == DonationStatus.pendingReview)
        'review',
      if (canSchedule &&
          widget.user.can('Donation.Schedule') &&
          (d.status == DonationStatus.pendingReview ||
              d.status == DonationStatus.accepted))
        'schedule',
      if (canSchedule &&
          widget.user.can('Donation.Schedule') &&
          (d.status == DonationStatus.accepted ||
              d.status == DonationStatus.scheduled))
        'complete',
      if ((canReview || canSchedule) &&
          (widget.user.can('Donation.Review') ||
              widget.user.can('Donation.Schedule')) &&
          d.status != DonationStatus.completed)
        'status',
    ];
    final destructiveActions = <String>[
      if ((canCancel || d.donorId?.toString() == widget.user.id) &&
          widget.user.can('Donation.Cancel') &&
          d.isActive)
        'cancel',
      if (canDelete &&
          widget.user.can('Donation.Delete') &&
          d.status != DonationStatus.completed)
        'delete',
    ];
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusLabel = donationStatusLabel(d.status, widget.statuses);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    d.type == 1
                        ? Icons.rice_bowl_outlined
                        : Icons.volunteer_activism_outlined,
                    color: scheme.onPrimaryContainer,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            d.type == 5 && d.customType.isNotEmpty
                                ? d.customType
                                : d.typeLabel,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          StatusBadge(status: d.status, label: statusLabel),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'အလှူမှတ်တမ်း ${toBurmeseDigits('${d.id}')}',
                        style: muted,
                      ),
                    ],
                  ),
                ),
                if (busy)
                  const SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: PopupMenuButton<String>(
                      tooltip: 'လုပ်ဆောင်ချက်များ',
                      constraints: const BoxConstraints(
                        minWidth: 220,
                        maxWidth: 320,
                      ),
                      onSelected: _action,
                      icon: Icon(
                        Icons.more_horiz,
                        color: scheme.onSurfaceVariant,
                      ),
                      itemBuilder: (_) => [
                        for (final key in primaryActions)
                          PopupMenuItem(
                            value: key,
                            child: _DonationMenuRow(
                              meta: _donationActionMeta[key]!,
                            ),
                          ),
                        if (destructiveActions.isNotEmpty)
                          const PopupMenuDivider(),
                        for (final key in destructiveActions)
                          PopupMenuItem(
                            value: key,
                            child: _DonationMenuRow(
                              meta: _donationActionMeta[key]!,
                              destructive: key == 'delete',
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (d.amount != null) ...[
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: burmeseNumber(d.amount!),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontFeatures: [const FontFeature.tabularFigures()],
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
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.person_outline,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    d.donorName.isEmpty ? 'အလှူရှင်' : d.donorName,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.temple_buddhist_outlined,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    monastery?.name ??
                        'ကျောင်းတိုက် အမှတ်စဉ် ${toBurmeseDigits('${d.monasteryId}')}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            if (d.quantity != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 17,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'အရေအတွက်: ${burmeseNumber(d.quantity!)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 12),
            if (d.pickup == null && d.dropoff == null)
              _scheduleLine(Icons.schedule_outlined, 'အချိန် မသတ်မှတ်ရသေးပါ')
            else ...[
              _scheduleLine(Icons.north_east, 'ကြိုယူ: ${dateLabel(d.pickup)}'),
              const SizedBox(height: 6),
              _scheduleLine(
                Icons.south_west,
                'ပြန်ပို့: ${dateLabel(d.dropoff)}',
              ),
            ],
            if (d.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  d.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ),
            if (d.status == DonationStatus.pendingReview &&
                canReview &&
                widget.user.can('Donation.Review')) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        foregroundColor: scheme.error,
                        side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.55),
                        ),
                      ),
                      onPressed: busy ? null : () => _action('reject'),
                      icon: const Icon(Icons.close, size: 18),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('ငြင်းပယ်မည်'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TactileFeedbackWrapper(
                      enabled: !busy,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: busy ? null : _quickAccept,
                        icon: const Icon(Icons.check, size: 18),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('လက်ခံမည်'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _quickAccept() async {
    if (!await _confirmAccept(context, widget.donation) || !mounted) return;
    setState(() => busy = true);
    final ok = await runAction(
      context,
      () => widget.repo.donationAction(
        widget.donation.id,
        'review',
        body: {'status': DonationStatus.accepted, 'note': ''},
      ),
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) widget.onChanged();
  }

  Widget _scheduleLine(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(
          icon,
          size: 15,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ],
  );

  Future<void> _action(String action) async {
    final d = widget.donation;
    Json? body;
    if (action == 'detail') {
      await showAppBottomSheet<void>(
        context: context,
        title: 'အလှူမှတ်တမ်း ${toBurmeseDigits('${d.id}')}',
        builder: (sheetContext) => LoadView(
          future: widget.repo.getDonation(d.id),
          retry: () {
            Navigator.pop(sheetContext);
            _action('detail');
          },
          builder: (json) => _DonationDetailContent(
            detail: Donation.fromJson(json),
            statuses: widget.statuses,
          ),
        ),
      );
      return;
    }
    if (action == 'status') {
      body = await showAppBottomSheet<Json>(
        context: context,
        title: 'အခြေအနေကို ပြင်ဆင်ရန်',
        builder: (_) => _UpdateStatusSheet(
          currentStatus: d.status,
          statuses: widget.statuses,
        ),
      );
      if (body == null || !mounted) return;
    } else if (action == 'review') {
      body = await showAppBottomSheet<Json>(
        context: context,
        title: 'အလှူမှတ်တမ်း စစ်ဆေးရန်',
        builder: (_) => const _ReviewSheet(),
      );
      if (body == null || !mounted) return;
    } else if (action == 'reject') {
      body = await showAppBottomSheet<Json>(
        context: context,
        title: 'အလှူကို ငြင်းပယ်ရန်',
        builder: (_) => _RejectSheet(hasExistingNote: d.note.trim().isNotEmpty),
      );
      if (body == null || !mounted) return;
    } else if (action == 'schedule') {
      final beforeNoon = d.type == 1;
      final pickup = await pickDateTime(
        context,
        initial: d.pickup,
        beforeNoonOnly: beforeNoon,
      );
      if (pickup == null || !mounted) return;
      final dropoff = await pickDateTime(
        context,
        initial: d.dropoff ?? pickup,
        beforeNoonOnly: beforeNoon,
      );
      if (dropoff == null || !mounted) return;
      if (dropoff.isBefore(pickup)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ပြန်ပို့ချိန်သည် ကြိုယူချိန်နောက် ဖြစ်ရပါမည်။'),
          ),
        );
        return;
      }
      body = {
        'pickupTime': pickup.toUtc().toIso8601String(),
        'dropoffTime': dropoff.toUtc().toIso8601String(),
      };
    } else {
      if (!await _confirmDonationAction(context, d, action) || !mounted) {
        return;
      }
    }
    setState(() => busy = true);
    final ok = await runAction(
      context,
      () => widget.repo.donationAction(
        d.id,
        action == 'reject' ? 'review' : action,
        body: body,
      ),
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) widget.onChanged();
  }
}

class _RejectSheet extends StatefulWidget {
  final bool hasExistingNote;
  const _RejectSheet({this.hasExistingNote = false});
  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final note = TextEditingController();
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: note,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'အကြောင်းရင်း (ရွေးချယ်နိုင်သည်)',
          ),
        ),
        if (widget.hasExistingNote) ...[
          const SizedBox(height: 8),
          Text(
            'အကြောင်းရင်း ထည့်သွင်းပါက လက်ရှိ မှတ်ချက်ကို အစားထိုးပါမည်။',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('မလုပ်တော့ပါ'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                onPressed: () => Navigator.pop(context, {
                  'status': DonationStatus.rejected,
                  'note': note.text.trim(),
                }),
                child: const Text('ငြင်းပယ်မည်'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet();
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  final note = TextEditingController();
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: note,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'ဆုတောင်းမေတ္တာ / မှတ်ချက်',
        ),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(context, {
                'status': DonationStatus.rejected,
                'note': note.text.trim(),
              }),
              child: const Text('ငြင်းပယ်မည်'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(context, {
                'status': DonationStatus.accepted,
                'note': note.text.trim(),
              }),
              child: const Text('လက်ခံမည်'),
            ),
          ),
        ],
      ),
    ],
  );
}

class _UpdateStatusSheet extends StatefulWidget {
  final int currentStatus;
  final List<DonationStatusItem> statuses;
  const _UpdateStatusSheet({
    required this.currentStatus,
    this.statuses = const [],
  });

  @override
  State<_UpdateStatusSheet> createState() => _UpdateStatusSheetState();
}

class _UpdateStatusSheetState extends State<_UpdateStatusSheet> {
  late int selectedStatus;
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.currentStatus;
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DropdownButtonFormField<int>(
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'အခြေအနေ အသစ်'),
        initialValue: selectedStatus,
        items: [
          for (final item
              in widget.statuses.isNotEmpty
                  ? widget.statuses
                  : defaultAccountStatusItems(isMonk: false))
            DropdownMenuItem(
              value: item.id,
              child: Text(item.label, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (val) {
          if (val != null) setState(() => selectedStatus = val);
        },
      ),
      const SizedBox(height: 16),
      TextField(
        controller: note,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'မှတ်ချက် (စိတ်ကြိုက်)'),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('မလုပ်တော့ပါ'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(context, {
                'status': selectedStatus,
                'note': note.text.trim(),
              }),
              child: const Text('ပြောင်းလဲမည်'),
            ),
          ),
        ],
      ),
    ],
  );
}

class _DonationDetailContent extends StatelessWidget {
  final Donation detail;
  final List<DonationStatusItem> statuses;
  const _DonationDetailContent({required this.detail, required this.statuses});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusLabel = donationStatusLabel(detail.status, statuses);
    final title = detail.type == 5 && detail.customType.isNotEmpty
        ? detail.customType
        : detail.typeLabel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            StatusBadge(status: detail.status, label: statusLabel),
          ],
        ),
        const SizedBox(height: 16),
        _DonationTimeline(status: detail.status, statuses: statuses),
        const SizedBox(height: 18),
        Divider(height: 1, color: scheme.outlineVariant),
        const SizedBox(height: 14),
        if (detail.donorName.isNotEmpty)
          _row(context, Icons.person_outline, 'အလှူရှင်', detail.donorName),
        if (detail.amount != null)
          _row(
            context,
            Icons.payments_outlined,
            'အလှူငွေ',
            '${burmeseNumber(detail.amount!)} ကျပ်',
          ),
        if (detail.quantity != null)
          _row(
            context,
            Icons.inventory_2_outlined,
            'အရေအတွက်',
            burmeseNumber(detail.quantity!),
          ),
        _row(
          context,
          Icons.north_east,
          'ကြိုယူချိန်',
          dateLabel(detail.pickup),
        ),
        _row(
          context,
          Icons.south_west,
          'ပြန်ပို့ချိန်',
          dateLabel(detail.dropoff),
        ),
        if (detail.completed != null)
          _row(
            context,
            Icons.check_circle_outline,
            'ပြီးစီးချိန်',
            dateLabel(detail.completed),
          ),
        if (detail.note.isNotEmpty)
          _row(context, Icons.notes_outlined, 'မှတ်ချက်', detail.note),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonationTimeline extends StatelessWidget {
  final int status;
  final List<DonationStatusItem> statuses;
  const _DonationTimeline({required this.status, this.statuses = const []});

  static const _stepIds = [
    DonationStatus.pendingReview,
    DonationStatus.accepted,
    DonationStatus.scheduled,
    DonationStatus.completed,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (status == DonationStatus.rejected ||
        status == DonationStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              status == DonationStatus.rejected
                  ? Icons.block_outlined
                  : Icons.cancel_outlined,
              size: 20,
              color: scheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                status == DonationStatus.rejected
                    ? 'ဤအလှူမှတ်တမ်းကို ငြင်းပယ်ထားပါသည်။'
                    : 'ဤအလှူမှတ်တမ်းကို ပယ်ဖျက်ထားပါသည်။',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final steps = [
      for (final id in _stepIds) donationStatusLabel(id, statuses),
    ];
    final currentStep = status.clamp(0, steps.length - 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 0
                            ? Colors.transparent
                            : (i <= currentStep
                                  ? scheme.primary
                                  : scheme.outlineVariant),
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= currentStep
                            ? scheme.primary
                            : scheme.surface,
                        border: Border.all(
                          color: i <= currentStep
                              ? scheme.primary
                              : scheme.outlineVariant,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: i < currentStep
                            ? Icon(
                                Icons.check,
                                size: 18,
                                color: scheme.onPrimary,
                              )
                            : Text(
                                toBurmeseDigits('${i + 1}'),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: i == currentStep
                                      ? scheme.onPrimary
                                      : scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == steps.length - 1
                            ? Colors.transparent
                            : (i < currentStep
                                  ? scheme.primary
                                  : scheme.outlineVariant),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  steps[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: i <= currentStep
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                    fontWeight: i == currentStep
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Full-screen donation detail page with 4-step timeline and direct status actions.
class DonationDetailPage extends StatefulWidget {
  final Donation donation;
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;
  const DonationDetailPage({
    super.key,
    required this.donation,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
  });

  @override
  State<DonationDetailPage> createState() => _DonationDetailPageState();
}

class _DonationDetailPageState extends State<DonationDetailPage> {
  late Future<Json> _future;
  bool _busy = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _future = widget.repo.getDonation(widget.donation.id);
  }

  void _reload() =>
      setState(() => _future = widget.repo.getDonation(widget.donation.id));

  Future<void> _runStatusAction(Donation d, String action, {Json? body}) async {
    Json? payload = body;
    if (action == 'status' && payload == null) {
      payload = await showAppBottomSheet<Json>(
        context: context,
        title: 'အခြေအနေကို ပြင်ဆင်ရန်',
        builder: (_) => _UpdateStatusSheet(
          currentStatus: d.status,
          statuses: widget.statuses,
        ),
      );
      if (payload == null || !mounted) return;
    } else if (action == 'review' && payload == null) {
      payload = await showAppBottomSheet<Json>(
        context: context,
        title: 'အလှူမှတ်တမ်း စစ်ဆေးရန်',
        builder: (_) => const _ReviewSheet(),
      );
      if (payload == null || !mounted) return;
    } else if (action == 'reject' && payload == null) {
      payload = await showAppBottomSheet<Json>(
        context: context,
        title: 'အလှူကို ငြင်းပယ်ရန်',
        builder: (_) => _RejectSheet(hasExistingNote: d.note.trim().isNotEmpty),
      );
      if (payload == null || !mounted) return;
    } else if (action == 'schedule') {
      final beforeNoon = d.type == 1;
      final pickup = await pickDateTime(
        context,
        initial: d.pickup,
        beforeNoonOnly: beforeNoon,
      );
      if (pickup == null || !mounted) return;
      final dropoff = await pickDateTime(
        context,
        initial: d.dropoff ?? pickup,
        beforeNoonOnly: beforeNoon,
      );
      if (dropoff == null || !mounted) return;
      if (dropoff.isBefore(pickup)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ပြန်ပို့ချိန်သည် ကြိုယူချိန်နောက် ဖြစ်ရပါမည်။'),
          ),
        );
        return;
      }
      payload = {
        'pickupTime': pickup.toUtc().toIso8601String(),
        'dropoffTime': dropoff.toUtc().toIso8601String(),
      };
    } else if (action == 'review' &&
        payload?['status'] == DonationStatus.accepted) {
      if (!await _confirmAccept(context, d) || !mounted) return;
    } else if (payload == null) {
      if (!await _confirmDonationAction(context, d, action) || !mounted) {
        return;
      }
    }

    setState(() => _busy = true);
    final ok = await runAction(
      context,
      () => widget.repo.donationAction(
        d.id,
        action == 'reject' ? 'review' : action,
        body: payload,
      ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) {
        _changed = true;
        _future = widget.repo.getDonation(d.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'နောက်သို့',
            onPressed: _busy ? null : () => Navigator.pop(context, _changed),
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            'အလှူမှတ်တမ်း ${toBurmeseDigits('${widget.donation.id}')}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: LoadView(
            future: _future,
            retry: _reload,
            builder: (json) {
              final detail = Donation.fromJson(json);
              final monastery = widget.mine
                  .where((m) => m.id == detail.monasteryId)
                  .firstOrNull;
              final canReview =
                  monastery?.hasSpacePermission('Donation.Review') == true &&
                  widget.user.can('Donation.Review');
              final canSchedule =
                  monastery?.hasSpacePermission('Donation.Schedule') == true &&
                  widget.user.can('Donation.Schedule');
              final canCancel =
                  (monastery?.hasSpacePermission('Donation.Cancel') == true ||
                      detail.donorId?.toString() == widget.user.id) &&
                  widget.user.can('Donation.Cancel');

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (_busy)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: LinearProgressIndicator(),
                        ),
                      Card(
                        margin: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: _DonationDetailContent(
                            detail: detail,
                            statuses: widget.statuses,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (canReview &&
                          detail.status == DonationStatus.pendingReview) ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 52),
                                  foregroundColor: scheme.error,
                                  side: BorderSide(
                                    color: scheme.error.withValues(alpha: 0.55),
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: _busy
                                    ? null
                                    : () => _runStatusAction(detail, 'reject'),
                                icon: const Icon(Icons.close, size: 18),
                                label: const Text('ငြင်းပယ်မည်'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TactileFeedbackWrapper(
                                enabled: !_busy,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () => _runStatusAction(
                                          detail,
                                          'review',
                                          body: {
                                            'status': DonationStatus.accepted,
                                            'note': '',
                                          },
                                        ),
                                  icon: const Icon(Icons.check, size: 18),
                                  label: const Text('လက်ခံမည်'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          if (canSchedule &&
                              (detail.status == DonationStatus.pendingReview ||
                                  detail.status == DonationStatus.accepted))
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _runStatusAction(detail, 'schedule'),
                              icon: Icon(
                                _donationActionMeta['schedule']!.icon,
                                size: 18,
                              ),
                              label: Text(
                                _donationActionMeta['schedule']!.label,
                              ),
                            ),
                          if (canSchedule &&
                              (detail.status == DonationStatus.accepted ||
                                  detail.status == DonationStatus.scheduled))
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _runStatusAction(detail, 'complete'),
                              icon: Icon(
                                _donationActionMeta['complete']!.icon,
                                size: 18,
                              ),
                              label: Text(
                                _donationActionMeta['complete']!.label,
                              ),
                            ),
                          if ((canReview || canSchedule) &&
                              detail.status != DonationStatus.completed)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _runStatusAction(detail, 'status'),
                              icon: Icon(
                                _donationActionMeta['status']!.icon,
                                size: 18,
                              ),
                              label: Text(_donationActionMeta['status']!.label),
                            ),
                        ],
                      ),
                      if (canCancel && detail.isActive) ...[
                        const SizedBox(height: 12),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            foregroundColor: scheme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: _busy
                              ? null
                              : () => _runStatusAction(detail, 'cancel'),
                          icon: Icon(
                            _donationActionMeta['cancel']!.icon,
                            size: 18,
                          ),
                          label: Text(_donationActionMeta['cancel']!.label),
                        ),
                      ],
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
