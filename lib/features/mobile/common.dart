import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../core/utils/myanmar_date.dart';
import '../../data/models/mobile_models.dart';
import '../../data/services/api_service.dart';

/// Maps network, timeout, and API errors to user-friendly Burmese messages.
String friendlyError(Object error) {
  if (error is ApiFailure && error.message.trim().isNotEmpty) {
    return error.message;
  }
  if (error is TimeoutException) {
    return 'ချိတ်ဆက်မှု အချိန်ကုန်သွားပါသည်။ ထပ်မံ ကြိုးစားပေးပါ။';
  }
  if (error is SocketException) {
    return 'အင်တာနက် ချိတ်ဆက်မှု မရှိပါ။ ချိတ်ဆက်မှုကို စစ်ဆေးပေးပါ။';
  }
  if (error is DioException) {
    if (error.error is ApiFailure) {
      final api = error.error as ApiFailure;
      if (api.message.trim().isNotEmpty) return api.message;
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'ချိတ်ဆက်မှု အချိန်ကုန်သွားပါသည်။ ထပ်မံ ကြိုးစားပေးပါ။';
      case DioExceptionType.connectionError:
        return 'အင်တာနက် ချိတ်ဆက်မှု မရှိပါ။ ချိတ်ဆက်မှုကို စစ်ဆေးပေးပါ။';
      case DioExceptionType.badResponse:
        return 'ဆာဗာမှ အချက်အလက် ရယူ၍ မရပါ။ ထပ်မံ ကြိုးစားပေးပါ။';
      case DioExceptionType.cancel:
        return 'လုပ်ဆောင်ချက်ကို ပယ်ဖျက်လိုက်ပါသည်။';
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        break;
    }
  }
  return 'အချက်အလက် ရယူရာတွင် အမှားအယွင်း ဖြစ်ပွားပါသည်။ ထပ်မံ ကြိုးစားပေးပါ။';
}

const _burmeseDigits = ['၀', '၁', '၂', '၃', '၄', '၅', '၆', '၇', '၈', '၉'];

/// Full Burmese month names indexed 0 (January) through 11 (December).
const burmeseMonths = [
  'ဇန်နဝါရီ',
  'ဖေဖော်ဝါရီ',
  'မတ်',
  'ဧပြီ',
  'မေ',
  'ဇွန်',
  'ဇူလိုင်',
  'ဩဂုတ်',
  'စက်တင်ဘာ',
  'အောက်တိုဘာ',
  'နိုဝင်ဘာ',
  'ဒီဇင်ဘာ',
];

