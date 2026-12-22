import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../../authentication/application/authentication_providers.dart';
import '../data/data_sources/firestore_group_data_source.dart';
import '../data/repositories/firestore_group_repository.dart';
import '../domain/entities/expense_group.dart';
import '../domain/entities/group_member.dart';
import '../domain/entities/group_guest.dart';
import '../domain/repositories/group_repository.dart';
import 'use_cases/create_group.dart';
import 'use_cases/get_group.dart';
import 'use_cases/watch_group_members.dart';
import 'use_cases/watch_user_groups.dart';
import 'use_cases/archive_group.dart';

final groupDataSourceProvider = Provider<FirestoreGroupDataSource>((ref) {
  return FirestoreGroupDataSource(
    ref.watch(firebaseFirestoreProvider),
    ref.watch(firebaseFunctionsProvider),
  );
});

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return FirestoreGroupRepository(ref.watch(groupDataSourceProvider));
});

final createGroupProvider = Provider<CreateGroup>((ref) {
  return CreateGroup(ref.watch(groupRepositoryProvider));
});

final archiveGroupProvider = Provider<ArchiveGroup>((ref) {
  return ArchiveGroup(ref.watch(groupRepositoryProvider));
});

final getGroupProvider = Provider<GetGroup>((ref) {
  return GetGroup(ref.watch(groupRepositoryProvider));
});

final watchUserGroupsProvider = Provider<WatchUserGroups>((ref) {
  return WatchUserGroups(ref.watch(groupRepositoryProvider));
});

final watchGroupMembersProvider = Provider<WatchGroupMembers>((ref) {
  return WatchGroupMembers(ref.watch(groupRepositoryProvider));
});

final userGroupsProvider = StreamProvider.autoDispose<List<ExpenseGroup>>((
  ref,
) {
  final authenticationState = ref.watch(authenticationStateProvider);

  return authenticationState.when(
    loading: () => Stream.value(const <ExpenseGroup>[]),
    error: (error, stackTrace) => Stream.error(error, stackTrace),
    data: (authenticatedUser) {
      if (authenticatedUser == null) {
        return Stream.value(const <ExpenseGroup>[]);
      }

      return ref.watch(watchUserGroupsProvider)(userId: authenticatedUser.uid);
    },
  );
});

final groupMembersProvider = StreamProvider.autoDispose
    .family<List<GroupMember>, String>((ref, groupId) {
      return ref.watch(watchGroupMembersProvider)(groupId: groupId);
    });

final groupGuestsProvider = StreamProvider.autoDispose
    .family<List<GroupGuest>, String>((ref, groupId) {
      return ref
          .watch(groupRepositoryProvider)
          .watchGroupGuests(groupId: groupId);
    });
