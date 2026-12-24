// This controller registers and unregisters device tokens for the current user.

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/device_token.dart';
import 'notification_providers.dart';

final notificationControllerProvider =
    AsyncNotifierProvider<NotificationController, void>(
      NotificationController.new,
    );

class NotificationController extends AsyncNotifier<void> {
  StreamSubscription<String>? _tokenRefreshSubscription;

  @override
  FutureOr<void> build() {
    ref.onDispose(() {
      final subscription = _tokenRefreshSubscription;

      if (subscription != null) {
        unawaited(subscription.cancel());
      }
    });
  }

  Future<void> registerCurrentDevice({required String ownerId}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final messagingService = ref.read(firebaseMessagingServiceProvider);

      final permission = await messagingService.requestPermission();

      final permissionGranted =
          permission.authorizationStatus == AuthorizationStatus.authorized ||
          permission.authorizationStatus == AuthorizationStatus.provisional;

      if (!permissionGranted) {
        return;
      }

      final fcmToken = await messagingService.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        throw StateError('Firebase Messaging did not provide a device token.');
      }

      await _registerToken(ownerId: ownerId, fcmToken: fcmToken);

      await _tokenRefreshSubscription?.cancel();

      _tokenRefreshSubscription = messagingService.tokenRefreshes.listen((
        refreshedToken,
      ) {
        unawaited(
          _registerToken(ownerId: ownerId, fcmToken: refreshedToken).onError((
            error,
            stackTrace,
          ) {
            state = AsyncError(
              error ??
                  StateError('The refreshed token could not be registered.'),
              stackTrace,
            );
          }),
        );
      });
    });
  }

  Future<void> _registerToken({
    required String ownerId,
    required String fcmToken,
  }) async {
    final deviceId = await ref
        .read(deviceIdentifierServiceProvider)
        .getOrCreateDeviceId();

    await ref.read(registerDeviceTokenProvider)(
      ownerId: ownerId,
      deviceId: deviceId,
      fcmToken: fcmToken,
      platform: kIsWeb ? DevicePlatform.web : DevicePlatform.android,
    );
  }

  Future<void> unregisterCurrentDevice({required String ownerId}) async {
    final deviceId = await ref
        .read(deviceIdentifierServiceProvider)
        .getOrCreateDeviceId();

    await ref
        .read(deviceTokenRepositoryProvider)
        .disableDeviceToken(ownerId: ownerId, deviceId: deviceId);

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
  }
}
