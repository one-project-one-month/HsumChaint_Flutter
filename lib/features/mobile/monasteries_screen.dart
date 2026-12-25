import 'package:flutter/material.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';
import 'donation_form.dart';
import 'monastery_detail_page.dart';
export 'monastery_detail_page.dart';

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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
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
                  hintText: 'ကျောင်းတိုက် သို့မဟုတ် မြို့နယ် ရှာရန်...',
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
                            'တာဝန်အဆင့်: ${roleDisplayName(invitation['spaceRoleName']?.toString())}',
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
          : LayoutBuilder(
              builder: (context, constraints) {
                final twoCols = constraints.maxWidth >= 720;
                final rowCount = twoCols
                    ? (_monasteries.length / 2).ceil()
                    : _monasteries.length;
                return ListView.builder(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: rowCount + 1,
                  itemBuilder: (context, index) {
                    if (index == rowCount) {
                      return BottomLoadingIndicator(isLoading: _isLoadingMore);
                    }
                    if (!twoCols) {
                      return _card(_monasteries[index]);
                    }
                    final left = _monasteries[index * 2];
                    final rightIndex = index * 2 + 1;
                    final right = rightIndex < _monasteries.length
                        ? _monasteries[rightIndex]
                        : null;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _card(left)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: right == null
                              ? const SizedBox.shrink()
                              : _card(right),
                        ),
                      ],
                    );
                  },
                );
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
                      ? 'အဖွဲ့ဝင် · ${roleDisplayName(current.roleName)}'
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
      await widget.repo.respondToInvitation(id, status);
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
      await widget.repo.createMonastery(values);
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) widget.onChanged();
  }
}
