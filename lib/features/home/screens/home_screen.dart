import 'dart:ui';
import '../../../presentation/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../data/models/mobile_models.dart';
import '../../../data/repositories/mobile_repository.dart';
import '../../../data/services/api_service.dart';
import '../../authentication/controllers/auth_controller.dart';
import '../../mobile/calendar_screen.dart';
import '../../mobile/donation_form.dart';
import '../../mobile/donations_screen.dart';
import '../../mobile/monasteries_screen.dart';
import '../../mobile/notifications_screen.dart';
import '../../mobile/profile_screen.dart';
import '../../mobile/common.dart';

class HomeScreen extends StatefulWidget {
  final String tab;
  const HomeScreen({super.key, this.tab = 'calendar'});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final auth = Get.find<AuthController>();
  late final repo = MobileRepository(Get.find<ApiService>());
  late Future<List<Monastery>> _mine;
  List<DonationStatusItem> _statuses = const [];
  List<Monastery> _loadedMine = const [];
  int _unread = 0;
  int _contentVersion = 0;
  static const tabs = [
    'calendar',
    'donations',
    'monasteries',
    'notifications',
    'profile',
  ];
  static const mobileTabs = ['calendar', 'donations', 'monasteries', 'profile'];
  @override
  void initState() {
    super.initState();
    _mine = _fetchMine();
    _loadStatuses();
    _loadUnread();
  }

  Future<List<Monastery>> _fetchMine() async {
    final list = await repo.allMine();
    _loadedMine = list;
    return list;
  }

  Future<void> _loadStatuses() async {
    final items = await repo.fetchStatuses();
    if (mounted) setState(() => _statuses = items);
  }

  Future<void> _loadUnread() async {
    final user = auth.currentUser.value;
    if (user == null) return;
    try {
      var count = 0;
      int? cursor;
      final userId = int.parse(user.id);
      while (true) {
        final result = await repo.notificationsFeed(
          userId,
          lastId: cursor,
          pageSize: 50,
        );
        count += result.items.where((n) => n['isRead'] != true).length;
        if (!result.hasNextPage || result.nextCursor == null) break;
        cursor = result.nextCursor;
      }
      if (mounted) setState(() => _unread = count);
    } catch (_) {
      /* Notification page exposes its own retry state. */
    }
  }

  void _refresh() {
    setState(() {
      _mine = _fetchMine();
      _contentVersion++;
    });
    _loadStatuses();
    _loadUnread();
  }

