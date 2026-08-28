import 'package:duitwise/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('displays the login screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: DuitWiseApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome to DuitWise'), findsOneWidget);
    expect(find.text('Temporary Login'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });
}