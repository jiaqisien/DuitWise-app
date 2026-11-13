import '../../domain/entities/group_enums.dart';
import '../../domain/entities/group_invitation.dart';

class GroupInvitationModel {
  const GroupInvitationModel({
    required this.id,
    required this.groupId,
    required this.createdBy,
    required this.codeHint,
    required this.status,
    required this.expiresAt,
    required this.maximumUses,
    required this.useCount,
    this.createdAt,
  });

  final String id;
  final String groupId;
  final String createdBy;
  final String codeHint;
  final String status;
  final DateTime expiresAt;
  final int maximumUses;
  final int useCount;
  final DateTime? createdAt;

  factory GroupInvitationModel.fromMap(Object? value) {
    if (value is! Map) {
      throw const FormatException('The invitation information is invalid.');
    }

    final data = Map<String, dynamic>.from(value);
    final invitationId = data['invitationId'];
    final groupId = data['groupId'];
    final createdBy = data['createdBy'];
    final codeHint = data['codeHint'];
    final status = data['status'];
    final expiresAt = data['expiresAt'];
    final maximumUses = data['maximumUses'];
    final useCount = data['useCount'];
    final createdAt = data['createdAt'];

    if (invitationId is! String ||
        invitationId.isEmpty ||
        groupId is! String ||
        groupId.isEmpty ||
        createdBy is! String ||
        createdBy.isEmpty ||
        codeHint is! String ||
        status is! String ||
        expiresAt is! String ||
        maximumUses is! int ||
        useCount is! int) {
      throw const FormatException(
        'The invitation information contains invalid fields.',
      );
    }

    final parsedExpiry = DateTime.tryParse(expiresAt);
    final parsedCreatedAt = createdAt is String
        ? DateTime.tryParse(createdAt)
        : null;

    if (parsedExpiry == null) {
      throw const FormatException('The invitation expiry date is invalid.');
    }

    return GroupInvitationModel(
      id: invitationId,
      groupId: groupId,
      createdBy: createdBy,
      codeHint: codeHint,
      status: status,
      expiresAt: parsedExpiry,
      maximumUses: maximumUses,
      useCount: useCount,
      createdAt: parsedCreatedAt,
    );
  }

  GroupInvitation toDomain() {
    return GroupInvitation(
      id: id,
      groupId: groupId,
      createdBy: createdBy,
      codeHint: codeHint,
      status: GroupInvitationStatus.values.byName(status),
      expiresAt: expiresAt,
      maximumUses: maximumUses,
      useCount: useCount,
      createdAt: createdAt,
    );
  }
}
