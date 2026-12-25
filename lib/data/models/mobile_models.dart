typedef Json = Map<String, dynamic>;

class CursorPageData<T> {
  final List<T> items;
  final int? nextCursor;
  final bool hasNextPage;
  final int pageSize;

  const CursorPageData({
    required this.items,
    this.nextCursor,
    required this.hasNextPage,
    required this.pageSize,
  });

  factory CursorPageData.fromJson(Json json, T Function(Json) parse) {
    final pagination = Map<String, dynamic>.from(json['pagination'] ?? {});
    return CursorPageData(
      items: (json['data'] as List? ?? [])
          .map((e) => parse(Map<String, dynamic>.from(e)))
          .toList(),
      nextCursor: pagination['nextCursor'],
      hasNextPage: pagination['hasNextPage'] == true,
      pageSize: pagination['pageSize'] ?? 15,
    );
  }
}

const donationTypes = [
  'နဝကမ္မ',
  'ဆွမ်း',
  'ဆေးဝါး',
  'သင်္ကန်း',
  'လှူဖွယ်ဝတ္ထု',
  'အခြား',
];

/// Donation status IDs. Must match the backend's DonationStatus enum.
abstract final class DonationStatus {
  static const pendingReview = 0;
  static const accepted = 1;
  static const scheduled = 2;
  static const completed = 3;
  static const rejected = 4;
  static const cancelled = 5;
}

const donationStatuses = [
  'လျှောက်ထားဆဲ',
  'လက်ခံပြီး',
  'အချိန်သတ်မှတ်ပြီး',
  'ကပ်လှူပြီးစီး',
  'အလှူလက်မခံပါ',
  'ရုပ်သိမ်းပြီး',
];

/// Maps the pending status label to the wording for the signed-in account.
/// Monk accounts see စောင့်ဆိုင်းဆဲ; donor accounts keep လျှောက်ထားဆဲ.
List<DonationStatusItem> applyAccountStatusLabels(
  List<DonationStatusItem> statuses, {
  required bool isMonk,
}) => [
  for (final item in statuses)
    if (item.id == DonationStatus.pendingReview)
      DonationStatusItem(
        id: item.id,
        name: item.name,
        label: isMonk ? 'စောင့်ဆိုင်းဆဲ' : 'လျှောက်ထားဆဲ',
      )
    else
      item,
];

/// Builds the fallback status list with account-appropriate pending wording.
List<DonationStatusItem> defaultAccountStatusItems({required bool isMonk}) =>
    applyAccountStatusLabels([
      for (var i = 0; i < donationStatuses.length; i++)
        DonationStatusItem(id: i, name: 'Status$i', label: donationStatuses[i]),
    ], isMonk: isMonk);

String donationStatusLabel(
  int status, [
  List<DonationStatusItem> statuses = const [],
]) {
  for (final item in statuses) {
    if (item.id == status) return item.label;
  }
  return status >= 0 && status < donationStatuses.length
      ? donationStatuses[status]
      : '—';
}

class DonationStatusItem {
  final int id;
  final String name, label;
  const DonationStatusItem({
    required this.id,
    required this.name,
    required this.label,
  });
  factory DonationStatusItem.fromJson(Json json) => DonationStatusItem(
    id: json['id'] is int
        ? json['id']
        : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    name: json['name']?.toString() ?? '',
    label: json['label']?.toString() ?? '',
  );
}

class SpaceRoleItem {
  final int id;
  final String name;
  final String? description;
  const SpaceRoleItem({required this.id, required this.name, this.description});
  factory SpaceRoleItem.fromJson(Json json) => SpaceRoleItem(
    id: json['id'] is int
        ? json['id']
        : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString(),
  );
}

