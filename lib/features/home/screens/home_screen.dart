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
  int _unread = 0;
  static const tabs = [
    'calendar',
    'donations',
    'monasteries',
    'notifications',
    'profile',
  ];
  @override
  void initState() {
    super.initState();
    _mine = repo.allMine();
    _loadStatuses();
    _loadUnread();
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
    setState(() => _mine = repo.allMine());
    _loadStatuses();
    _loadUnread();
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
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final useFrost = !reduceMotion && !highContrast;
    final chromeSurface = useFrost
        ? theme.colorScheme.surface.withValues(alpha: 0.86)
        : theme.colorScheme.surface;
    final selected = index < 0 ? 0 : index;
    final content = LoadView(
      future: _mine,
      retry: _refresh,
      builder: (mine) => AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOutCubic,
        child: KeyedSubtree(
          key: ValueKey(widget.tab),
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
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
              onPressed: themeController.toggleTheme,
            );
          }),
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
                    const SizedBox(height: 20),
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
          : ClipRect(
              child: BackdropFilter(
                filter: useFrost
                    ? ImageFilter.blur(sigmaX: 14, sigmaY: 14)
                    : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: chromeSurface,
                    border: Border(
                      top: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                  ),
                  child: NavigationBar(
                    backgroundColor: Colors.transparent,
                    selectedIndex: selected,
                    onDestinationSelected: (value) =>
                        context.go('/${tabs[value]}'),
                    destinations: [
                      for (var i = 0; i < tabs.length; i++)
                        NavigationDestination(
                          tooltip: '',
                          icon: i == 3
                              ? Badge(
                                  isLabelVisible: _unread > 0,
                                  label: Text(toBurmeseDigits('$_unread')),
                                  child: Icon(icons[i]),
                                )
                              : Icon(icons[i]),
                          label: labels[i],
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
