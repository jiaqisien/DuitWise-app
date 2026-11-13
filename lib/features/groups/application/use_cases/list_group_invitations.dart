import '../../domain/entities/group_invitation.dart';
import '../../domain/repositories/group_invitation_repository.dart';

class ListGroupInvitations {
  ListGroupInvitations(this._repository);

  final GroupInvitationRepository _repository;

  Future<List<GroupInvitation>> call({required String groupId}) {
    return _repository.listInvitations(groupId: groupId);
  }
}
