import 'package:flutter/foundation.dart';
import '../models/mobile_models.dart';
import '../services/api_service.dart';

class MobileRepository {
  final ApiService api;
  MobileRepository(this.api);
  Future<Json> _call(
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

  Future<Json> _object(String path, {Json? query}) async =>
      Json.from((await _call('GET', path, query: query))['data'] ?? {});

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
      await _call(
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
    final res = await _call(
      'GET',
      '/api/v1/monasteries/$monasteryId/permissions',
    );
    final list = res['data'] as List? ?? [];
    return list
        .map((e) => Json.from(e)['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }

  Future<List<SpaceRoleItem>> spaceRoles(int monasteryId) async {
    final res = await _call('GET', '/api/v1/monasteries/$monasteryId/roles');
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
    await _call(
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
    await _call(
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
    await _call(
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
    await _call(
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
    await _object(
      '/api/v1/donations/calendar',
      query: {
        'year': month.year,
        'month': month.month,
        'monasterySpaceId': ?monasteryId,
        'status': ?status,
      },
    ),
  );

  Future<Donation?> upcomingDonation({int? monasteryId}) async {
    try {
      final res = await _call(
        'GET',
        '/api/v1/donations/upcoming',
        query: {'monasterySpaceId': ?monasteryId},
      );
      final data = res['data'];
      if (data is Map) return Donation.fromJson(Json.from(data));
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> donate(
    Json body, {
    bool manual = false,
    bool recurring = false,
  }) async {
    await _call(
      'POST',
      '/api/v1/donations/${recurring ? 'recurring/' : ''}${manual ? 'manual' : 'request'}',
      body: body,
    );
  }

  Future<List<DonationStatusItem>> fetchStatuses() async {
    try {
      final res = await _call('GET', '/api/v1/donations/statuses');
      final list = res['data'] as List? ?? [];
      return list
          .map((e) => DonationStatusItem.fromJson(Json.from(e)))
          .toList();
    } catch (_) {
      debugPrint(
        'fetchStatuses failed; falling back to backup donation statuses.',
      );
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

  Future<Json> getDonation(int id) => _object('/api/v1/donations/$id');

  Future<void> createBatchDonations(
    int? monasterySpaceId,
    List<Json> donations,
  ) => _call(
    'POST',
    '/api/v1/donations/batch',
    body: {'monasterySpaceId': monasterySpaceId, 'donations': donations},
  );

  Future<Monastery> getMonastery(int id) async =>
      Monastery.fromJson(await _object('/api/v1/monasteries/$id'));

  Future<void> createMonastery(Json body) =>
      _call('POST', '/api/v1/monasteries', body: body);

  Future<void> updateMonastery(int id, Json body) =>
      _call('PATCH', '/api/v1/monasteries/$id', body: body);

  Future<void> deleteMonastery(int id) =>
      _call('DELETE', '/api/v1/monasteries/$id');

  Future<void> inviteMember(int monasteryId, Json body) =>
      _call('POST', '/api/v1/monasteries/$monasteryId/invitations', body: body);

  Future<void> respondToInvitation(int invitationId, int status) => _call(
    'POST',
    '/api/v1/monasteries/invitations/$invitationId/respond',
    body: {'status': status},
  );

  Future<void> updateMemberRole(
    int monasteryId,
    dynamic memberUserId,
    int spaceRoleId,
  ) => _call(
    'PUT',
    '/api/v1/monasteries/$monasteryId/members/$memberUserId/role',
    body: {'spaceRoleId': spaceRoleId},
  );

  Future<void> removeMember(int monasteryId, dynamic memberUserId) =>
      _call('DELETE', '/api/v1/monasteries/$monasteryId/members/$memberUserId');

  Future<void> clearNotifications(int userId) =>
      _call('DELETE', '/api/v1/user/$userId/notification');

  Future<Json> getUserProfile(String userId) => _object('/api/v1/user/$userId');

  Future<void> updateUserProfile(Json body) =>
      _call('PUT', '/api/v1/user', body: body);

  Future<Json> getUserSettings(String userId) =>
      _object('/api/v1/user/$userId/settings');

  Future<void> updateUserSettings(String userId, Json body) =>
      _call('PUT', '/api/v1/user/$userId/settings', body: body);

  Future<void> savePushToken(int userId, String token) =>
      _call('PUT', '/api/v1/user/$userId/push-token', body: {'token': token});

  Future<Json> getMonkProfile(String userId) =>
      _object('/api/v1/user/$userId/monk-profile');

  Future<void> updateMonkProfile(String userId, Json body) =>
      _call('PATCH', '/api/v1/user/$userId/monk-profile', body: body);

  Future<void> donationAction(int id, String action, {Json? body}) async {
    final method = switch (action) {
      'delete' => 'DELETE',
      'schedule' => 'PUT',
      'status' => 'PUT',
      _ => 'POST',
    };
    await _call(
      method,
      '/api/v1/donations/$id${action == 'delete' ? '' : '/$action'}',
      body: body,
    );
  }

  Future<void> notification(int id, int userId, {bool delete = false}) async {
    await _call(
      delete ? 'DELETE' : 'PATCH',
      '/api/v1/notifications/${delete ? 'delete' : 'read-noti'}',
      body: {'notificationId': id, 'userId': userId},
    );
  }
}
