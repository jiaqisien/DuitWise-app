import '../../domain/repositories/authentication_repository.dart';

class SignOutUser {
  const SignOutUser(this._repository);

  final AuthenticationRepository _repository;

  Future<void> call() {
    return _repository.signOut();
  }
}
