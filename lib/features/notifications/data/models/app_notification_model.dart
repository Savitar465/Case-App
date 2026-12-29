import '../../domain/entities/app_notification.dart';

class AppNotificationModel extends AppNotification {
  const AppNotificationModel({
    required super.id,
    required super.type,
    required super.title,
    required super.body,
    required super.isRead,
    required super.createdAt,
    super.businessId,
    super.offerId,
  });

  factory AppNotificationModel.fromRemote(Map<String, dynamic> map) {
    final createdRaw = map['created_at'] as String?;
    return AppNotificationModel(
      id: map['id'] as String,
      type: (map['type'] as String?) ?? 'new_offer',
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      isRead: (map['is_read'] as bool?) ?? false,
      createdAt: createdRaw != null
          ? _parseUtc(createdRaw).toLocal()
          : DateTime.now(),
      businessId: map['business_id'] as String?,
      offerId: map['offer_id'] as String?,
    );
  }

  /// The live column is `timestamp without time zone` holding UTC, so values
  /// arrive without an offset and would otherwise be read as local time.
  static DateTime _parseUtc(String raw) {
    final parsed = DateTime.parse(raw);
    if (parsed.isUtc) return parsed;
    return DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
      parsed.millisecond,
    );
  }
}
