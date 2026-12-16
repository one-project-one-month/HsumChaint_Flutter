import '../../presentation/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';
import 'donation_form.dart';

class MonasteriesScreen extends StatefulWidget {
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final VoidCallback onChanged;
  const MonasteriesScreen({
    super.key,
    required this.repo,
    required this.user,
    required this.mine,
    required this.onChanged,
  });
  @override
  State<MonasteriesScreen> createState() => _MonasteriesScreenState();
}

class _MonasteriesScreenState extends State<MonasteriesScreen> {
  final search = TextEditingController();
  final _scrollController = ScrollController();
  late int section = widget.user.isMonk ? 1 : 0;
  String keyword = '';
  bool busy = false;

  final List<Monastery> _monasteries = [];
  final List<Json> _invitations = [];
  int? _nextCursor;
  bool _hasNextPage = true;
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    search.dispose();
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
    setState(() {
      _isLoadingInitial = true;
      _error = null;
    });
    try {
      if (section == 2) {
        final result = await widget.repo.invitationsFeed(
          int.parse(widget.user.id),
          pageSize: 15,
        );
        if (!mounted) return;
        setState(() {
          _invitations.clear();
          _invitations.addAll(result.items);
          _nextCursor = result.nextCursor;
          _hasNextPage = result.hasNextPage;
          _isLoadingInitial = false;
        });
      } else {
        final result = await widget.repo.monasteriesFeed(
          mine: section == 1,
          keyword: keyword,
          pageSize: 15,
        );
        if (!mounted) return;
        setState(() {
          _monasteries.clear();
          _monasteries.addAll(result.items);
          _nextCursor = result.nextCursor;
          _hasNextPage = result.hasNextPage;
          _isLoadingInitial = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _isLoadingInitial = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasNextPage || _nextCursor == null) return;
    setState(() => _isLoadingMore = true);
    try {
      if (section == 2) {
        final result = await widget.repo.invitationsFeed(
          int.parse(widget.user.id),
          lastId: _nextCursor,
          pageSize: 15,
        );
        if (!mounted) return;
        setState(() {
          _invitations.addAll(result.items);
          _nextCursor = result.nextCursor;
          _hasNextPage = result.hasNextPage;
          _isLoadingMore = false;
        });
      } else {
        final result = await widget.repo.monasteriesFeed(
          mine: section == 1,
          keyword: keyword,
          lastId: _nextCursor,
          pageSize: 15,
        );
        if (!mounted) return;
        setState(() {
          _monasteries.addAll(result.items);
          _nextCursor = result.nextCursor;
          _hasNextPage = result.hasNextPage;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  void _reload() => _loadInitial();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'ကျောင်းတိုက်များ',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (widget.user.isMonk && widget.user.can('Monastery.Create'))
                  FilledButton.icon(
                    onPressed: busy ? null : _create,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('အသစ်ဖန်တီးရန်'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('အားလုံး')),
                ButtonSegment(value: 1, label: Text('မိမိ')),
                ButtonSegment(value: 2, label: Text('ဖိတ်ကြားချက်')),
              ],
              selected: {section},
              onSelectionChanged: (v) {
                setState(() => section = v.first);
                _loadInitial();
              },
            ),
            if (section == 0) ...[
              const SizedBox(height: 12),
              TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText:
                      'ကျောင်းတိုက် အမည် သို့မဟုတ် မြို့နယ်ဖြင့် ရှာဖွေရန်...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: search,
                    builder: (context, value, _) {
                      if (value.text.isNotEmpty) {
                        return IconButton(
                          tooltip: 'ရှင်းလင်းရန်',
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            search.clear();
                            _search();
                          },
                        );
                      }
                      return IconButton(
                        tooltip: 'ရှာဖွေရန်',
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _search,
                      );
                    },
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      Expanded(child: _buildBody(context)),
    ],
  );

  Widget _buildBody(BuildContext context) {
    if (_isLoadingInitial) {
      return const ShimmerSkeletonList();
    }

    final hasData = section == 2
        ? _invitations.isNotEmpty
        : _monasteries.isNotEmpty;
    if (_error != null && !hasData) {
      final scheme = Theme.of(context).colorScheme;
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
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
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

    if (section == 2) {
      return RefreshIndicator(
        onRefresh: () => _loadInitial(),
        child: _invitations.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: const [
                  EmptyStateView(
                    icon: Icons.mark_email_unread_outlined,
                    title: 'ဖိတ်ကြားချက် မရှိသေးပါ',
                    description:
                        'ကျောင်းတိုက်များမှ အဖွဲ့ဝင် ဖိတ်ကြားလွှာများ မရှိသေးပါ။',
                  ),
                ],
              )
            : ListView.builder(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _invitations.length + 1,
                itemBuilder: (context, index) {
                  if (index == _invitations.length) {
                    return BottomLoadingIndicator(isLoading: _isLoadingMore);
                  }

                  final invitation = _invitations[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            invitation['monasterySpaceName'] ?? 'ကျောင်းတိုက်',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'တာဝန်အဆင့်: ${invitation['spaceRoleName'] ?? ''}',
                          ),
                          Text(
                            'ဖိတ်ကြားသူ: ${invitation['invitedByName'] ?? ''}',
                          ),
                          if (invitation['status'] == 0)
                            Wrap(
                              spacing: 8,
                              children: [
                                FilledButton(
                                  onPressed: busy
                                      ? null
                                      : () => _respond(invitation['id'], 1),
                                  child: const Text('လက်ခံရန်'),
                                ),
                                OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => _respond(invitation['id'], 2),
                                  child: const Text('ငြင်းပယ်ရန်'),
                                ),
                              ],
                            )
                          else
                            Text(
                              invitation['status'] == 1
                                  ? 'လက်ခံပြီး'
                                  : 'ငြင်းပယ်ပြီး',
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadInitial(),
      child: _monasteries.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                EmptyStateView(
                  icon: Icons.temple_buddhist_outlined,
                  title: section == 1
                      ? 'မိမိကျောင်းတိုက် မရှိသေးပါ'
                      : 'ကျောင်းတိုက် မတွေ့ရှိပါ',
                  description: section == 1
                      ? 'သံဃာတော်များ သို့မဟုတ် ကျောင်းစီမံခန့်ခွဲသူများထံမှ ဖိတ်ခေါ်ချက်ကို စောင့်ဆိုင်းပါ သို့မဟုတ် ကျောင်းတိုက်အသစ် ထည့်သွင်းပါ။'
                      : 'ကျောင်းတိုက်အမည် သို့မဟုတ် မြို့နယ်ဖြင့် အသစ်ရှာဖွေကြည့်ပါ။',
                  actionLabel:
                      (section == 1 &&
                          widget.user.isMonk &&
                          widget.user.can('Monastery.Create'))
                      ? 'ကျောင်းတိုက်အသစ်'
                      : null,
                  onAction:
                      (section == 1 &&
                          widget.user.isMonk &&
                          widget.user.can('Monastery.Create'))
                      ? _create
                      : null,
                ),
              ],
            )
          : ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _monasteries.length + 1,
              itemBuilder: (context, index) {
                if (index == _monasteries.length) {
                  return BottomLoadingIndicator(isLoading: _isLoadingMore);
                }
                return _card(_monasteries[index]);
              },
            ),
    );
  }

  void _search() {
    keyword = search.text.trim();
    _loadInitial();
  }

  Widget _card(Monastery m) {
    final joined = widget.mine.where((e) => e.id == m.id);
    final current = joined.isEmpty ? m : joined.first;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.temple_buddhist_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    m.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(m.address),
            if (m.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(m.description),
              ),
            if (current.isMember)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  (current.roleName ?? '').isNotEmpty
                      ? 'အဖွဲ့ဝင် · ${current.roleName}'
                      : 'အဖွဲ့ဝင်',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (widget.user.can('Donation.Create') || current.isMember) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (widget.user.can('Donation.Create'))
                    FilledButton(
                      onPressed: () async {
                        final changed = await showDonationForm(
                          context,
                          widget.repo,
                          widget.user,
                          widget.mine,
                          selected: current,
                        );
                        if (changed) widget.onChanged();
                      },
                      child: const Text('လှူဒါန်းရန်'),
                    ),
                  if (current.isMember)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MonasteryDetails(
                              repo: widget.repo,
                              monastery: current,
                            ),
                          ),
                        );
                        if (mounted) widget.onChanged();
                      },
                      child: const Text('အချက်အလက်နှင့် အဖွဲ့ဝင်များ'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _respond(int id, int status) async {
    setState(() => busy = true);
    final ok = await runAction(context, () async {
      await widget.repo.call(
        'POST',
        '/api/v1/monasteries/invitations/$id/respond',
        body: {'status': status},
      );
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) {
      _reload();
      widget.onChanged();
    }
  }

  Future<void> _create() async {
    final values = await editFields(
      context,
      'ကျောင်းတိုက်အသစ်',
      {
        'monasteryName': 'ကျောင်းတိုက်အမည်',
        'address': 'လိပ်စာ',
        'description': 'ဖော်ပြချက်',
      },
      requiredKeys: {'monasteryName'},
    );
    if (values == null || !mounted) return;
    setState(() => busy = true);
    final ok = await runAction(context, () async {
      await widget.repo.call('POST', '/api/v1/monasteries', body: values);
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) widget.onChanged();
  }
}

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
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
                      monastery.hasSpacePermission('Space.InviteMember') ||
                      monastery.hasSpacePermission('Space.Delete')) ...[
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
                        if (monastery.hasSpacePermission('Space.Delete'))
                          TextButton.icon(
                            onPressed: busy ? null : _delete,
                            style: TextButton.styleFrom(
                              foregroundColor: scheme.error,
                            ),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('ကျောင်းတိုက်ဖျက်ရန်'),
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
                  'အဖွဲ့ဝင်များ (0)',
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
                      'အဖွဲ့ဝင်များ (${_members.length}${_hasNextPage ? '+' : ''})',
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
                                        roleLabel,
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
                                const PopupMenuItem(
                                  value: 'role',
                                  child: Text('တာဝန်အဆင့် ပြောင်းလဲရန်'),
                                ),
                              if (monastery.hasSpacePermission(
                                'Space.RemoveMember',
                              ))
                                const PopupMenuItem(
                                  value: 'remove',
                                  child: Text('အဖွဲ့ဝင်စာရင်းမှ ပယ်ဖျက်မည်'),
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
      await widget.repo.call(
        'PATCH',
        '/api/v1/monasteries/${monastery.id}',
        body: body,
      );
      final data = await widget.repo.object(
        '/api/v1/monasteries/${monastery.id}',
      );
      monastery = Monastery.fromJson(data);
    });
  }

  Future<void> _delete() async {
    if (!await confirmAction(context, 'ကျောင်းတိုက်အား အပြီးတိုင် ဖျက်မည်') ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    final ok = await runAction(context, () async {
      await widget.repo.call('DELETE', '/api/v1/monasteries/${monastery.id}');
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
      await widget.repo.call(
        'POST',
        '/api/v1/monasteries/${monastery.id}/invitations',
        body: body,
      );
    });
  }

  Future<void> _memberAction(Json member, String action) async {
    if (action == 'remove') {
      if (!await confirmAction(context, 'အဖွဲ့ဝင်စာရင်းမှ ပယ်ဖျက်မည်') ||
          !mounted) {
        return;
      }
      await _mutate(() async {
        await widget.repo.call(
          'DELETE',
          '/api/v1/monasteries/${monastery.id}/members/${member['userId']}',
        );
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
                title: Text(r.name),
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
        await widget.repo.call(
          'PUT',
          '/api/v1/monasteries/${monastery.id}/members/${member['userId']}/role',
          body: {'spaceRoleId': role},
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
              DropdownMenuItem(value: r.id, child: Text(r.name)),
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
