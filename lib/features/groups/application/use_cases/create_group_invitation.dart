import '../../domain/entities/created_group_invitation.dart';
import '../../domain/repositories/group_invitation_repository.dart';

class CreateGroupInvitation {
  CreateGroupInvitation(this._repository);

  final GroupInvitationRepository _repository;

  Future<CreatedGroupInvitation> call({
    required String groupId,
    required int validityDays,
    required int maximumUses,
    required String operationKey,
  }) {
    return _repository.createInvitation(
      groupId: groupId,
      validityDays: validityDays,
      maximumUses: maximumUses,
      operationKey: operationKey,
    );
  }
}
