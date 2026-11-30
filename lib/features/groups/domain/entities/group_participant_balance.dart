class GroupParticipantBalance {
  const GroupParticipantBalance({
    required this.participantId,
    required this.owesMinor,
    required this.receivableMinor,
  }) : assert(participantId != ''),
       assert(owesMinor >= 0),
       assert(receivableMinor >= 0);

  final String participantId;
  final int owesMinor;
  final int receivableMinor;

  int get netMinor {
    return receivableMinor - owesMinor;
  }
}
