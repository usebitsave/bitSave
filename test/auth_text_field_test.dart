import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bitSave/ui/components/auth_text_field.dart';

Future<void> _pumpField(
  WidgetTester tester, {
  required bool obscure,
  VoidCallback? onToggle,
  double width = 360,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 640);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: AuthTextField(
            label: 'Password',
            hint: 'Enter your password',
            controller: TextEditingController(),
            obscureText: obscure,
            onToggleObscure: onToggle,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('shows label and hint', (tester) async {
    await _pumpField(tester, obscure: true);

    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('visibility toggle reflects obscure state and fires toggle',
      (tester) async {
    var taps = 0;
    await _pumpField(
      tester,
      obscure: true,
      onToggle: () => taps++,
    );

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(taps, 1);

    await _pumpField(
      tester,
      obscure: false,
      onToggle: () => taps++,
    );
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(taps, 2);
  });

  testWidgets('no overflow at 320dp width', (tester) async {
    await _pumpField(
      tester,
      obscure: true,
      onToggle: () {},
      width: 320,
    );

    expect(tester.takeException(), isNull);
  });
}
