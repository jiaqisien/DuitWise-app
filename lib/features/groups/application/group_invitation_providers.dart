import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../data/data_sources/firebase_group_invitation_data_source.dart';
import '../data/repositories/firebase_group_invitation_repository.dart';
import '../domain/entities/group_invitation.dart';
import '../domain/repositories/group_invitation_repository.dart';
import 'use_cases/accept_group_invitation.dart';
import 'use_cases/create_group_invitation.dart';
import 'use_cases/list_group_invitations.dart';
import 'use_cases/revoke_group_invitation.dart';

final groupInvitationDataSourceProvider =
    Provider<FirebaseGroupInvitationDataSource>((ref) {
      return FirebaseGroupInvitationDataSource(
        ref.watch(firebaseFunctionsProvider),
      );
    });

final groupInvitationRepositoryProvider = Provider<GroupInvitationRepository>((
  ref,
) {
  return FirebaseGroupInvitationRepository(
    ref.watch(groupInvitationDataSourceProvider),
  );
});

final createGroupInvitationProvider = Provider<CreateGroupInvitation>((ref) {
  return CreateGroupInvitation(ref.watch(groupInvitationRepositoryProvider));
});

final acceptGroupInvitationProvider = Provider<AcceptGroupInvitation>((ref) {
  return AcceptGroupInvitation(ref.watch(groupInvitationRepositoryProvider));
});

final listGroupInvitationsProvider = Provider<ListGroupInvitations>((ref) {
  return ListGroupInvitations(ref.watch(groupInvitationRepositoryProvider));
});

final revokeGroupInvitationProvider = Provider<RevokeGroupInvitation>((ref) {
  return RevokeGroupInvitation(ref.watch(groupInvitationRepositoryProvider));
});

final groupInvitationsProvider = FutureProvider.autoDispose
    .family<List<GroupInvitation>, String>((ref, groupId) {
      return ref.watch(listGroupInvitationsProvider)(groupId: groupId);
    });
