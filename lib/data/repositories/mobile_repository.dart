import '../models/mobile_models.dart';
import '../services/api_service.dart';

class MobileRepository {
  final ApiService api;
  MobileRepository(this.api);
  Future<Json> call(
    String method,
    String path, {
    Json? body,
    Json? query,
  }) async {
    final response = await api.request(
      method,
      path,
      data: body,
      queryParameters: query,
    );
    return Json.from(response.data);
  }

  Future<Json> object(String path, {Json? query}) async =>
      Json.from((await call('GET', path, query: query))['data'] ?? {});

  Future<CursorPageData<Monastery>> monasteriesFeed({
    String keyword = '',
    bool mine = false,
    int? lastId,
    int pageSize = 15,
  }) async {
    final path = mine
        ? '/api/v1/monasteries/mine/feed'
        : keyword.trim().isEmpty
        ? '/api/v1/monasteries/feed'
        : '/api/v1/monasteries/search/feed';
    return CursorPageData.fromJson(
      await call(
        'GET',
        path,
        query: {
          'pageSize': pageSize,
          if (lastId != null && lastId > 0) 'lastId': lastId,
          if (!mine && keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
        },
      ),
      Monastery.fromJson,
    );
  }

  Future<List<String>> spacePermissions(int monasteryId) async {
    final res = await call('GET', '/api/v1/monasteries/$monasteryId/permissions');
    final list = res['data'] as List? ?? [];
    return list
        .map((e) => Json.from(e)['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }

  Future<List<SpaceRoleItem>> spaceRoles(int monasteryId) async {
    final res = await call('GET', '/api/v1/monasteries/$monasteryId/roles');
    final list = res['data'] as List? ?? [];
    return list.map((e) => SpaceRoleItem.fromJson(Json.from(e))).toList();
  }

  Future<List<Monastery>> allMine() async {
    final items = <Monastery>[];
    int? cursor;
    while (true) {
      final result = await monasteriesFeed(
        mine: true,
        lastId: cursor,
        pageSize: 50,
      );
      items.addAll(result.items);
      if (!result.hasNextPage || result.nextCursor == null) break;
      cursor = result.nextCursor;
    }
    return Future.wait(
      items.map((m) async {
        try {
          final perms = await spacePermissions(m.id);
          return m.copyWith(spacePermissions: perms.toSet());
        } catch (_) {
          return m;
        }
      }),
    );
  }

  Future<CursorPageData<Json>> membersFeed(
    int monasteryId, {
    int? lastId,
    int pageSize = 15,
  }) async => CursorPageData.fromJson(
    await call(
      'GET',
      '/api/v1/monasteries/$monasteryId/members/feed',
      query: {
        'pageSize': pageSize,
        if (lastId != null && lastId > 0) 'lastId': lastId,
      },
    ),
    (json) => json,
  );

  Future<CursorPageData<Donation>> donationsFeed({
    int? lastId,
    int pageSize = 15,
    int? monasteryId,
    int? donorId,
    int? status,
  }) async => CursorPageData.fromJson(
    await call(
      'GET',
      '/api/v1/donations/feed',
      query: {
        'pageSize': pageSize,
        if (lastId != null && lastId > 0) 'lastId': lastId,
        'monasterySpaceId': ?monasteryId,
        'donorId': ?donorId,
        'status': ?status,
      },
    ),
    Donation.fromJson,
  );

  Future<CursorPageData<Json>> notificationsFeed(
    int userId, {
    int? lastId,
    int pageSize = 15,
  }) async => CursorPageData.fromJson(
    await call(
      'GET',
      '/api/v1/user/$userId/notification/feed',
      query: {
        'pageSize': pageSize,
        if (lastId != null && lastId > 0) 'lastId': lastId,
      },
    ),
    (json) => json,
  );

  Future<CursorPageData<Json>> invitationsFeed(
    int userId, {
    int? lastId,
    int pageSize = 15,
  }) async => CursorPageData.fromJson(
    await call(
      'GET',
      '/api/v1/user/$userId/invitations/feed',
      query: {
        'pageSize': pageSize,
        if (lastId != null && lastId > 0) 'lastId': lastId,
      },
    ),
    (json) => json,
  );
  Future<CalendarSummary> calendar(
    DateTime month, {
    int? monasteryId,
    int? status,
  }) async => CalendarSummary.fromJson(
    await object(
      '/api/v1/donations/calendar',
      query: {
        'year': month.year,
        'month': month.month,
        'monasterySpaceId': ?monasteryId,
        'status': ?status,
      },
    ),
  );
  Future<void> donate(
    Json body, {
    bool manual = false,
    bool recurring = false,
  }) async {
    await call(
      'POST',
      '/api/v1/donations/${recurring ? 'recurring/' : ''}${manual ? 'manual' : 'request'}',
      body: body,
    );
  }

  Future<List<DonationStatusItem>> fetchStatuses() async {
    try {
      final res = await call('GET', '/api/v1/donations/statuses');
      final list = res['data'] as List? ?? [];
      return list
          .map((e) => DonationStatusItem.fromJson(Json.from(e)))
          .toList();
    } catch (_) {
      return [
        for (var i = 0; i < donationStatuses.length; i++)
          DonationStatusItem(
            id: i,
            name: 'Status$i',
            label: donationStatuses[i],
          ),
      ];
    }
  }

  Future<void> donationAction(int id, String action, {Json? body}) async {
    final method = switch (action) {
      'delete' => 'DELETE',
      'schedule' => 'PUT',
      'status' => 'PUT',
      _ => 'POST',
    };
    await call(
      method,
      '/api/v1/donations/$id${action == 'delete' ? '' : '/$action'}',
      body: body,
    );
  }

  Future<void> notification(int id, int userId, {bool delete = false}) async {
    await call(
      delete ? 'DELETE' : 'PATCH',
      '/api/v1/notifications/${delete ? 'delete' : 'read-noti'}',
      body: {'notificationId': id, 'userId': userId},
    );
  }
}
