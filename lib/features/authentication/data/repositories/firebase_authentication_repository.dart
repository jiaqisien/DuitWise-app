import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/authenticated_user.dart';
import '../../domain/repositories/authentication_repository.dart';
import '../data_sources/firebase_authentication_data_source.dart';

class FirebaseAuthenticationRepository implements AuthenticationRepository {
  FirebaseAuthenticationRepository(this._dataSource);

  final FirebaseAuthenticationDataSource _dataSource;

  @override
  Stream<AuthenticatedUser?> watchAuthenticationState() {
    return _dataSource.watchAuthenticationState().map(_mapUser);
  }

  @override
  Future<AuthenticatedUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await _dataSource.register(
      name: name,
      email: email,
      password: password,
    );

    return _mapRequiredUser(user);
  }

  @override
  Future<AuthenticatedUser> signIn({
    required String email,
    required String password,
  }) async {
    final user = await _dataSource.signIn(email: email, password: password);

    return _mapRequiredUser(user);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _dataSource.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> updateDisplayName({required String displayName}) {
    return _dataSource.updateDisplayName(displayName: displayName);
  }

  @override
  Future<void> signOut() {
    return _dataSource.signOut();
  }

  AuthenticatedUser? _mapUser(User? user) {
    if (user == null) {
      return null;
    }

    return _mapRequiredUser(user);
  }

  AuthenticatedUser _mapRequiredUser(User user) {
    return AuthenticatedUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
    );
  }

  @override
  Future<void> deleteCurrentUser() {
    return _dataSource.deleteCurrentUser();
  }
}
