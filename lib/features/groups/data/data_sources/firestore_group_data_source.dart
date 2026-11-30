import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_guest.dart';
import '../../domain/entities/group_member.dart';
import '../mappers/expense_group_mapper.dart';
import '../mappers/group_guest_mapper.dart';
import '../mappers/group_member_mapper.dart';

class FirestoreGroupDataSource {
  FirestoreGroupDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _groups {
    return _firestore.collection('groups');
  }

  Stream<List<ExpenseGroup>> watchUserGroups({required String userId}) {
    return _firestore
        .collectionGroup('members')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .asyncMap((membershipSnapshot) async {
          final groupDocuments = await Future.wait(
            membershipSnapshot.docs.map((membershipDocument) async {
              final groupReference = membershipDocument.reference.parent.parent;

              if (groupReference == null) {
                return null;
              }

              return groupReference.get();
            }),
          );

          final groups = groupDocuments
              .whereType<DocumentSnapshot<Map<String, dynamic>>>()
              .where((document) => document.exists)
              .map(ExpenseGroupMapper.fromFirestore)
              .where((group) => group.status.name == 'active')
              .toList();

          groups.sort((first, second) {
            final firstDate =
                first.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final secondDate =
                second.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

            return secondDate.compareTo(firstDate);
          });

          return groups;
        });
  }

  Future<ExpenseGroup?> getGroup({required String groupId}) async {
    final document = await _groups.doc(groupId).get();

    if (!document.exists) {
      return null;
    }

    return ExpenseGroupMapper.fromFirestore(document);
  }

  Stream<List<GroupMember>> watchGroupMembers({required String groupId}) {
    return _groups
        .doc(groupId)
        .collection('members')
        .orderBy('joinedAt')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(GroupMemberMapper.fromFirestore).toList(),
        );
  }

  Stream<List<GroupGuest>> watchGroupGuests({required String groupId}) {
    return _groups.doc(groupId).collection('guests').snapshots().map((
      snapshot,
    ) {
      final guests = snapshot.docs.map(GroupGuestMapper.fromFirestore).toList();

      guests.sort(
        (first, second) => first.displayName.toLowerCase().compareTo(
          second.displayName.toLowerCase(),
        ),
      );

      return guests;
    });
  }

  Future<String> createGroup({
    required ExpenseGroup group,
    required GroupMember ownerMembership,
  }) async {
    final groupDocument = _groups.doc();
    final ownerDocument = groupDocument
        .collection('members')
        .doc(ownerMembership.userId);

    final batch = _firestore.batch();

    batch.set(groupDocument, {
      ...ExpenseGroupMapper.toFirestore(group),
      'groupId': groupDocument.id,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(ownerDocument, {
      ...GroupMemberMapper.toFirestore(ownerMembership),
      'groupId': groupDocument.id,
      'joinedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    return groupDocument.id;
  }

  Future<String> createGroupGuest({
    required String groupId,
    required String displayName,
    required String createdBy,
  }) async {
    final trimmedDisplayName = displayName.trim();

    if (trimmedDisplayName.isEmpty) {
      throw ArgumentError('The guest name is required.');
    }

    final guestDocument = _groups.doc(groupId).collection('guests').doc();

    final guest = GroupGuest(
      guestId: guestDocument.id,
      groupId: groupId,
      displayName: trimmedDisplayName,
      createdBy: createdBy,
      active: true,
    );

    await guestDocument.set({
      ...GroupGuestMapper.toFirestore(guest),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return guestDocument.id;
  }

  Future<void> archiveGroup({
    required String groupId,
    required String ownerId,
  }) async {
    if (groupId.isEmpty) {
      throw ArgumentError('The group is required.');
    }

    if (ownerId.isEmpty) {
      throw ArgumentError('The group owner is required.');
    }

    final groupDocument = _groups.doc(groupId);
    final unsettledExpenses = await groupDocument
        .collection('expenses')
        .where('settlementStatus', whereIn: ['unsettled', 'partiallySettled'])
        .limit(1)
        .get();

    if (unsettledExpenses.docs.isNotEmpty) {
      throw StateError(
        'Settle all outstanding balances before archiving this group.',
      );
    }

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(groupDocument);

      if (!groupSnapshot.exists) {
        throw StateError('The group no longer exists.');
      }

      final groupData = groupSnapshot.data();

      if (groupData?['ownerId'] != ownerId) {
        throw StateError('Only the group owner can archive this group.');
      }

      if (groupData?['status'] == 'archived') {
        return;
      }

      transaction.update(groupDocument, {
        'status': 'archived',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> linkGroupGuest({
    required String groupId,
    required String guestId,
    required String linkedUserId,
  }) async {
    if (groupId.isEmpty) {
      throw ArgumentError('The group is required.');
    }

    if (guestId.isEmpty) {
      throw ArgumentError('The guest is required.');
    }

    if (linkedUserId.isEmpty) {
      throw ArgumentError('The registered member is required.');
    }

    await _groups.doc(groupId).collection('guests').doc(guestId).update({
      'linkedUserId': linkedUserId,
      'linkedAt': FieldValue.serverTimestamp(),
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
