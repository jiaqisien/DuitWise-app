class GroupGuest {
  GroupGuest({
    required this.guestId,
    required this.groupId,
    required this.displayName,
    required this.createdBy,
    required this.active,
    this.linkedUserId,
    this.linkedAt,
    this.createdAt,
    this.updatedAt,
  }) : assert(guestId.isNotEmpty),
       assert(groupId.isNotEmpty),
       assert(displayName.trim().isNotEmpty),
       assert(createdBy.isNotEmpty),
       assert(linkedUserId == null || linkedUserId.isNotEmpty);

  final String guestId;
  final String groupId;
  final String displayName;
  final String createdBy;
  final bool active;
  final String? linkedUserId;
  final DateTime? linkedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