/// Converts ASCII digits 0-9 into Myanmar numerals ၀-၉.
String toBurmeseDigits(String input) {
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final code = input.codeUnitAt(i);
    if (code >= 48 && code <= 57) {
      buffer.write(_burmeseDigits[code - 48]);
    } else {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

/// Formats a numeric value with grouping commas and Myanmar numerals.
String burmeseNumber(num value) =>
    toBurmeseDigits(NumberFormat.decimalPattern().format(value));

/// Formats a plain calendar date as month and year in full Burmese (e.g. `ဒီဇင်ဘာ ၂၀၂၆`).
String burmeseMonthYear(DateTime date) =>
    '${burmeseMonths[date.month - 1]} ${toBurmeseDigits('${date.year}')}';

/// Formats a plain calendar date as day and month in full Burmese (e.g. `၁၂ ဒီဇင်ဘာ`).
String burmeseDayMonth(DateTime date) =>
    '${toBurmeseDigits('${date.day}')} ${burmeseMonths[date.month - 1]}';

/// Myanmar standard time offset from UTC.
const myanmarTimeOffset = Duration(hours: 6, minutes: 30);

/// Converts a UTC instant to Myanmar wall-clock time (UTC+06:30).
/// Use the returned fields for display and date comparisons only.
DateTime utcToMyanmar(DateTime instant) =>
    (instant.isUtc ? instant : instant.toUtc()).add(myanmarTimeOffset);

/// Converts a Myanmar wall-clock date and time into its UTC instant.
DateTime myanmarToUtc(DateTime wallClock) => DateTime.utc(
  wallClock.year,
  wallClock.month,
  wallClock.day,
  wallClock.hour,
  wallClock.minute,
  wallClock.second,
).subtract(myanmarTimeOffset);

/// Today's calendar date in Myanmar time, with no time-of-day component.
DateTime myanmarToday() {
  final now = utcToMyanmar(DateTime.now());
  return DateTime(now.year, now.month, now.day);
}

/// Respectful reminder that Burmese Buddhist monks do not consume food after noon.
const foodBeforeNoonMessage =
    'သံဃာတော်များ မွန်းလွဲ ၁၂:၀၀ နာရီနောက်ပိုင်း ဆွမ်းဘုဉ်းပေးလေ့မရှိသဖြင့် နံနက် ၁၂:၀၀ နာရီမတိုင်မီ အချိန်ကိုသာ ရွေးချယ်ပေးပါ။';

/// Formats a 24-hour clock value into natural Burmese 12-hour time (e.g. `နံနက် ၆:၀၀`, `ည ၈:၃၀`).
String burmeseTime(int hour, int minute) {
  final period = switch (hour) {
    < 12 => 'နံနက်',
    < 16 => 'နေ့လယ်',
    < 19 => 'ညနေ',
    _ => 'ည',
  };
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  final mm = minute.toString().padLeft(2, '0');
  return '$period ${toBurmeseDigits('$h12:$mm')}';
}

/// Formats a [TimeOfDay] in Burmese 12-hour format.
String timeOfDayLabel(TimeOfDay? time) =>
    time == null ? 'မသတ်မှတ်ရသေးပါ' : burmeseTime(time.hour, time.minute);

/// Formats a stored clock time (hour and minute as stored, no zone shift).
String clockTimeLabel(DateTime? value) =>
    value == null ? 'မသတ်မှတ်ရသေးပါ' : burmeseTime(value.hour, value.minute);

String dateLabel(DateTime? date) {
  if (date == null) return 'အချိန် မသတ်မှတ်ရသေးပါ';
  final local = utcToMyanmar(date);
  return '${toBurmeseDigits('${local.day}')} ${burmeseMonths[local.month - 1]} '
      '${toBurmeseDigits('${local.year}')} • ${burmeseTime(local.hour, local.minute)}';
}

/// Built-in space role display names. Custom roles keep their original name.
const burmeseRoleNames = {
  'owner': 'ကျောင်းထိုင်',
  'admin': 'စီမံခန့်ခွဲသူ',
  'editor': 'အယ်ဒီတာ',
  'viewer': 'ကြည့်ရှုသူ',
};

String roleDisplayName(String? roleName) {
  final name = roleName?.trim() ?? '';
  if (name.isEmpty) return '';
  return burmeseRoleNames[name.toLowerCase()] ?? name;
}

/// Reusable Shimmer Skeleton Card matching the Card theme shape
class ShimmerSkeletonCard extends StatelessWidget {
  const ShimmerSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.of(context).disableAnimations;
    final scheme = Theme.of(context).colorScheme;
    final baseColor = scheme.primaryContainer;
    final highlightColor = scheme.surface;

    Widget box({double? width, double height = 14, double radius = 6}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    Widget card = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                box(width: 32, height: 32, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      box(width: 140, height: 16),
                      const SizedBox(height: 6),
                      box(width: 90, height: 12),
                    ],
                  ),
                ),
                box(width: 50, height: 22, radius: 11),
              ],
            ),
            const SizedBox(height: 16),
            box(width: double.infinity, height: 12),
            const SizedBox(height: 8),
            box(width: 180, height: 12),
          ],
        ),
      ),
    );

    if (disableMotion) return card;

    return card
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(duration: 1200.ms, color: highlightColor);
  }
}

/// Reusable Skeleton List
class ShimmerSkeletonList extends StatelessWidget {
  final int count;
  const ShimmerSkeletonList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'အချက်အလက်များ ရယူနေပါသည်...',
    container: true,
    child: ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: const EdgeInsets.all(16),
      itemCount: count,
      itemBuilder: (_, index) => const ShimmerSkeletonCard(),
    ),
  );
}

