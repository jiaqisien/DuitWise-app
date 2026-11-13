import '../../domain/entities/accept_group_invitation_result.dart';
import '../../domain/repositories/group_invitation_repository.dart';

class AcceptGroupInvitation {
  AcceptGroupInvitation(this._repository);

  final GroupInvitationRepository _repository;

  Future<AcceptGroupInvitationResult> call({required String code}) {
    return _repository.acceptInvitation(code: code.trim());
  }
}
