import 'package:flutter/material.dart';
import '../../presentation/widgets/app_logo.dart';
import '../../data/models/mobile_models.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';

class MonasteryDetails extends StatefulWidget {
  final MobileRepository repo;
  final Monastery monastery;
  const MonasteryDetails({
    super.key,
    required this.repo,
    required this.monastery,
  });
  @override
  State<MonasteryDetails> createState() => _MonasteryDetailsState();
}

class _MonasteryDetailsState extends State<MonasteryDetails> {
  late Monastery monastery = widget.monastery;
  final _scrollController = ScrollController();
  final List<Json> _members = [];
  List<SpaceRoleItem> _roles = [];
  int? _nextCursor;
  bool _hasNextPage = true;
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  String? _error;
  bool busy = false, changed = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    if (!monastery.isMember) {
      setState(() {
        _members.clear();
        _hasNextPage = false;
        _nextCursor = null;
        _isLoadingInitial = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _isLoadingInitial = true;
      _error = null;
    });
    try {
      final perms = await widget.repo.spacePermissions(monastery.id);
      final roles = await widget.repo.spaceRoles(monastery.id);
      if (!mounted) return;
      monastery = monastery.copyWith(spacePermissions: perms.toSet());
      _roles = roles;
      if (!monastery.hasSpacePermission('Space.ViewMembers')) {
        setState(() {
          _members.clear();
          _hasNextPage = false;
          _nextCursor = null;
          _isLoadingInitial = false;
        });
        return;
      }
      final result = await widget.repo.membersFeed(monastery.id, pageSize: 15);
      if (!mounted) return;
      setState(() {
        _members
          ..clear()
          ..addAll(result.items);
        _nextCursor = result.nextCursor;
        _hasNextPage = result.hasNextPage;
        _isLoadingInitial = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _isLoadingInitial = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (!monastery.hasSpacePermission('Space.ViewMembers') ||
        _isLoadingMore ||
        !_hasNextPage ||
        _nextCursor == null) {
      return;
    }
    setState(() => _isLoadingMore = true);
    try {
      final result = await widget.repo.membersFeed(
        monastery.id,
        lastId: _nextCursor,
        pageSize: 15,
      );
      if (!mounted) return;
      setState(() {
        _members.addAll(result.items);
        _nextCursor = result.nextCursor;
        _hasNextPage = result.hasNextPage;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
  }

  void _reload() => _loadInitial();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PopScope<bool>(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: AppHeaderTitle(title: monastery.name),
          leading: IconButton(
            tooltip: 'နောက်သို့',
            onPressed: busy ? null : () => Navigator.pop(context, changed),
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            if (monastery.hasSpacePermission('Space.Delete'))
              PopupMenuButton<String>(
                enabled: !busy,
                tooltip: 'နောက်ထပ် လုပ်ဆောင်ချက်များ',
                onSelected: (action) {
                  if (action == 'delete') _delete();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: scheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'ကျောင်းတိုက်ဖျက်ရန်',
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (monastery.address.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            monastery.address,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  if (monastery.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        monastery.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (monastery.hasSpacePermission('Space.Update') ||
                      monastery.hasSpacePermission('Space.InviteMember')) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (monastery.hasSpacePermission('Space.Update'))
                          OutlinedButton.icon(
                            onPressed: busy ? null : _edit,
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('ပြင်ဆင်ရန်'),
                          ),
                        if (monastery.hasSpacePermission('Space.InviteMember'))
                          FilledButton.icon(
                            onPressed: busy ? null : _invite,
                            icon: const Icon(
                              Icons.person_add_outlined,
                              size: 18,
                            ),
                            label: const Text('အဖွဲ့ဝင်ဖိတ်ရန်'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (busy) const LinearProgressIndicator(),
            Expanded(child: _buildMembersBody(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersBody(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_isLoadingInitial) {
      return const ShimmerSkeletonList();
    }

    if (_error != null && _members.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 48, color: scheme.error),
              const SizedBox(height: 16),
              Text(
                'အချက်အလက် ရယူ၍ မရသေးပါ',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('ပြန်လည် ကြိုးစားမည်'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: _members.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'အဖွဲ့ဝင်များ (၀)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                EmptyStateView(
                  icon: Icons.group_outlined,
                  title: monastery.hasSpacePermission('Space.ViewMembers')
                      ? 'အဖွဲ့ဝင် မရှိသေးပါ'
                      : 'အဖွဲ့ဝင်စာရင်း ကြည့်ရှုခွင့် မရှိပါ',
                  description: monastery.hasSpacePermission('Space.ViewMembers')
                      ? 'ကျောင်းတိုက်အတွက် အဖွဲ့ဝင်သစ်များ ဖိတ်ခေါ်နိုင်ပါသည်။'
                      : 'အဖွဲ့ဝင်စာရင်း ကြည့်ရှုခွင့်ရှိမှသာ ကြည့်ရှုနိုင်ပါသည်။',
                ),
              ],
            )
          : ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _members.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'အဖွဲ့ဝင်များ (${burmeseNumber(_members.length)}${_hasNextPage ? '+' : ''})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }
                if (index == _members.length + 1) {
                  return BottomLoadingIndicator(isLoading: _isLoadingMore);
                }
                final member = _members[index - 1];
                final isOwner =
                    member['isOwner'] == true || member['spaceRoleId'] == 1;
                final roleLabel = member['spaceRoleName']?.toString() ?? '';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          child: Icon(
                            isOwner ? Icons.spa_outlined : Icons.person_outline,
                            size: 20,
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
                                    member['userName'] ?? '',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (roleLabel.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isOwner
                                            ? scheme.primaryContainer
                                            : scheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: scheme.outlineVariant,
                                        ),
                                      ),
                                      child: Text(
                                        roleDisplayName(roleLabel),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: isOwner
                                                  ? scheme.onPrimaryContainer
                                                  : scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                              if ((member['phoneNumber'] ?? '')
                                  .toString()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.phone_outlined,
                                      size: 14,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      member['phoneNumber'] ?? '',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!isOwner &&
                            (monastery.hasSpacePermission(
                                  'Space.UpdateMemberRole',
                                ) ||
                                monastery.hasSpacePermission(
                                  'Space.RemoveMember',
                                )))
                          PopupMenuButton<String>(
                            enabled: !busy,
                            tooltip: 'လုပ်ဆောင်ချက်များ',
                            onSelected: (action) =>
                                _memberAction(member, action),
                            itemBuilder: (_) => [
                              if (monastery.hasSpacePermission(
                                'Space.UpdateMemberRole',
                              ))
                                PopupMenuItem(
                                  value: 'role',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.manage_accounts_outlined,
                                        size: 18,
                                        color: scheme.onSurface,
                                      ),
                                      const SizedBox(width: 10),
                                      const Text('တာဝန်အဆင့် ပြောင်းလဲရန်'),
                                    ],
                                  ),
                                ),
                              if (monastery.hasSpacePermission(
                                    'Space.UpdateMemberRole',
                                  ) &&
                                  monastery.hasSpacePermission(
                                    'Space.RemoveMember',
                                  ))
                                const PopupMenuDivider(),
                              if (monastery.hasSpacePermission(
                                'Space.RemoveMember',
                              ))
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.person_remove_outlined,
                                        size: 18,
                                        color: scheme.error,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'အဖွဲ့ဝင်စာရင်းမှ ပယ်ဖျက်မည်',
                                        style: TextStyle(color: scheme.error),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _mutate(Future<void> Function() action) async {
    setState(() => busy = true);
    final ok = await runAction(context, action);
    if (!mounted) return;
    setState(() {
      busy = false;
      if (ok) {
        changed = true;
      }
    });
    if (ok) {
      await _loadInitial();
    }
  }

  Future<void> _edit() async {
    final body = await editFields(
      context,
      'ကျောင်းတိုက်ပြင်ရန်',
      {
        'monasteryName': 'ကျောင်းတိုက်အမည်',
        'address': 'လိပ်စာ',
        'description': 'ဖော်ပြချက်',
      },
      initial: {
        'monasteryName': monastery.name,
        'address': monastery.address,
        'description': monastery.description,
      },
      requiredKeys: {'monasteryName'},
    );
    if (body == null || !mounted) return;
    await _mutate(() async {
      await widget.repo.updateMonastery(monastery.id, body);
      monastery = await widget.repo.getMonastery(monastery.id);
    });
  }

  Future<void> _delete() async {
    if (!await confirmAction(
          context,
          'ကျောင်းတိုက်အား အပြီးတိုင် ဖျက်မည်',
          message:
              '${monastery.name} ကို ဖျက်လိုက်ပါက အဖွဲ့ဝင်အားလုံး အသုံးပြုခွင့် ဆုံးရှုံးမည်ဖြစ်ပြီး အက်ပ်အတွင်း ပြန်လည်ရယူနိုင်မည် မဟုတ်ပါ။',
          confirmLabel: 'ကျောင်းတိုက်ကို ဖျက်မည်',
          destructive: true,
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    final ok = await runAction(context, () async {
      await widget.repo.deleteMonastery(monastery.id);
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context, true);
  }

  Future<void> _invite() async {
    final body = await showAppBottomSheet<Json>(
      context: context,
      title: 'အဖွဲ့ဝင်ဖိတ်ရန်',
      builder: (_) => _InviteSheet(roles: _roles),
    );
    if (body == null || !mounted) return;
    await _mutate(() async {
      await widget.repo.inviteMember(monastery.id, body);
    });
  }

  Future<void> _memberAction(Json member, String action) async {
    if (action == 'remove') {
      final memberName =
          '${member['userName'] ?? member['name'] ?? 'ဤအဖွဲ့ဝင်'}';
      if (!await confirmAction(
            context,
            'အဖွဲ့ဝင်စာရင်းမှ ပယ်ဖျက်မည်',
            message:
                '$memberName သည် ဤကျောင်းတိုက်သို့ ဝင်ရောက်အသုံးပြုခွင့် ဆုံးရှုံးပါမည်။',
            confirmLabel: 'အဖွဲ့ဝင်ကို ဖယ်ရှားမည်',
            destructive: true,
          ) ||
          !mounted) {
        return;
      }
      await _mutate(() async {
        await widget.repo.removeMember(monastery.id, member['userId']);
      });
    } else {
      final role = await showAppBottomSheet<int>(
        context: context,
        title: 'တာဝန်အဆင့် ရွေးချယ်ရန်',
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in _roles.where(
              (r) => r.name.toLowerCase() != 'owner',
            ))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(roleDisplayName(r.name)),
                trailing: member['spaceRoleId'] == r.id
                    ? Icon(
                        Icons.check,
                        color: Theme.of(sheetContext).colorScheme.primary,
                      )
                    : null,
                onTap: () => Navigator.pop(sheetContext, r.id),
              ),
          ],
        ),
      );
      if (role == null || !mounted) return;
      await _mutate(() async {
        await widget.repo.updateMemberRole(
          monastery.id,
          member['userId'],
          role,
        );
      });
    }
  }
}

const _multilineFieldKeys = {'address', 'monasteryAddress', 'description'};

Future<Json?> editFields(
  BuildContext context,
  String title,
  Map<String, String> labels, {
  Json initial = const {},
  Set<String> requiredKeys = const {},
}) => showAppBottomSheet<Json>(
  context: context,
  title: title,
  builder: (_) => _FieldsSheet(
    labels: labels,
    initial: initial,
    requiredKeys: requiredKeys,
  ),
);

class _FieldsSheet extends StatefulWidget {
  final Map<String, String> labels;
  final Json initial;
  final Set<String> requiredKeys;
  const _FieldsSheet({
    required this.labels,
    required this.initial,
    required this.requiredKeys,
  });
  @override
  State<_FieldsSheet> createState() => _FieldsSheetState();
}

class _FieldsSheetState extends State<_FieldsSheet> {
  final form = GlobalKey<FormState>();
  late final controllers = {
    for (final key in widget.labels.keys)
      key: TextEditingController(text: widget.initial[key]?.toString() ?? ''),
  };
  @override
  void dispose() {
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final key in widget.labels.keys)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              controller: controllers[key],
              minLines: _multilineFieldKeys.contains(key) ? 2 : 1,
              maxLines: _multilineFieldKeys.contains(key) ? 3 : 1,
              decoration: InputDecoration(labelText: widget.labels[key]),
              validator: (v) =>
                  widget.requiredKeys.contains(key) &&
                      v?.trim().isEmpty != false
                  ? 'ကျေးဇူးပြု၍ ဖြည့်စွက်ပေးပါ။'
                  : null,
            ),
          ),
        const SizedBox(height: 8),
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
                  if (form.currentState!.validate()) {
                    Navigator.pop(context, {
                      for (final entry in controllers.entries)
                        entry.key: entry.value.text.trim(),
                    });
                  }
                },
                child: const Text('သိမ်းရန်'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _InviteSheet extends StatefulWidget {
  final List<SpaceRoleItem> roles;
  const _InviteSheet({required this.roles});
  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final phone = TextEditingController();
  late int? role = assignableRoles.isEmpty ? null : assignableRoles.first.id;
  final form = GlobalKey<FormState>();

  List<SpaceRoleItem> get assignableRoles =>
      widget.roles.where((r) => r.name.toLowerCase() != 'owner').toList();
  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'ဖုန်းနံပါတ်'),
          validator: (v) =>
              v?.trim().isEmpty != false ? 'ကျေးဇူးပြု၍ ဖြည့်စွက်ပေးပါ။' : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: role,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'တာဝန်အဆင့်'),
          items: [
            for (final r in assignableRoles)
              DropdownMenuItem(
                value: r.id,
                child: Text(roleDisplayName(r.name)),
              ),
          ],
          validator: (v) => v == null ? 'ကျေးဇူးပြု၍ ဖြည့်စွက်ပေးပါ။' : null,
          onChanged: (v) => setState(() => role = v),
        ),
        const SizedBox(height: 24),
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
                  if (form.currentState!.validate()) {
                    Navigator.pop(context, {
                      'phoneNumber': phone.text.trim(),
                      'spaceRoleId': role,
                    });
                  }
                },
                child: const Text('ဖိတ်ကြားရန်'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
