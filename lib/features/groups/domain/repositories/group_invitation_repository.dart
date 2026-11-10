import '../entities/accept_group_invitation_result.dart';
import '../entities/created_group_invitation.dart';
import '../entities/group_invitation.dart';

abstract interface class GroupInvitationRepository {
  Future<CreatedGroupInvitation> createInvitation({
    required String groupId,
    required int validityDays,
    required int maximumUses,
    required String operationKey,
  });

  Future<AcceptGroupInvitationResult> acceptInvitation({required String code});

  Future<List<GroupInvitation>> listInvitations({required String groupId});

  Future<void> revokeInvitation({required String invitationId});
}
