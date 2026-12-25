import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/mobile_models.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';
import 'donation_form.dart';
import 'donation_widgets.dart';
export 'donation_widgets.dart';

class DonationsScreen extends StatefulWidget {
  final MobileRepository repo;
  final UserModel user;
  final List<Monastery> mine;
  final List<DonationStatusItem> statuses;
  final VoidCallback onChanged;
  const DonationsScreen({
    super.key,
    required this.repo,
    required this.user,
    required this.mine,
    this.statuses = const [],
    required this.onChanged,
  });
  @override
  State<DonationsScreen> createState() => _DonationsScreenState();
}

class _DonationsScreenState extends State<DonationsScreen> {
  final _scrollController = ScrollController();
  final List<Donation> _items = [];
  int? _nextCursor;
  bool _hasNextPage = true;
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  String? _error;
  int? monasteryId, status;
  bool _showBackToTop = false;
  int _columns = 1;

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
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      _loadMore();
    }
    final rows = (_items.length / _columns).ceil();
    final avgRowHeight = rows > 0
        ? (pos.maxScrollExtent + pos.viewportDimension) / rows
        : 0.0;
    final scrolledDonations = avgRowHeight > 0
        ? (pos.pixels / avgRowHeight) * _columns
        : 0.0;
    final shouldShow = _items.length > 3 && scrolledDonations >= 3.0;
    if (shouldShow != _showBackToTop) {
      setState(() => _showBackToTop = shouldShow);
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoadingInitial = true;
      _error = null;
      _showBackToTop = false;
    });
    try {
      final result = await widget.repo.donationsFeed(
        pageSize: 15,
        monasteryId: monasteryId,
        donorId: widget.user.isDonor ? int.parse(widget.user.id) : null,
        status: status,
      );
      if (!mounted) return;
      setState(() {
        _items.clear();
        _items.addAll(
          result.items.where(
            (d) => !widget.user.isMonk || d.status != DonationStatus.cancelled,
          ),
        );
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
    if (_isLoadingMore || !_hasNextPage || _nextCursor == null) return;
    setState(() => _isLoadingMore = true);
    try {
      final result = await widget.repo.donationsFeed(
        lastId: _nextCursor,
        pageSize: 15,
        monasteryId: monasteryId,
        donorId: widget.user.isDonor ? int.parse(widget.user.id) : null,
        status: status,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(
          result.items.where(
            (d) => !widget.user.isMonk || d.status != DonationStatus.cancelled,
          ),
        );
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

  Future<void> _reload() async {
    await _loadInitial();
    widget.onChanged();
  }

  Future<void> _create() async {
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

  Future<void> _filters() async {
    final result = await showDonationFilters(
      context,
      monasteries: widget.mine,
      monasteryId: monasteryId,
      status: status,
      statuses: widget.statuses,
      includeCancelled: !widget.user.isMonk,
      scopeLabel: 'အားလုံး',
    );
    if (result == null || !mounted) return;
    setState(() {
      monasteryId = result.$1;
      status = result.$2;
    });
    _loadInitial();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeading(
              title: widget.user.isMonk
                  ? 'အလှူစာရင်းများ'
                  : 'မိမိ၏ လှူဒါန်းမှုများ',
              description: 'အလှူမှတ်တမ်းနှင့် လက်ရှိအခြေအနေများ',
              action: !widget.user.isMonk && widget.user.can('Donation.Create')
                  ? FilledButton.icon(
                      onPressed: _create,
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('လှူဒါန်းရန်'),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _filters,
                  icon: const Icon(Icons.tune, size: 18),
                  label: Text(
                    monasteryId != null || status != null
                        ? 'စစ်ထုတ်ထားသည်'
                        : 'ကျောင်းတိုက်များ',
                  ),
                ),
                if (monasteryId != null)
                  for (final m in widget.mine.where((m) => m.id == monasteryId))
                    RemovableFilterChip(
                      label: m.name,
                      onDeleted: () {
                        setState(() => monasteryId = null);
                        _loadInitial();
                      },
                    ),
                if (status != null)
                  RemovableFilterChip(
                    label: donationStatusLabel(status!, widget.statuses),
                    onDeleted: () {
                      setState(() => status = null);
                      _loadInitial();
                    },
                  ),
              ],
            ),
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

    if (_error != null && _items.isEmpty) {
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

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _reload,
          child: _items.isEmpty
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    EmptyStateView(
                      icon: Icons.volunteer_activism_outlined,
                      title: 'လှူဒါန်းမှု မှတ်တမ်း မရှိသေးပါ',
                      description:
                          'ဆွမ်း သို့မဟုတ် ဝတ္ထုငွေ လှူဒါန်းမှုများကို ဤနေရာတွင် စာရင်းသွင်း ကြည့်ရှုနိုင်ပါသည်။',
                    ),
                  ],
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final twoCols = constraints.maxWidth >= 720;
                    _columns = twoCols ? 2 : 1;
                    final rowCount = twoCols
                        ? (_items.length / 2).ceil()
                        : _items.length;
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: rowCount + 1,
                      itemBuilder: (context, index) {
                        if (index == rowCount) {
                          return BottomLoadingIndicator(
                            isLoading: _isLoadingMore,
                          );
                        }
                        if (!twoCols) {
                          final d = _items[index];
                          return DonationCard(
                            key: ValueKey(d.id),
                            donation: d,
                            repo: widget.repo,
                            user: widget.user,
                            mine: widget.mine,
                            statuses: widget.statuses,
                            onChanged: _reload,
                          );
                        }
                        final left = _items[index * 2];
                        final rightIndex = index * 2 + 1;
                        final right = rightIndex < _items.length
                            ? _items[rightIndex]
                            : null;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: DonationCard(
                                key: ValueKey(left.id),
                                donation: left,
                                repo: widget.repo,
                                user: widget.user,
                                mine: widget.mine,
                                statuses: widget.statuses,
                                onChanged: _reload,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: right == null
                                  ? const SizedBox.shrink()
                                  : DonationCard(
                                      key: ValueKey(right.id),
                                      donation: right,
                                      repo: widget.repo,
                                      user: widget.user,
                                      mine: widget.mine,
                                      statuses: widget.statuses,
                                      onChanged: _reload,
                                    ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
        ),
        if (_showBackToTop)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.small(
              heroTag: null,
              tooltip: 'အပေါ်ဆုံးသို့ ပြန်သွားရန်',
              onPressed: () {
                _scrollController.jumpTo(0);
                if (_showBackToTop) {
                  setState(() => _showBackToTop = false);
                }
              },
              child: const Icon(Icons.arrow_upward),
            ),
          ),
      ],
    );
  }
}
