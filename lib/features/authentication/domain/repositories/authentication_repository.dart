import '../entities/authenticated_user.dart';

abstract interface class AuthenticationRepository {
  Stream<AuthenticatedUser?> watchAuthenticationState();

  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthenticatedUser> signIn({
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> updateDisplayName({required String displayName});

  Future<void> signOut();

  Future<void> deleteCurrentUser();
}
