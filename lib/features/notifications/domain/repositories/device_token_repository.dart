import '../entities/device_token.dart';

abstract interface class DeviceTokenRepository {
  Future<void> saveDeviceToken({required DeviceToken deviceToken});

  Future<void> disableDeviceToken({
    required String ownerId,
    required String deviceId,
  });
}