/// Bottom Loading Spinner for Infinite Scroll Lists
class BottomLoadingIndicator extends StatelessWidget {
  final bool isLoading;
  const BottomLoadingIndicator({super.key, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    if (!isLoading) return const SizedBox(height: 24);
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

/// Accessible Rich Empty State View
class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Icon(icon, size: 34, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (description case final desc? when desc.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    desc,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
                if (actionLabel case final label? when onAction != null) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(label),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget emptyMessage(
  String text, {
  IconData icon = Icons.inbox_outlined,
  String? description,
}) => EmptyStateView(icon: icon, title: text, description: description);

class LoadView<T> extends StatefulWidget {
  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T data) builder;
  final Widget Function()? skeleton;
  final Widget Function(T previousData)? refreshingBuilder;

  const LoadView({
    super.key,
    required this.future,
    required this.retry,
    required this.builder,
    this.skeleton,
    this.refreshingBuilder,
  });

  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T> extends State<LoadView<T>> {
  T? _lastData;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: widget.future,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        _lastData = snapshot.data;
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        final previous = _lastData;
        if (widget.refreshingBuilder != null && previous != null) {
          return widget.refreshingBuilder!(previous);
        }
        return widget.skeleton?.call() ?? const ShimmerSkeletonList();
      }
      if (snapshot.hasError) {
        final scheme = Theme.of(context).colorScheme;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.cloud_off_outlined,
                      size: 34,
                      color: scheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'အချက်အလက် ရယူ၍ မရသေးပါ',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    friendlyError(snapshot.error ?? 'Unknown error'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: widget.retry,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('ပြန်လည် ကြိုးစားမည်'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return widget.skeleton?.call() ?? const ShimmerSkeletonList();
      }
      return widget.builder(snapshot.data as T);
    },
  );
}

Future<bool> confirmAction(
  BuildContext context,
  String title, {
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('မလုပ်တော့ပါ'),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    ) ??
    false;

Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('လုပ်ဆောင်ပြီးပါပြီ။')));
    }
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
    return false;
  }
}

Future<DateTime?> pickDateTime(
  BuildContext context, {
  DateTime? initial,
  bool beforeNoonOnly = false,
}) async {
  final current = initial == null
      ? utcToMyanmar(DateTime.now())
      : utcToMyanmar(initial);
  final date = await showDatePicker(
    context: context,
    initialDate: current,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100, 12, 31),
    confirmText: 'ရွေးမည်',
  );
  if (date == null || !context.mounted) return null;
  final initialTime = beforeNoonOnly && (initial == null || current.hour >= 12)
      ? const TimeOfDay(hour: 6, minute: 0)
      : TimeOfDay.fromDateTime(current);
  final time = await showTimePicker(
    context: context,
    initialTime: initialTime,
    confirmText: 'ရွေးမည်',
  );
  if (time == null || !context.mounted) return null;
  if (beforeNoonOnly && time.hour >= 12) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(foodBeforeNoonMessage)));
    return null;
  }
  return myanmarToUtc(
    DateTime(date.year, date.month, date.day, time.hour, time.minute),
  );
}

typedef DonationStatusColors = ({
  Color fill,
  Color text,
  Color border,
  Color dot,
  Color cell,
});

