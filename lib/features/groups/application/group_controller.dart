import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/application/authentication_providers.dart';
import '../domain/entities/expense_group.dart';
import '../domain/entities/group_enums.dart';
import '../domain/entities/group_member.dart';
import 'group_providers.dart';

final groupControllerProvider =
    AsyncNotifierProvider<GroupController, void>(
      GroupController.new,
    );

class GroupController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> createGroup({
    required String name,
  }) async {
    final authenticatedUser = ref.read(
      authenticationStateProvider,
    ).value;

    if (authenticatedUser == null) {
      state = AsyncError(
        StateError('The user must be signed in.'),
        StackTrace.current,
      );

      return false;
    }

    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      state = AsyncError(
        ArgumentError('The group name is required.'),
        StackTrace.current,
      );

      return false;
    }

    final group = ExpenseGroup(
      id: '',
      ownerId: authenticatedUser.uid,
      name: trimmedName,
      defaultCurrency: 'MYR',
      status: GroupStatus.active,
    );

    final ownerMembership = GroupMember(
      groupId: '',
      userId: authenticatedUser.uid,
      displayNameSnapshot: authenticatedUser.displayName,
      role: GroupMemberRole.owner,
      status: GroupMemberStatus.active,
    );

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(createGroupProvider)(
        group: group,
        ownerMembership: ownerMembership,
      ),
    );

    return !state.hasError;
  }
}