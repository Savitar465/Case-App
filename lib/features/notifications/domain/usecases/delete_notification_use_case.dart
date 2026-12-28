import '../repositories/notifications_repository.dart';

class DeleteNotificationUseCase {
  const DeleteNotificationUseCase(this._repository);

  final NotificationsRepository _repository;

  Future<void> call(String notificationId) =>
      _repository.deleteNotification(notificationId);
}
