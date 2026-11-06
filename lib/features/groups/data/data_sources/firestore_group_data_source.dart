import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/expense_group.dart';
import '../../domain/entities/group_member.dart';
import '../mappers/expense_group_mapper.dart';
import '../mappers/group_member_mapper.dart';

class FirestoreGroupDataSource {
  FirestoreGroupDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _groups {
    return _firestore.collection('groups');
  }

  Stream<List<ExpenseGroup>> watchUserGroups({
    required String userId,
  }) {
    return _firestore
        .collectionGroup('members')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .asyncMap((membershipSnapshot) async {
          final groupDocuments = await Future.wait(
            membershipSnapshot.docs.map((membershipDocument) async {
              final groupReference =
                  membershipDocument.reference.parent.parent;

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
                first.createdAt ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final secondDate =
                second.createdAt ??
                DateTime.fromMillisecondsSinceEpoch(0);

            return secondDate.compareTo(firstDate);
          });

          return groups;
        });
  }

  Future<ExpenseGroup?> getGroup({
    required String groupId,
  }) async {
    final document = await _groups.doc(groupId).get();

    if (!document.exists) {
      return null;
    }

    return ExpenseGroupMapper.fromFirestore(document);
  }

  Stream<List<GroupMember>> watchGroupMembers({
    required String groupId,
  }) {
    return _groups
        .doc(groupId)
        .collection('members')
        .orderBy('joinedAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(GroupMemberMapper.fromFirestore)
              .toList(),
        );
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
}