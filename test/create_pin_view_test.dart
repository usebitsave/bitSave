import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/app/app.locator.dart';
import 'package:bitSave/ui/views/auth/create_pin_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    setupLocator();
  });

  testWidgets('keypad digits fill dots and backspace clears one',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: CreatePinScreen(onSwitch: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create a transaction PIN'), findsOneWidget);
    expect(find.bySemanticsLabel('PIN entry, 0 of 4 digits entered'),
        findsOneWidget);

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('PIN entry, 1 of 4 digits entered'),
        findsOneWidget);

    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('PIN entry, 2 of 4 digits entered'),
        findsOneWidget);

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('PIN entry, 1 of 4 digits entered'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirm phase: mismatch shows error and clears entry',
      (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: CreatePinScreen(onSwitch: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pumpAndSettle();
    }

    // First entry complete -> confirmation phase.
    expect(find.text('Confirm your PIN'), findsOneWidget);
    expect(find.bySemanticsLabel('PIN entry, 0 of 4 digits entered'),
        findsOneWidget);

    for (final digit in ['1', '2', '3', '5']) {
      await tester.tap(find.text(digit));
      await tester.pumpAndSettle();
    }

    expect(find.text('PINs do not match. Try again.'), findsOneWidget);
    expect(find.bySemanticsLabel('PIN entry, 0 of 4 digits entered'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
