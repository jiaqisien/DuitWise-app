import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_guest.dart';
import '../../domain/entities/group_member.dart';
import '../../domain/repositories/group_repository.dart';
import '../data_sources/firestore_group_data_source.dart';

class FirestoreGroupRepository implements GroupRepository {
  FirestoreGroupRepository(this._dataSource);

  final FirestoreGroupDataSource _dataSource;

  @override
  Stream<List<ExpenseGroup>> watchUserGroups({required String userId}) {
    return _dataSource.watchUserGroups(userId: userId);
  }

  @override
  Future<ExpenseGroup?> getGroup({required String groupId}) {
    return _dataSource.getGroup(groupId: groupId);
  }

  @override
  Stream<List<GroupMember>> watchGroupMembers({required String groupId}) {
    return _dataSource.watchGroupMembers(groupId: groupId);
  }

  @override
  Stream<List<GroupGuest>> watchGroupGuests({required String groupId}) {
    return _dataSource.watchGroupGuests(groupId: groupId);
  }

  @override
  Future<String> createGroup({
    required ExpenseGroup group,
    required GroupMember ownerMembership,
  }) {
    return _dataSource.createGroup(
      group: group,
      ownerMembership: ownerMembership,
    );
  }

  @override
  Future<String> createGroupGuest({
    required String groupId,
    required String displayName,
    required String createdBy,
  }) {
    return _dataSource.createGroupGuest(
      groupId: groupId,
      displayName: displayName,
      createdBy: createdBy,
    );
  }

  @override
  Future<void> archiveGroup({
    required String groupId,
    required String ownerId,
  }) {
    return _dataSource.archiveGroup(groupId: groupId, ownerId: ownerId);
  }

  @override
  Future<void> linkGroupGuest({
    required String groupId,
    required String guestId,
    required String linkedUserId,
  }) {
    return _dataSource.linkGroupGuest(
      groupId: groupId,
      guestId: guestId,
      linkedUserId: linkedUserId,
    );
  }
}
