// This service exposes notification permissions, FCM tokens and message events.

import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseMessagingService {
  FirebaseMessagingService(this._messaging);

  final FirebaseMessaging _messaging;

  Future<NotificationSettings> requestPermission() {
    return _messaging.requestPermission(alert: true, badge: true, sound: true);
  }

  Future<String?> getToken() {
    return _messaging.getToken();
  }

  Stream<String> get tokenRefreshes {
    return _messaging.onTokenRefresh;
  }

  Stream<RemoteMessage> get foregroundMessages {
    return FirebaseMessaging.onMessage;
  }

  Stream<RemoteMessage> get notificationOpens {
    return FirebaseMessaging.onMessageOpenedApp;
  }

  Future<RemoteMessage?> getInitialMessage() {
    return _messaging.getInitialMessage();
  }
}
