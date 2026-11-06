import '../entities/expense_group.dart';
import '../entities/group_member.dart';

abstract interface class GroupRepository {
  Stream<List<ExpenseGroup>> watchUserGroups({
    required String userId,
  });

  Future<ExpenseGroup?> getGroup({
    required String groupId,
  });

  Stream<List<GroupMember>> watchGroupMembers({
    required String groupId,
  });

  Future<String> createGroup({
    required ExpenseGroup group,
    required GroupMember ownerMembership,
  });
}