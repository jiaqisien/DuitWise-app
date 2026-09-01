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
}
