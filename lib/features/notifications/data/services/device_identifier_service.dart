// This service creates and retains a local identifier for this app installation.

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class DeviceIdentifierService {
  DeviceIdentifierService({SharedPreferencesAsync? preferences, Uuid? uuid})
    : _preferences = preferences ?? SharedPreferencesAsync(),
      _uuid = uuid ?? const Uuid();

  static const String _deviceIdKey = 'duitwise_device_id';

  final SharedPreferencesAsync _preferences;
  final Uuid _uuid;

  Future<String> getOrCreateDeviceId() async {
    final existingDeviceId = await _preferences.getString(_deviceIdKey);

    if (existingDeviceId != null && existingDeviceId.isNotEmpty) {
      return existingDeviceId;
    }

    final newDeviceId = _uuid.v4();

    await _preferences.setString(_deviceIdKey, newDeviceId);

    return newDeviceId;
  }
}
