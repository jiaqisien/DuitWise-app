import '../../domain/entities/authenticated_user.dart';
import '../../domain/repositories/authentication_repository.dart';

class RegisterUser {
  const RegisterUser(this._repository);

  final AuthenticationRepository _repository;

  Future<AuthenticatedUser> call({
    required String name,
    required String email,
    required String password,
  }) {
    return _repository.register(name: name, email: email, password: password);
  }
}
