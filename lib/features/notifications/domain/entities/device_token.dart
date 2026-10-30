enum DevicePlatform { android, web }

class DeviceToken {
  DeviceToken({
    required this.id,
    required this.ownerId,
    required this.fcmToken,
    required this.platform,
    required this.enabled,
    required this.updatedAt,
  }) : assert(id.isNotEmpty),
       assert(ownerId.isNotEmpty),
       assert(fcmToken.isNotEmpty);

  final String id;
  final String ownerId;
  final String fcmToken;
  final DevicePlatform platform;
  final bool enabled;
  final DateTime updatedAt;
}
