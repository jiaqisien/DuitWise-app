import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/data/firebase/firebase_providers.dart';
import '../data/services/firebase_messaging_service.dart';
import '../data/services/device_identifier_service.dart';
import '../data/data_sources/firestore_device_token_data_source.dart';
import '../data/repositories/firestore_device_token_repository.dart';
import '../domain/repositories/device_token_repository.dart';
import 'use_cases/register_device_token.dart';
import '../../authentication/application/authentication_providers.dart';
import '../data/data_sources/firestore_user_notification_data_source.dart';
import '../data/repositories/firestore_user_notification_repository.dart';
import '../domain/entities/user_notification.dart';
import '../domain/repositories/user_notification_repository.dart';
import 'use_cases/mark_notification_as_read.dart';

final firebaseMessagingServiceProvider = Provider<FirebaseMessagingService>((
  ref,
) {
  return FirebaseMessagingService(ref.watch(firebaseMessagingProvider));
});

final deviceIdentifierServiceProvider = Provider<DeviceIdentifierService>((
  ref,
) {
  return DeviceIdentifierService();
});

final firestoreDeviceTokenDataSourceProvider =
    Provider<FirestoreDeviceTokenDataSource>((ref) {
      return FirestoreDeviceTokenDataSource(
        ref.watch(firebaseFirestoreProvider),
      );
    });

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository>((ref) {
  return FirestoreDeviceTokenRepository(
    ref.watch(firestoreDeviceTokenDataSourceProvider),
  );
});

final registerDeviceTokenProvider = Provider<RegisterDeviceToken>((ref) {
  return RegisterDeviceToken(ref.watch(deviceTokenRepositoryProvider));
});

final foregroundNotificationProvider = StreamProvider<RemoteMessage>((ref) {
  return ref.watch(firebaseMessagingServiceProvider).foregroundMessages;
});

final notificationOpenProvider = StreamProvider<RemoteMessage>((ref) {
  return ref.watch(firebaseMessagingServiceProvider).notificationOpens;
});

final initialNotificationProvider = FutureProvider<RemoteMessage?>((ref) {
  return ref.watch(firebaseMessagingServiceProvider).getInitialMessage();
});

final firestoreUserNotificationDataSourceProvider =
    Provider<FirestoreUserNotificationDataSource>((ref) {
      return FirestoreUserNotificationDataSource(
        ref.watch(firebaseFirestoreProvider),
      );
    });

final userNotificationRepositoryProvider = Provider<UserNotificationRepository>(
  (ref) {
    return FirestoreUserNotificationRepository(
      ref.watch(firestoreUserNotificationDataSourceProvider),
    );
  },
);

final userNotificationsProvider = StreamProvider<List<UserNotification>>((ref) {
  final user = ref.watch(authenticationStateProvider).value;

  if (user == null) {
    return Stream.value(const []);
  }

  return ref
      .watch(userNotificationRepositoryProvider)
      .watchNotifications(ownerId: user.uid);
});

final markNotificationAsReadProvider = Provider<MarkNotificationAsRead>((ref) {
  return MarkNotificationAsRead(ref.watch(userNotificationRepositoryProvider));
});
