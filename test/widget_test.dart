import 'package:duitwise/app/app.dart';
import 'package:duitwise/features/authentication/application/authentication_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('displays the login screen for a signed-out user', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const DuitWiseApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });
}
