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
          ? DateTime.parse(createdRaw).toLocal()
          : DateTime.now(),
      businessId: map['business_id'] as String?,
      offerId: map['offer_id'] as String?,
    );
  }
}
