import '../entities/app_notification.dart';

abstract class NotificationsRepository {
  Stream<List<AppNotification>> watchNotifications();

  Future<void> refresh();

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead();

  Future<void> deleteNotification(String notificationId);
}
