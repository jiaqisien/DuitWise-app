import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_notification.dart';

abstract final class UserNotificationMapper {
  static UserNotification fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Notification ${document.id} does not contain data.');
    }

    return UserNotification(
      id: document.id,
      ownerId: data['ownerId'] as String,
      type: data['type'] as String,
      title: data['title'] as String,
      message: data['message'] as String,
      referenceType: data['referenceType'] as String?,
      referenceId: data['referenceId'] as String?,
      isRead: data['isRead'] as bool,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
    );
  }
}