  Future<void> _openNotifications() async {
    final user = auth.currentUser.value;
    if (user == null) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 280),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        pageBuilder: (context, animation, secondaryAnimation) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'နောက်သို့',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
            ),
            title: const Text(
              'အသိပေးချက်များ',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: NotificationsScreen(
                  repo: repo,
                  userId: int.parse(user.id),
                  onChanged: _loadUnread,
                ),
              ),
            ),
          ),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (reduceMotion) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
    if (mounted) _loadUnread();
  }

  Future<void> _createDonation() async {
    final user = auth.currentUser.value;
    if (user == null || !user.can('Donation.Create')) return;
    final mine = _loadedMine.isNotEmpty ? _loadedMine : await _mine;
    if (!mounted) return;
    if (mine.isEmpty) {
      context.go('/monasteries');
      return;
    }
    final created = await showDonationForm(context, repo, user, mine);
    if (created && mounted) {
      setState(() => _contentVersion++);
      _loadUnread();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser.value;
    if (user == null) return const SizedBox.shrink();
    final index = tabs.indexOf(widget.tab);
    final labels = [
      user.isMonk ? 'ဆွမ်းဇယား' : 'ပြက္ခဒိန်',
      'လှူဒါန်းမှု',
      'ကျောင်းတိုက်',
      'အသိပေးချက်',
      'ပရိုဖိုင်',
    ];
    final icons = [
      Icons.calendar_month_outlined,
      Icons.volunteer_activism_outlined,
      Icons.temple_buddhist_outlined,
      Icons.notifications_outlined,
      Icons.person_outline,
    ];
    final mobileLabels = [
      user.isMonk ? 'ဆွမ်းဇယား' : 'ပြက္ခဒိန်',
      'လှူဒါန်းမှု',
      'ကျောင်းတိုက်',
      'ပရိုဖိုင်',
    ];
    final mobileIcons = [
      Icons.calendar_month_outlined,
      Icons.volunteer_activism_outlined,
      Icons.temple_buddhist_outlined,
      Icons.person_outline,
    ];
    final mobileActiveIcons = [
      Icons.calendar_month_rounded,
      Icons.volunteer_activism_rounded,
      Icons.temple_buddhist_rounded,
      Icons.person_rounded,
    ];
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final useFrost = !reduceMotion && !highContrast;
    final chromeSurface = useFrost
        ? theme.colorScheme.surface.withValues(alpha: 0.86)
        : theme.colorScheme.surface;
    final selected = index < 0 ? 0 : index;
    final mobileSelected = mobileTabs.indexOf(widget.tab);
    final isNotificationsTab = widget.tab == 'notifications';
    final content = LoadView(
      future: _mine,
      retry: _refresh,
      builder: (mine) => AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        switchInCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
        switchOutCurve: Curves.easeOut,
        transitionBuilder: (child, animation) {
          if (reduceMotion) return child;
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: KeyedSubtree(
          key: ValueKey('${widget.tab}-$_contentVersion'),
          child: switch (widget.tab) {
            'donations' => DonationsScreen(
              repo: repo,
              user: user,
              mine: mine,
              statuses: _statuses,
              onChanged: _loadUnread,
            ),
            'monasteries' => MonasteriesScreen(
              repo: repo,
              user: user,
              mine: mine,
              onChanged: _refresh,
            ),
            'notifications' => NotificationsScreen(
              repo: repo,
              userId: int.parse(user.id),
              onChanged: _loadUnread,
            ),
            'profile' => ProfileScreen(repo: repo, auth: auth),
            _ => CalendarScreen(
              repo: repo,
              user: user,
              mine: mine,
              statuses: _statuses,
              onChanged: _loadUnread,
            ),
          },
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        backgroundColor: chromeSurface,
        flexibleSpace: useFrost
            ? ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: const SizedBox.expand(),
                ),
              )
            : null,
        shape: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        title: const AppHeaderTitle(title: 'ဆွမ်းချိုင့်'),
        actions: [
          if (wide)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(user.name, style: theme.textTheme.bodyMedium),
            ),
          Obx(() {
            final themeController = Get.find<ThemeController>();
            final isDark = themeController.isDarkMode;
            return IconButton(
              tooltip: isDark
                  ? 'နေ့အလင်းသို့ ပြောင်းရန်'
                  : 'ညမှောင်သို့ ပြောင်းရန်',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                switchInCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Icon(
                  isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  key: ValueKey(isDark),
                ),
              ),
              onPressed: themeController.toggleTheme,
            );
          }),
          Semantics(
            selected: isNotificationsTab,
            label: _unread > 0
                ? 'အသိပေးချက်များ၊ မဖတ်ရသေးသော ${burmeseNumber(_unread)} ခု'
                : 'အသိပေးချက်များ',
            child: IconButton(
              tooltip: 'အသိပေးချက်များ',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              style: isNotificationsTab
                  ? IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                    )
                  : null,
              icon: Badge(
                isLabelVisible: _unread > 0,
                label: Text(toBurmeseDigits('$_unread')),
                child: Icon(
                  isNotificationsTab
                      ? Icons.notifications_rounded
                      : Icons.notifications_outlined,
                ),
              ),
              onPressed: _openNotifications,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Container(
                width: 216,
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    if (user.can('Donation.Create'))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: FilledButton.icon(
                          onPressed: _createDonation,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(
                            user.isMonk ? 'ဆွမ်းစာရင်းအသစ်' : 'လှူဒါန်းရန်',
                          ),
                        ),
                      ),
                    for (var i = 0; i < tabs.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 3,
                        ),
                        child: ListTile(
                          selected: selected == i,
                          selectedTileColor: theme.colorScheme.primaryContainer,
                          selectedColor: theme.colorScheme.onPrimaryContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: i == 3
                              ? Badge(
                                  isLabelVisible: _unread > 0,
                                  label: Text(toBurmeseDigits('$_unread')),
                                  child: Icon(icons[i], size: 22),
                                )
                              : Icon(icons[i], size: 22),
                          title: Text(labels[i]),
                          onTap: () => context.go('/${tabs[i]}'),
                        ),
                      ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            child: Icon(
                              user.isMonk
                                  ? Icons.spa_outlined
                                  : Icons.person_outline,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  user.isMonk ? 'သံဃာတော်' : 'အလှူရှင်',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: switch (widget.tab) {
                      'calendar' => 1120,
                      'donations' || 'monasteries' => 1040,
                      _ => 840,
                    },
                  ),
                  child: content,
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NotchedBottomNavBar(
              selectedIndex: mobileSelected,
              labels: mobileLabels,
              icons: mobileIcons,
              activeIcons: mobileActiveIcons,
              reduceMotion: reduceMotion,
              canCreate: user.can('Donation.Create'),
              createLabel: user.isMonk ? 'ဆွမ်းစာရင်းအသစ်' : 'လှူဒါန်းရန်',
              onTabSelected: (value) => context.go('/${mobileTabs[value]}'),
              onCreatePressed: _createDonation,
            ),
    );
  }
}

class NotchedBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final List<String> labels;
  final List<IconData> icons;
  final List<IconData> activeIcons;
  final bool reduceMotion;
  final bool canCreate;
  final String createLabel;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCreatePressed;

  const NotchedBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.labels,
    required this.icons,
    required this.activeIcons,
    required this.reduceMotion,
    required this.canCreate,
    required this.createLabel,
    required this.onTabSelected,
    required this.onCreatePressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final barFill = dark ? const Color(0xFF201A16) : scheme.surface;
    const pillHeight = 64.0;
    const fabSize = 56.0;
    const fabRise = 18.0;
    const bottomGap = 12.0;

    return SizedBox(
      height: pillHeight + fabRise + bottomGap + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 14,
            right: 14,
            bottom: bottomGap + bottomInset,
            height: pillHeight,
            child: CustomPaint(
              painter: _NotchedBarPainter(
                fillColor: barFill,
                borderColor: scheme.outlineVariant,
                shadowColor: dark
                    ? Colors.black.withValues(alpha: 0.52)
                    : const Color(0xFF261C15).withValues(alpha: 0.12),
                hasNotch: canCreate,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 2; i++)
                      Expanded(
                        child: NotchedBottomNavItem(
                          label: labels[i],
                          icon: icons[i],
                          activeIcon: activeIcons[i],
                          selected: selectedIndex == i,
                          reduceMotion: reduceMotion,
                          onTap: () => onTabSelected(i),
                        ),
                      ),
                    if (canCreate) const SizedBox(width: 74),
                    for (var i = 2; i < 4; i++)
                      Expanded(
                        child: NotchedBottomNavItem(
                          label: labels[i],
                          icon: icons[i],
                          activeIcon: activeIcons[i],
                          selected: selectedIndex == i,
                          reduceMotion: reduceMotion,
                          onTap: () => onTabSelected(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (canCreate)
            Positioned(
              bottom:
                  bottomGap + bottomInset + pillHeight - (fabSize - fabRise) + 2,
              child: Semantics(
                button: true,
                label: createLabel,
                excludeSemantics: true,
                child: Tooltip(
                  message: createLabel,
                  child: TactileFeedbackWrapper(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFB45309), Color(0xFFEA580C)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                (dark
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFF9A4A00))
                                    .withValues(alpha: dark ? 0.36 : 0.38),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onCreatePressed,
                          child: const SizedBox(
                            width: fabSize,
                            height: fabSize,
                            child: Center(
                              child: Icon(
                                Icons.add_rounded,
                                size: 28,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NotchedBottomNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  const NotchedBottomNavItem({
    super.key,
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);
    const curve = Cubic(0.22, 1.0, 0.36, 1.0);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.1 : 1.0,
                duration: animDuration,
                curve: curve,
                child: AnimatedSwitcher(
                  duration: animDuration,
                  switchInCurve: curve,
                  child: Icon(
                    selected ? activeIcon : icon,
                    key: ValueKey(selected),
                    size: 23,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: animDuration,
                  curve: curve,
                  style: (theme.textTheme.labelSmall ?? const TextStyle())
                      .copyWith(
                        fontSize: 11,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: color,
                      ),
                  child: Text(label, maxLines: 1),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: animDuration,
                curve: curve,
                width: selected ? 16 : 0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: selected ? scheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotchedBarPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final Color shadowColor;
  final bool hasNotch;

  const _NotchedBarPainter({
    required this.fillColor,
    required this.borderColor,
    required this.shadowColor,
    required this.hasNotch,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = (h / 2).clamp(20.0, 28.0);
    final cx = w / 2;

    final path = Path()
      ..moveTo(r, 0);

    if (hasNotch) {
      const notchHalf = 50.0;
      const notchDepth = 35.0;
      path
        ..lineTo(cx - notchHalf, 0)
        ..cubicTo(
          cx - notchHalf + 18,
          0,
          cx - 30,
          notchDepth,
          cx,
          notchDepth,
        )
        ..cubicTo(
          cx + 30,
          notchDepth,
          cx + notchHalf - 18,
          0,
          cx + notchHalf,
          0,
        );
    }

    path
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();

    // Soft floating elevation shadow
    canvas.drawShadow(path.shift(const Offset(0, 3)), shadowColor, 16, false);

    // Fill floating pill surface
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Subtle full pill contour border
    final strokePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _NotchedBarPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.hasNotch != hasNotch;
}
