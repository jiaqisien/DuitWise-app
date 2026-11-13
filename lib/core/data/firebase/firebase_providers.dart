import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _useFirestoreEmulator = bool.fromEnvironment(
  'USE_FIRESTORE_EMULATOR',
  defaultValue: false,
);

const _useFunctionsEmulator = bool.fromEnvironment(
  'USE_FUNCTIONS_EMULATOR',
  defaultValue: false,
);

const _firestoreEmulatorHost = String.fromEnvironment(
  'FIRESTORE_EMULATOR_HOST',
  defaultValue: 'localhost',
);

const _functionsEmulatorHost = String.fromEnvironment(
  'FUNCTIONS_EMULATOR_HOST',
  defaultValue: 'localhost',
);

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  final firestore = FirebaseFirestore.instance;

  if (kDebugMode && _useFirestoreEmulator) {
    firestore.useFirestoreEmulator(_firestoreEmulatorHost, 8080);
  }

  return firestore;
});

final firebaseMessagingProvider = Provider<FirebaseMessaging>((ref) {
  return FirebaseMessaging.instance;
});

final firebaseFunctionsProvider = Provider<FirebaseFunctions>((ref) {
  final functions = FirebaseFunctions.instanceFor(region: 'asia-southeast1');

  if (kDebugMode && _useFunctionsEmulator) {
    functions.useFunctionsEmulator(_functionsEmulatorHost, 5001);
  }

  return functions;
});