class Monastery {
  final int id;
  final String name, address, description;
  final int? roleId;
  final String? roleName;
  final bool isOwner;
  final Set<String> spacePermissions;
  const Monastery({
    required this.id,
    required this.name,
    this.address = '',
    this.description = '',
    this.roleId,
    this.roleName,
    this.isOwner = false,
    this.spacePermissions = const {},
  });
  factory Monastery.fromJson(Json json) => Monastery(
    id: json['id'],
    name: json['monasteryName'] ?? '',
    address: json['address'] ?? '',
    description: json['description'] ?? '',
    roleId: json['currentUserRoleId'],
    roleName: json['currentUserRoleName']?.toString(),
    isOwner: json['isOwner'] == true,
  );
  Monastery copyWith({Set<String>? spacePermissions}) => Monastery(
    id: id,
    name: name,
    address: address,
    description: description,
    roleId: roleId,
    roleName: roleName,
    isOwner: isOwner,
    spacePermissions: spacePermissions ?? this.spacePermissions,
  );
  bool get isMember => isOwner || roleId != null;
  bool hasSpacePermission(String permission) =>
      spacePermissions.contains(permission);
}

class Donation {
  final int id, monasteryId, type, status;
  final int? donorId;
  final String donorName, note, customType;
  final num? amount, quantity;
  final DateTime? pickup, dropoff, created, completed;
  const Donation({
    required this.id,
    required this.monasteryId,
    required this.type,
    required this.status,
    this.donorId,
    this.donorName = '',
    this.note = '',
    this.customType = '',
    this.amount,
    this.quantity,
    this.pickup,
    this.dropoff,
    this.created,
    this.completed,
  });
  factory Donation.fromJson(Json json) => Donation(
    id: json['id'],
    monasteryId: json['monasterySpaceId'],
    type: json['donationType'],
    status: json['status'],
    donorId: json['donorId'],
    donorName: json['donorName'] ?? '',
    note: json['note'] ?? '',
    customType: json['customDonationType'] ?? '',
    amount: json['amount'],
    quantity: json['quantity'],
    pickup: DateTime.tryParse(json['pickupTime'] ?? ''),
    dropoff: DateTime.tryParse(json['dropoffTime'] ?? ''),
    created: DateTime.tryParse(json['createdAt'] ?? ''),
    completed: DateTime.tryParse(json['completedAt'] ?? ''),
  );
  String get typeLabel =>
      type >= 0 && type < donationTypes.length ? donationTypes[type] : 'အခြား';
  bool get isActive =>
      status != DonationStatus.completed &&
      status != DonationStatus.rejected &&
      status != DonationStatus.cancelled;
}

class MonasteryBreakdown {
  final int monasterySpaceId;
  final String monasteryName;
  final int completedCount;
  final num completedAmount;
  const MonasteryBreakdown({
    required this.monasterySpaceId,
    required this.monasteryName,
    required this.completedCount,
    required this.completedAmount,
  });
  factory MonasteryBreakdown.fromJson(Json json) => MonasteryBreakdown(
    monasterySpaceId: json['monasterySpaceId'] ?? 0,
    monasteryName: json['monasteryName'] ?? '',
    completedCount: json['completedDonationsCount'] ?? 0,
    completedAmount: json['completedAmount'] ?? 0,
  );
}

class CalendarSummary {
  final int count;
  final num amount;
  final List<Json> days;
  final int completedCount;
  final List<MonasteryBreakdown> monasteryBreakdown;
  const CalendarSummary(
    this.count,
    this.amount,
    this.days, {
    this.completedCount = 0,
    this.monasteryBreakdown = const [],
  });
  factory CalendarSummary.fromJson(Json json) {
    final days = (json['days'] as List? ?? [])
        .map((e) => Json.from(e))
        .toList();
    final rawCompleted = json['completedDonationsCount'];
    final fallbackCompleted = days
        .expand((d) => d['donations'] as List? ?? [])
        .where((d) => d['status'] == DonationStatus.completed)
        .length;
    return CalendarSummary(
      json['totalDonationsCount'] ?? 0,
      json['totalAmount'] ?? 0,
      days,
      completedCount: rawCompleted is int ? rawCompleted : fallbackCompleted,
      monasteryBreakdown: (json['monasteryBreakdown'] as List? ?? [])
          .map((e) => MonasteryBreakdown.fromJson(Json.from(e)))
          .toList(),
    );
  }
}
