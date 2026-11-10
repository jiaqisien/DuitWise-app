class AcceptGroupInvitationResult {
  const AcceptGroupInvitationResult({
    required this.groupId,
    required this.alreadyMember,
  });

  final String groupId;
  final bool alreadyMember;
}
