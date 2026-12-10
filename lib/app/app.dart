import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/authentication/application/authentication_providers.dart';
import '../features/notifications/application/notification_controller.dart';
import '../features/notifications/application/notification_providers.dart';
import 'router.dart';
import 'theme.dart';

final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> _openNotifications(WidgetRef ref) async {
  final user = await ref.read(authenticationStateProvider.future);

  if (user == null) {
    return;
  }

  ref.read(appRouterProvider).go('${AppRoutes.home}?tab=notifications');
}

class DuitWiseApp extends ConsumerWidget {
  const DuitWiseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authenticationStateProvider, (previous, next) {
      final user = next.value;

      if (user == null || previous?.value?.uid == user.uid) {
        return;
      }

      unawaited(
        ref
            .read(notificationControllerProvider.notifier)
            .registerCurrentDevice(ownerId: user.uid),
      );
    });

    ref.listen(foregroundNotificationProvider, (previous, next) {
      final message = next.value;

      if (message == null) {
        return;
      }

      final notificationOwnerId = message.data['ownerId'];
      final authenticatedUser = ref.read(authenticationStateProvider).value;

      if (notificationOwnerId != null &&
          notificationOwnerId.isNotEmpty &&
          notificationOwnerId != authenticatedUser?.uid) {
        return;
      }

      final title =
          message.notification?.title ?? message.data['title'] ?? 'DuitWise';

      final body = message.notification?.body ?? message.data['body'] ?? '';

      final messenger = _scaffoldMessengerKey.currentState;

      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(body.isEmpty ? title : '$title\n$body')),
        );
    });

    ref.listen(notificationOpenProvider, (previous, next) {
      final message = next.value;

      if (message == null) {
        return;
      }

      unawaited(_openNotifications(ref));
    });

    ref.listen(initialNotificationProvider, (previous, next) {
      final message = next.value;

      if (message == null) {
        return;
      }

      unawaited(_openNotifications(ref));
    });

    final appRouter = ref.watch(appRouterProvider);

    return MaterialApp.router(
      scaffoldMessengerKey: _scaffoldMessengerKey,
      title: 'DuitWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
