import '../../domain/entities/user_notification.dart';
import '../../domain/repositories/user_notification_repository.dart';
import '../data_sources/firestore_user_notification_data_source.dart';

class FirestoreUserNotificationRepository
    implements UserNotificationRepository {
  FirestoreUserNotificationRepository(this._dataSource);

  final FirestoreUserNotificationDataSource _dataSource;

  @override
  Stream<List<UserNotification>> watchNotifications({required String ownerId}) {
    return _dataSource.watchNotifications(ownerId: ownerId);
  }

  @override
  Future<void> markAsRead({
    required String ownerId,
    required String notificationId,
  }) {
    return _dataSource.markAsRead(
      ownerId: ownerId,
      notificationId: notificationId,
    );
  }
}
