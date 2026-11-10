import '../../domain/entities/accept_group_invitation_result.dart';
import '../../domain/entities/created_group_invitation.dart';
import '../../domain/entities/group_invitation.dart';
import '../../domain/repositories/group_invitation_repository.dart';
import '../data_sources/firebase_group_invitation_data_source.dart';

class FirebaseGroupInvitationRepository implements GroupInvitationRepository {
  FirebaseGroupInvitationRepository(this._dataSource);

  final FirebaseGroupInvitationDataSource _dataSource;

  @override
  Future<CreatedGroupInvitation> createInvitation({
    required String groupId,
    required int validityDays,
    required int maximumUses,
    required String operationKey,
  }) async {
    final model = await _dataSource.createInvitation(
      groupId: groupId,
      validityDays: validityDays,
      maximumUses: maximumUses,
      operationKey: operationKey,
    );

    return model.toDomain();
  }

  @override
  Future<AcceptGroupInvitationResult> acceptInvitation({required String code}) {
    return _dataSource.acceptInvitation(code: code);
  }

  @override
  Future<List<GroupInvitation>> listInvitations({
    required String groupId,
  }) async {
    final models = await _dataSource.listInvitations(groupId: groupId);

    return models.map((model) => model.toDomain()).toList();
  }

  @override
  Future<void> revokeInvitation({required String invitationId}) {
    return _dataSource.revokeInvitation(invitationId: invitationId);
  }
}
