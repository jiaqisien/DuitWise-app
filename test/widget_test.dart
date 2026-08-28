import 'package:duitwise/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('displays the DuitWise welcome screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DuitWiseApp()));

    expect(find.text('DuitWise'), findsOneWidget);
    expect(find.text('Welcome to DuitWise'), findsOneWidget);
  });
}
