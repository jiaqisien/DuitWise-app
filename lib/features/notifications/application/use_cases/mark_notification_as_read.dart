import '../../domain/entities/user_notification.dart';
import '../../domain/repositories/user_notification_repository.dart';

class MarkNotificationAsRead {
  MarkNotificationAsRead(this._repository);

  final UserNotificationRepository _repository;

  Future<void> call(UserNotification notification) {
    if (notification.isRead) {
      return Future.value();
    }

    return _repository.markAsRead(
      ownerId: notification.ownerId,
      notificationId: notification.id,
    );
  }
}
