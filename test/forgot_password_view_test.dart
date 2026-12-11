import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stacked_services/stacked_services.dart';

import 'package:bitSave/app/app.locator.dart';
import 'package:bitSave/ui/views/auth/forgetPasswordView.dart';

class _RecordingSnackbarService extends SnackbarService {
  final List<String> messages = [];

  @override
  void showSnackbar({
    String title = '',
    required String message,
    Function(dynamic)? onTap,
    Duration? duration,
    String? mainButtonTitle,
    void Function()? onMainButtonTapped,
  }) {
    messages.add(message);
  }
}

final _fakeSnackbar = _RecordingSnackbarService();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    setupLocator();
    locator.unregister<SnackbarService>();
    locator.registerSingleton<SnackbarService>(_fakeSnackbar);
  });

  setUp(() {
    _fakeSnackbar.messages.clear();
  });

  Future<void> pumpView(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(400, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: ForgotPasswordView(onSwitch: (_, {email}) {}),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('email step: empty email shows guidance and stays on step 1',
      (tester) async {
    await pumpView(tester);

    expect(find.text('Request Reset Code'), findsOneWidget);
    expect(find.text('Reset code'), findsNothing);

    await tester.tap(find.text('Request Reset Code'));
    await tester.pumpAndSettle();

    expect(_fakeSnackbar.messages,
        contains('Enter your email address to continue.'));
    expect(find.text('Request Reset Code'), findsOneWidget);
  });

  testWidgets('valid email advances to the code step', (tester) async {
    await pumpView(tester);

    await tester.enterText(find.byType(TextField).first, 'ada@example.com');
    await tester.tap(find.text('Request Reset Code'));
    await tester.pumpAndSettle();

    expect(find.text('Reset code'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.textContaining('ada@example.com'), findsOneWidget);
  });

  testWidgets('short code is rejected before continuing', (tester) async {
    await pumpView(tester);

    await tester.enterText(find.byType(TextField).first, 'ada@example.com');
    await tester.tap(find.text('Request Reset Code'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '12');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Enter the 6-digit reset code.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });
}
