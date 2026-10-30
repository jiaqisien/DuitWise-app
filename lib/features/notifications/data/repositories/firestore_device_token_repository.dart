import '../../domain/entities/device_token.dart';
import '../../domain/repositories/device_token_repository.dart';
import '../data_sources/firestore_device_token_data_source.dart';

class FirestoreDeviceTokenRepository implements DeviceTokenRepository {
  FirestoreDeviceTokenRepository(this._dataSource);

  final FirestoreDeviceTokenDataSource _dataSource;

  @override
  Future<void> saveDeviceToken({required DeviceToken deviceToken}) {
    return _dataSource.saveDeviceToken(deviceToken: deviceToken);
  }

  @override
  Future<void> disableDeviceToken({
    required String ownerId,
    required String deviceId,
  }) {
    return _dataSource.disableDeviceToken(ownerId: ownerId, deviceId: deviceId);
  }
}
