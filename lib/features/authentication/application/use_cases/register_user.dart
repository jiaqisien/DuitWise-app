import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/authentication_repository.dart';
import '../../domain/repositories/user_profile_repository.dart';

class RegisterUser {
  const RegisterUser(
    this._authenticationRepository,
    this._userProfileRepository,
  );

  final AuthenticationRepository _authenticationRepository;
  final UserProfileRepository _userProfileRepository;

  Future<AuthenticatedUser> call({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await _authenticationRepository.register(
      name: name,
      email: email,
      password: password,
    );

    final profile = UserProfile(
      uid: user.uid,
      displayName: name.trim(),
      email: user.email,
      baseCurrency: 'MYR',
      timezone: 'Asia/Kuala_Lumpur',
    );

    try {
      await _userProfileRepository.createProfile(profile);
    } catch (_) {
      try {
        await _authenticationRepository.deleteCurrentUser();
      } catch (_) {
        // Preserve the original profile-creation error.
      }

      rethrow;
    }

    return user;
  }
}