/// Shared status colours for badges, calendar dots, and day cell tints.
DonationStatusColors donationStatusColors(BuildContext context, int status) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final dark = theme.brightness == Brightness.dark;
  return switch (status) {
    DonationStatus.pendingReview =>
      dark
          ? (
              fill: const Color(0xFF3B2A0A),
              text: const Color(0xFFFCD34D),
              border: const Color(0xFF5C430F),
              dot: const Color(0xFFFBBF24),
              cell: const Color(0xFF3B2A0A),
            )
          : (
              fill: const Color(0xFFFEF3C7),
              text: const Color(0xFF92400E),
              border: const Color(0xFFFDE68A),
              dot: const Color(0xFFC26A05),
              cell: const Color(0xFFFEF3C7),
            ),
    DonationStatus.accepted =>
      dark
          ? (
              fill: const Color(0xFF0F2E24),
              text: const Color(0xFF6EE7B7),
              border: const Color(0xFF14513D),
              dot: const Color(0xFF6EE7B7),
              cell: const Color(0xFF0F2E24),
            )
          : (
              fill: const Color(0xFFECFDF5),
              text: const Color(0xFF065F46),
              border: const Color(0xFFA7F3D0),
              dot: const Color(0xFF059669),
              cell: const Color(0xFFECFDF5),
            ),
    DonationStatus.scheduled =>
      dark
          ? (
              fill: const Color(0xFF172554),
              text: const Color(0xFF93C5FD),
              border: const Color(0xFF1E3A8A),
              dot: const Color(0xFF60A5FA),
              cell: const Color(0xFF172554),
            )
          : (
              fill: const Color(0xFFEFF6FF),
              text: const Color(0xFF1E40AF),
              border: const Color(0xFFBFDBFE),
              dot: const Color(0xFF2563EB),
              cell: const Color(0xFFEFF6FF),
            ),
    DonationStatus.completed =>
      dark
          ? (
              fill: const Color(0xFF15803D),
              text: const Color(0xFFFFFFFF),
              border: const Color(0xFF22C55E),
              dot: const Color(0xFF16A34A),
              cell: const Color(0xFF14351F),
            )
          : (
              fill: const Color(0xFF166534),
              text: const Color(0xFFFFFFFF),
              border: const Color(0xFF166534),
              dot: const Color(0xFF166534),
              cell: const Color(0xFFDCFCE7),
            ),
    DonationStatus.rejected =>
      dark
          ? (
              fill: const Color(0xFF4A1526),
              text: const Color(0xFFFFA3B1),
              border: const Color(0xFF8A2A45),
              dot: const Color(0xFFCF90A2),
              cell: const Color(0xFF4A1526),
            )
          : (
              fill: const Color(0xFFFFE4E6),
              text: const Color(0xFF9F1239),
              border: const Color(0xFFFECDD3),
              dot: const Color(0xFFF45693),
              cell: const Color(0xFFFFE4E6),
            ),
    DonationStatus.cancelled =>
      dark
          ? (
              fill: const Color(0xFF292524),
              text: const Color(0xFFD6D3D1),
              border: const Color(0xFF57534E),
              dot: const Color(0xFF736D69),
              cell: const Color(0xFF292524),
            )
          : (
              fill: const Color(0xFFF5F5F4),
              text: const Color(0xFF44403C),
              border: const Color(0xFFD6D3D1),
              dot: const Color(0xFF44403C),
              cell: const Color(0xFFF5F5F4),
            ),
    _ => (
      fill: scheme.surfaceContainerHighest,
      text: scheme.onSurfaceVariant,
      border: scheme.outlineVariant,
      dot: scheme.onSurfaceVariant,
      cell: scheme.surfaceContainerHighest,
    ),
  };
}

/// Uses the backend donation status values.
class StatusBadge extends StatelessWidget {
  final int status;
  final String label;
  const StatusBadge({super.key, required this.status, required this.label});
  @override
  Widget build(BuildContext context) {
    final colors = donationStatusColors(context, status);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.fill,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(color: colors.text, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Native buttons retain keyboard activation and accessibility semantics.
class TactileFeedbackWrapper extends StatefulWidget {
  final Widget child;
  final bool enabled;
  const TactileFeedbackWrapper({
    super.key,
    required this.child,
    this.enabled = true,
  });
  @override
  State<TactileFeedbackWrapper> createState() => _TactileFeedbackWrapperState();
}

class _TactileFeedbackWrapperState extends State<TactileFeedbackWrapper> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: widget.enabled
          ? (_) {
              HapticFeedback.lightImpact();
              setState(() => pressed = true);
            }
          : null,
      onPointerUp: (_) => setState(() => pressed = false),
      onPointerCancel: (_) => setState(() => pressed = false),
      child: AnimatedScale(
        scale: pressed && widget.enabled && !reduceMotion ? .97 : 1,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A filter chip whose remove button is at least 44x44 with a Burmese tooltip.
class RemovableFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onDeleted;
  const RemovableFilterChip({
    super.key,
    required this.label,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) => InputChip(
    label: Text(label, overflow: TextOverflow.ellipsis),
    onDeleted: onDeleted,
    deleteIcon: const Icon(Icons.close, size: 18),
    deleteButtonTooltipMessage: 'စစ်ထုတ်မှု ဖယ်ရန်',
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}

/// A consistent page introduction that wraps actions on compact screens.
class PageHeading extends StatelessWidget {
  final String title, description;
  final Widget? action;
  const PageHeading({
    super.key,
    required this.title,
    required this.description,
    this.action,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final copy = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
      if (action case final actionWidget?) {
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [copy, const SizedBox(height: 16), actionWidget],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: copy),
            const SizedBox(width: 20),
            actionWidget,
          ],
        );
      }
      return copy;
    },
  );
}

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext sheetContext) builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (sheetContext) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(sheetContext).maybePop(),
    },
    child: Focus(
      autofocus: true,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(sheetContext).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'ပိတ်ရန်',
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            builder(sheetContext),
          ],
        ),
      ),
    ),
  ),
);

