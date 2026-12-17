import 'package:flutter/material.dart';
import '../../data/models/mobile_models.dart';
import '../../data/repositories/mobile_repository.dart';
import 'common.dart';

class NotificationsScreen extends StatefulWidget {
  final MobileRepository repo;
  final int userId;
  final VoidCallback onChanged;
  final ValueChanged<String>? onNavigate;
  const NotificationsScreen({
    super.key,
    required this.repo,
    required this.userId,
    required this.onChanged,
    this.onNavigate,
  });
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _scrollController = ScrollController();
  final List<Json> _items = [];
  int? _nextCursor;
  bool _hasNextPage = true;
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  String? _error;
  bool busy = false;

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
    setState(() {
      _isLoadingInitial = true;
      _error = null;
    });
    try {
      final result = await widget.repo.notificationsFeed(
        widget.userId,
        pageSize: 15,
      );
      if (!mounted) return;
      setState(() {
        _items.clear();
        _items.addAll(result.items);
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
      final result = await widget.repo.notificationsFeed(
        widget.userId,
        lastId: _nextCursor,
        pageSize: 15,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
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

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'အသိပေးချက်များ',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              tooltip: 'အားလုံးဖျက်ရန်',
              onPressed: busy || _items.isEmpty ? null : _clear,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          ],
        ),
      ),
      if (busy) const LinearProgressIndicator(),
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

    return RefreshIndicator(
      onRefresh: _reload,
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: const [
                EmptyStateView(
                  icon: Icons.notifications_none_outlined,
                  title: 'အသိပေးချက် အသစ် မရှိပါ',
                  description:
                      'ဆွမ်းလှူဒါန်းမှုနှင့် ပတ်သက်သည့် အသိပေးချက်များ ရောက်ရှိလာပါက ဤနေရာတွင် ဖော်ပြပေးပါမည်။',
                ),
              ],
            )
          : ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _items.length + 1,
              itemBuilder: (context, index) {
                if (index == _items.length) {
                  return BottomLoadingIndicator(isLoading: _isLoadingMore);
                }

                final n = _items[index];
                final unread = n['isRead'] != true;
                final theme = Theme.of(context);
                final scheme = theme.colorScheme;
                final dark = theme.brightness == Brightness.dark;
                return Dismissible(
                  key: ValueKey(n['id']),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.delete_outline,
                      color: scheme.onErrorContainer,
                    ),
                  ),
                  confirmDismiss: (_) async {
                    if (busy ||
                        !await confirmAction(
                          context,
                          'အသိပေးချက်ဖျက်ရန်',
                          message: 'ဤအသိပေးချက်ကို စာရင်းမှ ဖယ်ရှားပါမည်။',
                          confirmLabel: 'ဖျက်မည်',
                          destructive: true,
                        ) ||
                        !context.mounted) {
                      return false;
                    }
                    return runAction(
                      context,
                      () => widget.repo.notification(
                        n['id'],
                        widget.userId,
                        delete: true,
                      ),
                    );
                  },
                  onDismissed: (_) {
                    setState(() {
                      _items.removeAt(index);
                    });
                    widget.onChanged();
                  },
                  child: Card(
                    color: unread
                        ? scheme.primaryContainer.withValues(
                            alpha: dark ? 0.28 : 0.35,
                          )
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: unread
                            ? scheme.primary.withValues(alpha: 0.40)
                            : scheme.outlineVariant,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: unread
                              ? scheme.primaryContainer
                              : scheme.surfaceContainerHighest.withValues(
                                  alpha: 0.6,
                                ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          unread
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_none,
                          size: 20,
                          color: unread
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      title: Text(
                        toBurmeseDigits(n['message'] ?? ''),
                        style: TextStyle(
                          fontWeight: unread
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          dateLabel(DateTime.tryParse(n['createdAt'] ?? '')),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      trailing: unread
                          ? Semantics(
                              label: 'မဖတ်ရသေးပါ',
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                      onTap: busy
                          ? null
                          : () async {
                              if (n['isRead'] != true) {
                                setState(() => busy = true);
                                final ok = await runAction(
                                  context,
                                  () => widget.repo.notification(
                                    n['id'],
                                    widget.userId,
                                  ),
                                );
                                if (!mounted) return;
                                setState(() => busy = false);
                                if (ok) {
                                  setState(() {
                                    n['isRead'] = true;
                                  });
                                  widget.onChanged();
                                }
                              }
                              if (!mounted) return;
                              widget.onNavigate?.call(_destinationFor(n));
                            },
                    ),
                  ),
                );
              },
            ),
    );
  }

  String _destinationFor(Json n) {
    final typeInt = n['type'] is int
        ? n['type'] as int
        : int.tryParse('${n['type'] ?? ''}');
    if (typeInt == 0) return '/monasteries';
    if (typeInt == 1 || typeInt == 3) return '/donations';

    final type = '${n['type'] ?? ''}'.toLowerCase();
    final msg = '${n['message'] ?? ''}'.toLowerCase();
    if (n['monasterySpaceId'] != null ||
        n['invitationId'] != null ||
        type.contains('monastery') ||
        type.contains('invitation') ||
        msg.contains('ကျောင်းတိုက်') ||
        msg.contains('ဖိတ်ကြား')) {
      return '/monasteries';
    }
    return '/donations';
  }

  Future<void> _clear() async {
    if (!await confirmAction(
          context,
          'အသိပေးချက်အားလုံး ဖျက်ရန်',
          message: 'အသိပေးချက်အားလုံးကို စာရင်းမှ ဖယ်ရှားပါမည်။',
          confirmLabel: 'ဖျက်မည်',
          destructive: true,
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    final ok = await runAction(context, () async {
      await widget.repo.clearNotifications(widget.userId);
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) {
      _reload();
    }
  }
}
