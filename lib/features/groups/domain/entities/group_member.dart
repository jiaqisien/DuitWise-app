import 'group_enums.dart';

class GroupMember {
  GroupMember({
    required this.groupId,
    required this.userId,
    required this.displayNameSnapshot,
    required this.role,
    required this.status,
    this.joinedAt,
  }) : assert(userId != ''),
       assert(displayNameSnapshot.trim().isNotEmpty);

  final String groupId;
  final String userId;
  final String displayNameSnapshot;
  final GroupMemberRole role;
  final GroupMemberStatus status;
  final DateTime? joinedAt;
}