Future<(int?, int?)?> showDonationFilters(
  BuildContext context, {
  required List<Monastery> monasteries,
  required int? monasteryId,
  required int? status,
  List<DonationStatusItem> statuses = const [],
  bool includeCancelled = true,
  String title = 'ကျောင်းတိုက်များ',
  String scopeLabel = 'မိမိ၏ ကျောင်းတိုက်များ',
}) {
  var draftMonastery = monasteryId, draftStatus = status;
  return showModalBottomSheet<(int?, int?)>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(sheetContext).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: StatefulBuilder(
          builder: (context, update) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'ပိတ်ရန်',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  key: ValueKey('monastery-$draftMonastery'),
                  initialValue: draftMonastery ?? -1,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'ကျောင်းတိုက်'),
                  items: [
                    DropdownMenuItem(
                      value: -1,
                      child: Text(scopeLabel, overflow: TextOverflow.ellipsis),
                    ),
                    for (final monastery in monasteries)
                      DropdownMenuItem(
                        value: monastery.id,
                        child: Text(
                          monastery.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      update(() => draftMonastery = value == -1 ? null : value),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  key: ValueKey('status-$draftStatus'),
                  initialValue: draftStatus ?? -1,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'အခြေအနေ'),
                  items: [
                    const DropdownMenuItem(value: -1, child: Text('အားလုံး')),
                    for (final item
                        in (statuses.isNotEmpty
                                ? statuses
                                : defaultAccountStatusItems(
                                    isMonk: !includeCancelled,
                                  ))
                            .where(
                              (s) =>
                                  includeCancelled ||
                                  s.id != DonationStatus.cancelled,
                            ))
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      update(() => draftStatus = value == -1 ? null : value),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, (
                    draftMonastery,
                    draftStatus,
                  )),
                  child: const Text('ရလဒ်များ ပြရန်'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => update(() {
                    draftMonastery = null;
                    draftStatus = null;
                  }),
                  child: const Text('စစ်ထုတ်မှုများ ရှင်းရန်'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Legend of the four statuses drawn as calendar dots, shared by both calendars.
class CalendarStatusLegend extends StatelessWidget {
  final List<DonationStatusItem> statuses;
  const CalendarStatusLegend({super.key, this.statuses = const []});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: [
        for (final status in const [
          DonationStatus.pendingReview,
          DonationStatus.accepted,
          DonationStatus.scheduled,
          DonationStatus.completed,
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: donationStatusColors(context, status).dot,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  donationStatusLabel(status, statuses),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Line height that leaves room for the tails of Burmese digits above the dots.
double _calendarDateLineHeight(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(12) * 1.6;

/// Height of one calendar row, growing with the phone's text size.
double calendarDayCellHeight(BuildContext context) =>
    _calendarDateLineHeight(context) + 56;

/// Shared day cell for the month calendars: circle, Myanmar date and dots.
class CalendarDayCell extends StatelessWidget {
  final int day;
  final DateTime date;
  final bool isToday;
  final bool isPast;
  final bool isSelected;
  final int count;
  final Map<int, int> statusCounts;
  final bool hasCountOnly;
  final List<DonationStatusItem> statuses;
  final VoidCallback? onTap;

  const CalendarDayCell({
    super.key,
    required this.day,
    required this.date,
    required this.isToday,
    required this.isPast,
    required this.isSelected,
    required this.count,
    required this.statusCounts,
    required this.hasCountOnly,
    this.statuses = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final Color fillColor;
    final Color textColor;
    final BoxBorder? circleBorder;
    if (isToday) {
      fillColor = scheme.primary;
      textColor = scheme.onPrimary;
      circleBorder = null;
    } else if (isPast) {
      fillColor = scheme.surfaceContainerHighest;
      textColor = scheme.onSurface;
      circleBorder = null;
    } else {
      fillColor = Colors.transparent;
      textColor = scheme.onSurface;
      circleBorder = Border.all(color: scheme.outline, width: 1.5);
    }
    final mm = myanmarDateFromGregorian(date);
    final statusSummary = statusCounts.isNotEmpty
        ? statusCounts.entries
              .map(
                (e) =>
                    '${donationStatusLabel(e.key, statuses)} ${burmeseNumber(e.value)} ခု',
              )
              .join('၊ ')
        : '${burmeseNumber(count)} လှူဒါန်းမှု';
    final semanticParts = [
      burmeseDayMonth(date),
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
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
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
            // Shrinks only a full or new moon name too wide for a narrow phone.
            SizedBox(
              height: _calendarDateLineHeight(context),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  mm.shortLabel,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    fontWeight: mm.isSabbath
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: mm.isSabbath
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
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
}
