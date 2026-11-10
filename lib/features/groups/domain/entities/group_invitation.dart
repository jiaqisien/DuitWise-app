import 'group_enums.dart';

class GroupInvitation {
  const GroupInvitation({
    required this.id,
    required this.groupId,
    required this.createdBy,
    required this.codeHint,
    required this.status,
    required this.expiresAt,
    required this.maximumUses,
    required this.useCount,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String groupId;
  final String createdBy;
  final String codeHint;
  final GroupInvitationStatus status;
  final DateTime expiresAt;
  final int maximumUses;
  final int useCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasExpired {
    return expiresAt.isBefore(DateTime.now());
  }

  bool get hasRemainingUses {
    return useCount < maximumUses;
  }

  bool get canBeAccepted {
    return status == GroupInvitationStatus.active &&
        !hasExpired &&
        hasRemainingUses;
  }
}
