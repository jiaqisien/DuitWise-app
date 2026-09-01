import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/data_sources/firebase_authentication_data_source.dart';
import '../data/repositories/firebase_authentication_repository.dart';
import '../data/data_sources/firestore_user_profile_data_source.dart';
import '../data/repositories/firestore_user_profile_repository.dart';
import '../domain/repositories/user_profile_repository.dart';
import '../domain/entities/authenticated_user.dart';
import '../domain/repositories/authentication_repository.dart';
import 'use_cases/register_user.dart';
import 'use_cases/sign_in_user.dart';
import 'use_cases/sign_out_user.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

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

final signInUserProvider = Provider<SignInUser>((ref) {
  return SignInUser(ref.watch(authenticationRepositoryProvider));
});

final registerUserProvider = Provider<RegisterUser>((ref) {
  return RegisterUser(
    ref.watch(authenticationRepositoryProvider),
    ref.watch(userProfileRepositoryProvider),
  );
});

final signOutUserProvider = Provider<SignOutUser>((ref) {
  return SignOutUser(ref.watch(authenticationRepositoryProvider));
});
