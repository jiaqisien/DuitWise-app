// This data source calls backend functions to manage group invitations.

import 'package:cloud_functions/cloud_functions.dart';

import '../../domain/entities/accept_group_invitation_result.dart';
import '../models/created_group_invitation_model.dart';
import '../models/group_invitation_model.dart';

class FirebaseGroupInvitationDataSource {
  FirebaseGroupInvitationDataSource(this._functions);

  final FirebaseFunctions _functions;

  Future<CreatedGroupInvitationModel> createInvitation({
    required String groupId,
    required int validityDays,
    required int maximumUses,
    required String operationKey,
  }) async {
    final callable = _functions.httpsCallable(
      'createGroupInvitation',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    final result = await callable.call<Map<String, dynamic>>({
      'groupId': groupId,
      'validityDays': validityDays,
      'maximumUses': maximumUses,
      'operationKey': operationKey,
    });

    return CreatedGroupInvitationModel.fromMap(result.data);
  }

  Future<AcceptGroupInvitationResult> acceptInvitation({
    required String code,
  }) async {
    final callable = _functions.httpsCallable(
      'acceptGroupInvitation',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    final result = await callable.call<Map<String, dynamic>>({'code': code});

    final groupId = result.data['groupId'];
    final alreadyMember = result.data['alreadyMember'];

    if (groupId is! String ||
        groupId.trim().isEmpty ||
        alreadyMember is! bool) {
      throw const FormatException('The joined group response is invalid.');
    }

    return AcceptGroupInvitationResult(
      groupId: groupId.trim(),
      alreadyMember: alreadyMember,
    );
  }

  Future<List<GroupInvitationModel>> listInvitations({
    required String groupId,
  }) async {
    final callable = _functions.httpsCallable(
      'listGroupInvitations',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    final result = await callable.call<Map<String, dynamic>>({
      'groupId': groupId,
    });

    final invitations = result.data['invitations'];

    if (invitations is! List) {
      throw const FormatException('The invitation list response is invalid.');
    }

    return invitations.map(GroupInvitationModel.fromMap).toList();
  }

  Future<void> revokeInvitation({required String invitationId}) async {
    final callable = _functions.httpsCallable(
      'revokeGroupInvitation',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    final result = await callable.call<Map<String, dynamic>>({
      'invitationId': invitationId,
    });

    if (result.data['status'] != 'revoked') {
      throw const FormatException(
        'The invitation revocation response is invalid.',
      );
    }
  }
}
