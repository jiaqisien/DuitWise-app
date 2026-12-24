// This data source creates, reads and updates user profiles in Firestore.

import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreUserProfileDataSource {
  FirestoreUserProfileDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users {
    return _firestore.collection('users');
  }

  Future<void> createProfile({
    required String uid,
    required String displayName,
    required String email,
    required String baseCurrency,
    required String timezone,
  }) {
    return _users.doc(uid).set({
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'baseCurrency': baseCurrency,
      'timezone': timezone,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getProfile(String uid) {
    return _users.doc(uid).get();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile(String uid) {
    return _users.doc(uid).snapshots();
  }

  Future<void> updateDisplayName({
    required String uid,
    required String displayName,
  }) async {
    final trimmedDisplayName = displayName.trim();
    final membershipSnapshot = await _firestore
        .collectionGroup('members')
        .where('userId', isEqualTo: uid)
        .get();
    final batch = _firestore.batch();

    batch.update(_users.doc(uid), {
      'displayName': trimmedDisplayName,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    for (final membershipDocument in membershipSnapshot.docs) {
      batch.update(membershipDocument.reference, {
        'displayNameSnapshot': trimmedDisplayName,
      });
    }

    await batch.commit();
  }
}
