// This controller manages invitation creation, acceptance and revocation.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/accept_group_invitation_result.dart';
import '../domain/entities/created_group_invitation.dart';
import 'group_invitation_providers.dart';
import 'group_providers.dart';

final groupInvitationControllerProvider =
    AsyncNotifierProvider<GroupInvitationController, void>(
      GroupInvitationController.new,
    );

class GroupInvitationController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  void clearState() {
    state = const AsyncData(null);
  }

  Future<CreatedGroupInvitation?> createInvitation({
    required String groupId,
    required int validityDays,
    required int maximumUses,
    required String operationKey,
  }) async {
    CreatedGroupInvitation? createdInvitation;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      createdInvitation = await ref.read(createGroupInvitationProvider)(
        groupId: groupId,
        validityDays: validityDays,
        maximumUses: maximumUses,
        operationKey: operationKey,
      );
    });

    if (state.hasError) {
      return null;
    }

    ref.invalidate(groupInvitationsProvider(groupId));

    return createdInvitation;
  }

  Future<AcceptGroupInvitationResult?> acceptInvitation({
    required String code,
  }) async {
    AcceptGroupInvitationResult? result;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      result = await ref.read(acceptGroupInvitationProvider)(code: code);
    });

    if (state.hasError) {
      return null;
    }

    ref.invalidate(userGroupsProvider);

    return result;
  }

  Future<bool> revokeInvitation({
    required String invitationId,
    required String groupId,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() {
      return ref.read(revokeGroupInvitationProvider)(
        invitationId: invitationId,
      );
    });

    if (state.hasError) {
      return false;
    }

    ref.invalidate(groupInvitationsProvider(groupId));

    return true;
  }
}
