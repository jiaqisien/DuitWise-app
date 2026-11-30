import '../entities/expense_group.dart';
import '../entities/group_guest.dart';
import '../entities/group_member.dart';

abstract interface class GroupRepository {
  Stream<List<ExpenseGroup>> watchUserGroups({required String userId});

  Future<ExpenseGroup?> getGroup({required String groupId});

  Stream<List<GroupMember>> watchGroupMembers({required String groupId});

  Stream<List<GroupGuest>> watchGroupGuests({required String groupId});

  Future<String> createGroup({
    required ExpenseGroup group,
    required GroupMember ownerMembership,
  });

  Future<String> createGroupGuest({
    required String groupId,
    required String displayName,
    required String createdBy,
  });

  Future<void> archiveGroup({required String groupId, required String ownerId});

  Future<void> linkGroupGuest({
    required String groupId,
    required String guestId,
    required String linkedUserId,
  });
}
