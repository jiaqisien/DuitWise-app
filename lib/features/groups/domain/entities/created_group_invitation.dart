class CreatedGroupInvitation {
  const CreatedGroupInvitation({
    required this.invitationId,
    required this.groupId,
    required this.code,
    required this.expiresAt,
    required this.maximumUses,
  });

  final String invitationId;
  final String groupId;
  final String code;
  final DateTime expiresAt;
  final int maximumUses;
}
