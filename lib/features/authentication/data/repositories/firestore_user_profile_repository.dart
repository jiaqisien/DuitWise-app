import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/user_profile_repository.dart';
import '../data_sources/firestore_user_profile_data_source.dart';

class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository(this._dataSource);

  final FirestoreUserProfileDataSource _dataSource;

  @override
  Future<void> createProfile(UserProfile profile) {
    return _dataSource.createProfile(
      uid: profile.uid,
      displayName: profile.displayName,
      email: profile.email,
      baseCurrency: profile.baseCurrency,
      timezone: profile.timezone,
    );
  }

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final snapshot = await _dataSource.getProfile(uid);
    return _mapSnapshot(snapshot);
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    return _dataSource.watchProfile(uid).map(_mapSnapshot);
  }

  @override
  Future<void> updateDisplayName({
    required String uid,
    required String displayName,
  }) {
    return _dataSource.updateDisplayName(uid: uid, displayName: displayName);
  }

  UserProfile? _mapSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();

    if (data == null) {
      return null;
    }

    return UserProfile(
      uid: data['uid'] as String? ?? snapshot.id,
      displayName: data['displayName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      baseCurrency: data['baseCurrency'] as String? ?? 'MYR',
      timezone: data['timezone'] as String? ?? 'Asia/Kuala_Lumpur',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
