import '../../domain/entities/created_group_invitation.dart';

class CreatedGroupInvitationModel {
  const CreatedGroupInvitationModel({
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

  factory CreatedGroupInvitationModel.fromMap(Object? value) {
    if (value is! Map) {
      throw const FormatException('The invitation response is invalid.');
    }

    final data = Map<String, dynamic>.from(value);
    final invitationId = data['invitationId'];
    final groupId = data['groupId'];
    final code = data['code'];
    final expiresAt = data['expiresAt'];
    final maximumUses = data['maximumUses'];

    if (invitationId is! String ||
        invitationId.trim().isEmpty ||
        groupId is! String ||
        groupId.trim().isEmpty ||
        code is! String ||
        code.trim().isEmpty ||
        expiresAt is! String ||
        maximumUses is! int) {
      throw const FormatException(
        'The invitation response contains invalid information.',
      );
    }

    final parsedExpiry = DateTime.tryParse(expiresAt);

    if (parsedExpiry == null) {
      throw const FormatException('The invitation expiry date is invalid.');
    }

    return CreatedGroupInvitationModel(
      invitationId: invitationId.trim(),
      groupId: groupId.trim(),
      code: code.trim(),
      expiresAt: parsedExpiry,
      maximumUses: maximumUses,
    );
  }

  CreatedGroupInvitation toDomain() {
    return CreatedGroupInvitation(
      invitationId: invitationId,
      groupId: groupId,
      code: code,
      expiresAt: expiresAt,
      maximumUses: maximumUses,
    );
  }
}
