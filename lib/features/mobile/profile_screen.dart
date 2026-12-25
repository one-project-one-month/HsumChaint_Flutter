import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/theme_controller.dart';
import 'package:go_router/go_router.dart';
import '../../core/navigation/app_routes.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import '../authentication/controllers/auth_controller.dart';
import 'common.dart';
import 'monasteries_screen.dart';

String _dash(dynamic value) {
  if (value == null) return '-';
  final str = value.toString().trim();
  return str.isEmpty ? '-' : str;
}

class ProfileScreen extends StatefulWidget {
  final MobileRepository repo;
  final AuthController auth;
  const ProfileScreen({super.key, required this.repo, required this.auth});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<List<Json>> future;
  bool busy = false;
  UserModel get user => widget.auth.currentUser.value!;
  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    future = Future.wait([
      widget.repo.getUserProfile(user.id),
      widget.repo.getUserSettings(user.id),
      if (user.isMonk) widget.repo.getMonkProfile(user.id),
    ]);
  }

  void _reload() => setState(_fetch);
  @override
  Widget build(BuildContext context) {
    return LoadView(
      future: future,
      retry: _reload,
      builder: (data) => RefreshIndicator(
        onRefresh: () async {
          _reload();
          await future;
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  child: Icon(Icons.person_outline, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _dash(data[0]['name']),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.isMonk ? 'သံဃာတော်' : 'အလှူရှင်',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const ThemeModeCard(),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'ပရိုဖိုင်အချက်အလက်',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: 'ပြင်ဆင်ရန်',
                      onPressed: busy ? null : () => _editProfile(data[0]),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.phone_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    title: const Text('ဖုန်းနံပါတ်'),
                    subtitle: Text(_dash(data[0]['phoneNumber'])),
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.email_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    title: const Text('အီးမေးလ်'),
                    subtitle: Text(_dash(data[0]['email'])),
                  ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.contact_phone_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    title: const Text('ဆက်သွယ်ရန်ဖုန်း'),
                    subtitle: Text(_dash(data[0]['contactPhoneNumber'])),
                  ),
                ],
              ),
            ),
            if (user.isMonk)
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: Text(
                        'သံဃာတော်၏ ကျောင်းတိုက်',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      trailing: IconButton(
                        tooltip: 'ကျောင်းတိုက်အချက်အလက်ပြင်ရန်',
                        onPressed: busy ? null : () => _editMonk(data[2]),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.temple_buddhist_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: const Text('ကျောင်းတိုက်အမည်'),
                      subtitle: Text(_dash(data[2]['monasteryName'])),
                    ),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.location_on_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: const Text('လိပ်စာ'),
                      subtitle: Text(_dash(data[2]['monasteryAddress'])),
                    ),
                  ],
                ),
              ),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'ပို့ဆောင်ချိန်နှင့် အသိပေးချိန်',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: 'အချိန်ပြင်ရန်',
                      onPressed: busy ? null : () => _editSettings(data[1]),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  const Divider(height: 1),
                  for (final entry in settingLabels.entries)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.access_time_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(entry.value),
                      subtitle: Text(
                        clockTimeLabel(
                          DateTime.tryParse(data[1][entry.key] ?? ''),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (busy) const LinearProgressIndicator(),
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('စကားဝှက် ပြောင်းရန်'),
                trailing: const Icon(Icons.chevron_right),
                onTap: busy
                    ? null
                    : () => context.push(AppRoutes.changePasswordPath),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: busy ? null : widget.auth.logout,
              icon: const Icon(Icons.logout),
              label: const Text('အကောင့်ထွက်ရန်'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(Future<void> Function() action) async {
    setState(() => busy = true);
    final ok = await runAction(context, action);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (ok) _fetch();
    });
  }

  Future<void> _editProfile(Json initial) async {
    final body = await editFields(
      context,
      'ပရိုဖိုင်အချက်အလက်',
      {
        'name': 'အမည်',
        'phoneNumber': 'ဖုန်းနံပါတ်',
        'email': 'အီးမေးလ်',
        'contactPhoneNumber': 'ဆက်သွယ်ရန်ဖုန်း',
      },
      initial: initial,
      requiredKeys: {'name', 'phoneNumber'},
    );
    if (body == null || !mounted) return;
    await _save(() async {
      final updated = {...initial, ...body};
      await widget.repo.updateUserProfile(updated);
      widget.auth.currentUser.value = UserModel.fromJson({
        ...updated,
        'accessToken': user.token,
        'refreshToken': user.refreshToken,
        'permissions': user.permissions,
      });
    });
  }

  Future<void> _editMonk(Json initial) async {
    final body = await editFields(
      context,
      'ကျောင်းတိုက်အချက်အလက်',
      {'monasteryName': 'ကျောင်းတိုက်အမည်', 'monasteryAddress': 'လိပ်စာ'},
      initial: initial,
      requiredKeys: {'monasteryName'},
    );
    if (body == null || !mounted) return;
    await _save(() async {
      await widget.repo.updateMonkProfile(user.id, body);
    });
  }

  Future<void> _editSettings(Json initial) async {
    final body = await showAppBottomSheet<Json>(
      context: context,
      title: 'ပို့ဆောင်ချိန်နှင့် အသိပေးချိန်',
      builder: (_) => _SettingsSheet(initial: initial),
    );
    if (body == null || !mounted) return;
    await _save(() async {
      await widget.repo.updateUserSettings(user.id, body);
    });
  }
}

