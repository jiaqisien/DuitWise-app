// This data source reads in-app notifications and updates their read status.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_notification.dart';
import '../mappers/user_notification_mapper.dart';

class FirestoreUserNotificationDataSource {
  FirestoreUserNotificationDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _notifications(String ownerId) {
    return _firestore
        .collection('users')
        .doc(ownerId)
        .collection('userNotifications');
  }

  Stream<List<UserNotification>> watchNotifications({required String ownerId}) {
    return _notifications(ownerId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(UserNotificationMapper.fromFirestore).toList(),
        );
  }

  Future<void> markAsRead({
    required String ownerId,
    required String notificationId,
  }) {
    if (notificationId.isEmpty) {
      throw ArgumentError(
        'A notification ID is required when marking it as read.',
      );
    }

    return _notifications(ownerId).doc(notificationId).update({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    });
  }
}
