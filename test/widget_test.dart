// KiddyBuddy app widget tests.

import 'package:flutter_test/flutter_test.dart';

import 'package:kiddybuddy_app/main.dart';

void main() {
  testWidgets('KiddyBuddy app launches', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const KiddyBuddyApp());

    // Wait for splash screen and any initialization
    await tester.pump(const Duration(seconds: 1));

    // Verify that the splash screen appears first
    expect(find.text('KiddyBuddy'), findsOneWidget);
  });
}