const settingLabels = {
  'pickupTime': 'ဆွမ်းချိုင့် ကြိုယူမည့်အချိန်',
  'dropoffTime': 'ဆွမ်းချိုင့် ပြန်ပို့မည့်အချိန်',
  'pickupNotificationTime': 'ကြိုယူရန် အသိပေးချိန်',
  'dropoffNotificationTime': 'ပြန်ပို့ရန် အသိပေးချိန်',
};

class _SettingsSheet extends StatefulWidget {
  final Json initial;
  const _SettingsSheet({required this.initial});
  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late final values = {
    for (final key in settingLabels.keys)
      key: DateTime.tryParse(widget.initial[key] ?? ''),
  };

  String? _clockPayload(String key, DateTime? value) {
    if (value == null) return null;
    final original = DateTime.tryParse(widget.initial[key] ?? '');
    final year = original?.year ?? 2000;
    final month = original?.month ?? 1;
    final day = original?.day ?? 1;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${year.toString().padLeft(4, '0')}-${two(month)}-${two(day)}'
        'T${two(value.hour)}:${two(value.minute)}:00Z';
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in settingLabels.entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(entry.value),
          subtitle: Text(clockTimeLabel(values[entry.key])),
          trailing: IconButton(
            tooltip: 'ရှင်းရန်',
            icon: const Icon(Icons.clear),
            onPressed: () => setState(() => values[entry.key] = null),
          ),
          onTap: () async {
            final current = values[entry.key];
            final time = await showTimePicker(
              context: context,
              initialTime: current == null
                  ? const TimeOfDay(hour: 6, minute: 0)
                  : TimeOfDay(hour: current.hour, minute: current.minute),
              confirmText: 'ရွေးမည်',
            );
            if (time != null && mounted) {
              setState(
                () => values[entry.key] = DateTime(
                  2000,
                  1,
                  1,
                  time.hour,
                  time.minute,
                ),
              );
            }
          },
        ),
      const SizedBox(height: 16),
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
              onPressed: () {
                final pickup = values['pickupTime'],
                    dropoff = values['dropoffTime'];
                if (pickup != null &&
                    dropoff != null &&
                    (dropoff.hour * 60 + dropoff.minute) <
                        (pickup.hour * 60 + pickup.minute)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('ပြန်ပို့ချိန်ကို ပြန်စစ်ပါ။'),
                    ),
                  );
                  return;
                }
                Navigator.pop(context, {
                  for (final entry in values.entries)
                    entry.key: _clockPayload(entry.key, entry.value),
                });
              },
              child: const Text('သိမ်းရန်'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ],
  );
}

class ThemeModeCard extends StatelessWidget {
  const ThemeModeCard({super.key});
  static const _options = [
    (ThemeMode.system, 'စနစ်အတိုင်း', Icons.settings_brightness_outlined),
    (ThemeMode.light, 'နေ့အလင်း', Icons.light_mode_outlined),
    (ThemeMode.dark, 'ညမှောင်', Icons.dark_mode_outlined),
  ];

  Future<void> _select(
    BuildContext context,
    ThemeController controller,
    ThemeMode mode,
  ) async {
    try {
      await controller.setThemeMode(mode);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('အသွင်အပြင် သိမ်း၍ မရသေးပါ။')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : Get.put(ThemeController(), permanent: true);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'အသွင်အပြင်',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxWidth < 280 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20;
                return Obx(() {
                  if (compact) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (mode, label, icon) in _options)
                          ChoiceChip(
                            label: Text(label),
                            avatar: Icon(icon, size: 18),
                            selected: controller.themeMode == mode,
                            showCheckmark: false,
                            onSelected: (_) =>
                                _select(context, controller, mode),
                          ),
                      ],
                    );
                  }
                  return SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: [
                      for (final (mode, label, icon) in _options)
                        ButtonSegment<ThemeMode>(
                          value: mode,
                          icon: Icon(icon, size: 16),
                          label: Semantics(
                            label: label,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(label, maxLines: 1),
                            ),
                          ),
                        ),
                    ],
                    selected: {controller.themeMode},
                    onSelectionChanged: (selected) =>
                        _select(context, controller, selected.first),
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}
