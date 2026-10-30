import '../entities/user_notification.dart';

abstract interface class UserNotificationRepository {
  Stream<List<UserNotification>> watchNotifications({required String ownerId});

  Future<void> markAsRead({
    required String ownerId,
    required String notificationId,
  });
}
