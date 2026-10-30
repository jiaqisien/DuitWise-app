import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/device_token.dart';

abstract final class DeviceTokenMapper {
  static Map<String, Object?> toFirestore(DeviceToken deviceToken) {
    return {
      'ownerId': deviceToken.ownerId,
      'fcmToken': deviceToken.fcmToken,
      'platform': deviceToken.platform.name,
      'enabled': deviceToken.enabled,
      'updatedAt': Timestamp.fromDate(deviceToken.updatedAt),
    };
  }

  static DeviceToken fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    if (data == null) {
      throw StateError('Device token ${document.id} does not contain data.');
    }

    return DeviceToken(
      id: document.id,
      ownerId: data['ownerId'] as String,
      fcmToken: data['fcmToken'] as String,
      platform: DevicePlatform.values.byName(data['platform'] as String),
      enabled: data['enabled'] as bool,
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}
