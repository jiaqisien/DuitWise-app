// This data source manages group records, memberships and guest participants.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_guest.dart';
import '../../domain/entities/group_member.dart';
import '../mappers/expense_group_mapper.dart';
import '../mappers/group_guest_mapper.dart';
import '../mappers/group_member_mapper.dart';

class FirestoreGroupDataSource {
  FirestoreGroupDataSource(this._firestore, this._functions);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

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

    if (groupId.isEmpty) {
      throw ArgumentError('The group is required.');
    }

    if (createdBy.isEmpty) {
      throw ArgumentError('The guest creator is required.');
    }

    final callable = _functions.httpsCallable(
      'createGroupGuest',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
    );

    final result = await callable.call<Map<String, dynamic>>({
      'groupId': groupId,
      'displayName': trimmedDisplayName,
    });

    final guestId = result.data['guestId'];

    if (guestId is! String || guestId.isEmpty) {
      throw const FormatException('The created guest response is invalid.');
    }

    return guestId;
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

    final groupDocument = _groups.doc(groupId);
    final guestDocument = groupDocument.collection('guests').doc(guestId);

    final expenseSnapshot = await groupDocument
        .collection('expenses')
        .where('participantIds', arrayContains: guestId)
        .get();

    final backfills =
        <
          ({
            DocumentReference<Map<String, dynamic>> document,
            Map<String, Object?> data,
          })
        >[];

    for (final expenseDocument in expenseSnapshot.docs) {
      final expenseData = expenseDocument.data();

      final allocationSnapshot = await expenseDocument.reference
          .collection('allocations')
          .doc(guestId)
          .get();

      final allocationData = allocationSnapshot.data();
      final shareMinor = allocationData?['shareMinor'];
      final outstandingMinor = allocationData?['outstandingMinor'];

      if (shareMinor is! int ||
          shareMinor <= 0 ||
          outstandingMinor is! int ||
          outstandingMinor > 0) {
        continue;
      }

      final settlementSnapshot = await expenseDocument.reference
          .collection('settlements')
          .where('participantId', isEqualTo: guestId)
          .get();

      QueryDocumentSnapshot<Map<String, dynamic>>? latestSettlement;

      for (final settlementDocument in settlementSnapshot.docs) {
        final paidAt = settlementDocument.data()['paidAt'];
        final latestPaidAt = latestSettlement?.data()['paidAt'];

        if (paidAt is Timestamp &&
            (latestPaidAt is! Timestamp ||
                paidAt.compareTo(latestPaidAt) > 0)) {
          latestSettlement = settlementDocument;
        }
      }

      if (latestSettlement == null) {
        continue;
      }

      final settlementData = latestSettlement.data();
      final personalTransactionId = latestSettlement.id;
      final personalTransactionDocument = _firestore
          .collection('users')
          .doc(linkedUserId)
          .collection('personalTransactions')
          .doc(personalTransactionId);

      final existingPersonalTransaction = await personalTransactionDocument
          .get();

      if (existingPersonalTransaction.exists) {
        continue;
      }

      backfills.add((
        document: personalTransactionDocument,
        data: {
          'ownerId': linkedUserId,
          'type': 'expense',
          'amountMinor': shareMinor,
          'currency': expenseData['currency'],
          'occurredAt': settlementData['paidAt'],
          'categoryId': expenseData['categoryId'] as String? ?? 'expense_other',
          'paymentMethod': settlementData['paymentMethod'],
          'note': 'Group expense: ${expenseData['title']}',
          'receiptDetails': null,
          'source': 'settlement',
          'groupId': groupId,
          'groupExpenseId': expenseDocument.id,
          'settlementId': latestSettlement.id,
          'recurringExpenseId': null,
          'syncKey': latestSettlement.id,
          'status': 'confirmed',
          'aiAssisted': expenseData['aiAssisted'],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      ));
    }

    final batch = _firestore.batch();

    batch.update(guestDocument, {
      'linkedUserId': linkedUserId,
      'linkedAt': FieldValue.serverTimestamp(),
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final backfill in backfills) {
      batch.set(backfill.document, backfill.data);
    }

    await batch.commit();
  }
}
