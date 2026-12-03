import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../data/data_sources/firebase_authentication_data_source.dart';
import '../data/data_sources/firestore_user_profile_data_source.dart';
import '../data/repositories/firebase_authentication_repository.dart';
import '../data/repositories/firestore_user_profile_repository.dart';
import '../domain/entities/authenticated_user.dart';
import '../domain/entities/user_profile.dart';
import '../domain/repositories/authentication_repository.dart';
import '../domain/repositories/user_profile_repository.dart';
import 'use_cases/register_user.dart';
import 'use_cases/send_password_reset_email.dart';
import 'use_cases/sign_in_user.dart';
import 'use_cases/sign_out_user.dart';
import 'use_cases/update_display_name.dart';

final firestoreUserProfileDataSourceProvider =
    Provider<FirestoreUserProfileDataSource>((ref) {
      return FirestoreUserProfileDataSource(
        ref.watch(firebaseFirestoreProvider),
      );
    });

final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  return FirestoreUserProfileRepository(
    ref.watch(firestoreUserProfileDataSourceProvider),
  );
});

final firebaseAuthenticationDataSourceProvider =
    Provider<FirebaseAuthenticationDataSource>((ref) {
      return FirebaseAuthenticationDataSource(ref.watch(firebaseAuthProvider));
    });

final authenticationRepositoryProvider = Provider<AuthenticationRepository>((
  ref,
) {
  return FirebaseAuthenticationRepository(
    ref.watch(firebaseAuthenticationDataSourceProvider),
  );
});

final authenticationStateProvider = StreamProvider<AuthenticatedUser?>((ref) {
  return ref.watch(authenticationRepositoryProvider).watchAuthenticationState();
});

final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authenticatedUser = ref
      .watch(authenticationStateProvider)
      .asData
      ?.value;

  if (authenticatedUser == null) {
    return Stream.value(null);
  }

  return ref
      .watch(userProfileRepositoryProvider)
      .watchProfile(authenticatedUser.uid);
});

final signInUserProvider = Provider<SignInUser>((ref) {
  return SignInUser(ref.watch(authenticationRepositoryProvider));
});

final registerUserProvider = Provider<RegisterUser>((ref) {
  return RegisterUser(
    ref.watch(authenticationRepositoryProvider),
    ref.watch(userProfileRepositoryProvider),
  );
});

final sendPasswordResetEmailProvider = Provider<SendPasswordResetEmail>((ref) {
  return SendPasswordResetEmail(ref.watch(authenticationRepositoryProvider));
});

final signOutUserProvider = Provider<SignOutUser>((ref) {
  return SignOutUser(ref.watch(authenticationRepositoryProvider));
});

final updateDisplayNameProvider = Provider<UpdateDisplayName>((ref) {
  return UpdateDisplayName(
    ref.watch(authenticationRepositoryProvider),
    ref.watch(userProfileRepositoryProvider),
  );
});
