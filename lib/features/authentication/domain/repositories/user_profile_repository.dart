import '../entities/user_profile.dart';

abstract interface class UserProfileRepository {
  Future<void> createProfile(UserProfile profile);

  Future<UserProfile?> getProfile(String uid);

  Stream<UserProfile?> watchProfile(String uid);
}
