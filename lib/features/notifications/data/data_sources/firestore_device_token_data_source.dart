// This data source stores device tokens and disables them when needed.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/device_token.dart';
import '../mappers/device_token_mapper.dart';

class FirestoreDeviceTokenDataSource {
  FirestoreDeviceTokenDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _deviceTokens(String ownerId) {
    return _firestore
        .collection('users')
        .doc(ownerId)
        .collection('deviceTokens');
  }

  Future<void> saveDeviceToken({required DeviceToken deviceToken}) {
    return _deviceTokens(deviceToken.ownerId).doc(deviceToken.id).set({
      ...DeviceTokenMapper.toFirestore(deviceToken),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> disableDeviceToken({
    required String ownerId,
    required String deviceId,
  }) {
    if (deviceId.isEmpty) {
      throw ArgumentError(
        'A device ID is required when disabling a device token.',
      );
    }

    return _deviceTokens(ownerId).doc(deviceId).update({
      'enabled': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
