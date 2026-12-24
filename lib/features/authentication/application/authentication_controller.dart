// This controller manages sign-in, registration, profile updates and sign-out.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'authentication_providers.dart';

final authenticationControllerProvider =
    AsyncNotifierProvider<AuthenticationController, void>(
      AuthenticationController.new,
    );

class AuthenticationController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> signIn({required String email, required String password}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(signInUserProvider)(email: email, password: password),
    );

    return !state.hasError;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(registerUserProvider)(
        name: name,
        email: email,
        password: password,
      ),
    );

    return !state.hasError;
  }

  Future<bool> sendPasswordResetEmail({required String email}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(sendPasswordResetEmailProvider)(email: email),
    );

    return !state.hasError;
  }

  Future<bool> updateDisplayName({
    required String uid,
    required String displayName,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(updateDisplayNameProvider)(
        uid: uid,
        displayName: displayName,
      ),
    );

    return !state.hasError;
  }

  Future<bool> signOut() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() => ref.read(signOutUserProvider)());

    return !state.hasError;
  }
}
