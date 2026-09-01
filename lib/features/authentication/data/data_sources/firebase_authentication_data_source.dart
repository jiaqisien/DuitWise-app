import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthenticationDataSource {
  FirebaseAuthenticationDataSource(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  Stream<User?> watchAuthenticationState() {
    return _firebaseAuth.authStateChanges();
  }

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw StateError('Firebase did not return the registered user.');
    }

    await user.updateDisplayName(name.trim());
    await user.reload();

    final updatedUser = _firebaseAuth.currentUser;

    if (updatedUser == null) {
      throw StateError('The registered user could not be loaded.');
    }

    return updatedUser;
  }

  Future<User> signIn({required String email, required String password}) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw StateError('Firebase did not return the authenticated user.');
    }

    return user;
  }

  Future<void> signOut() {
    return _firebaseAuth.signOut();
  }

  Future<void> deleteCurrentUser() async {
    final user = _firebaseAuth.currentUser;

    if (user != null) {
      await user.delete();
    }
  }
}
