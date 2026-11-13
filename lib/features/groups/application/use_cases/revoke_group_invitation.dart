import '../../domain/repositories/group_invitation_repository.dart';

class RevokeGroupInvitation {
  RevokeGroupInvitation(this._repository);

  final GroupInvitationRepository _repository;

  Future<void> call({required String invitationId}) {
    return _repository.revokeInvitation(invitationId: invitationId);
  }
}
