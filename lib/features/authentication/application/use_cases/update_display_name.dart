import '../../domain/repositories/authentication_repository.dart';
import '../../domain/repositories/user_profile_repository.dart';

class UpdateDisplayName {
  const UpdateDisplayName(
    this._authenticationRepository,
    this._userProfileRepository,
  );

  final AuthenticationRepository _authenticationRepository;
  final UserProfileRepository _userProfileRepository;

  Future<void> call({required String uid, required String displayName}) async {
    final trimmedDisplayName = displayName.trim();

    if (trimmedDisplayName.length < 2 || trimmedDisplayName.length > 30) {
      throw ArgumentError(
        'The display name must contain between 2 and 30 characters.',
      );
    }

    await _userProfileRepository.updateDisplayName(
      uid: uid,
      displayName: trimmedDisplayName,
    );
    await _authenticationRepository.updateDisplayName(
      displayName: trimmedDisplayName,
    );
  }
}
