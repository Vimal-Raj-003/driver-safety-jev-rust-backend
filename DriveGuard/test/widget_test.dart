import 'package:drivesafe_app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('DriveSafe end-to-end splash -> onboarding -> auth -> home smoke test',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DriveSafeRootApp());

    // 01 Splash Screen renders
    expect(find.text('Loading your safety companion...'), findsOneWidget);

    // Advance past 2.2s splash timer to AI Eye Monitoring Onboarding
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('AI Eye Monitoring'), findsOneWidget);

    // Tap Skip to enter Login / Sign Up Screen
    await tester.tap(find.text('Skip'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome Back!'), findsOneWidget);

    // Enter Phone Number -> Send OTP -> Verify & Sign In and verify Home Dashboard loads
    await tester.enterText(find.byType(TextFormField).first, '98765 43210');
    await tester.tap(find.text('Send OTP'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Verify & Sign In'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Hello, Ranjith'), findsOneWidget);
    expect(find.text('All Good!'), findsOneWidget);
  });
}
