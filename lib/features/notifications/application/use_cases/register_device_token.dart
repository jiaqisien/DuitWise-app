import '../../domain/entities/device_token.dart';
import '../../domain/repositories/device_token_repository.dart';

class RegisterDeviceToken {
  RegisterDeviceToken(this._repository);

  final DeviceTokenRepository _repository;

  Future<void> call({
    required String ownerId,
    required String deviceId,
    required String fcmToken,
    required DevicePlatform platform,
  }) {
    final deviceToken = DeviceToken(
      id: deviceId,
      ownerId: ownerId,
      fcmToken: fcmToken,
      platform: platform,
      enabled: true,
      updatedAt: DateTime.now(),
    );

    return _repository.saveDeviceToken(deviceToken: deviceToken);
  }
}
