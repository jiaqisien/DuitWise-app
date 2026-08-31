import '../../domain/entities/authenticated_user.dart';
import '../../domain/repositories/authentication_repository.dart';

class SignInUser {
  const SignInUser(this._repository);

  final AuthenticationRepository _repository;

  Future<AuthenticatedUser> call({
    required String email,
    required String password,
  }) {
    return _repository.signIn(email: email, password: password);
  }
}
