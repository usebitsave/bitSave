import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/data/models/media_model.dart';
import 'package:bitSave/core/data/models/user_model.dart';
import 'package:bitSave/state.dart';
import 'package:bitSave/ui/components/profile_picture.dart';

const _app = MaterialApp(
  home: Scaffold(
    body: Center(child: ProfilePicture(size: 48)),
  ),
);

Future<void> _pumpAvatar(WidgetTester tester) async {
  await tester.pumpWidget(_app);
  await tester.pumpAndSettle();
}

/// File image loading completes on a real IO queue, outside the fake-async
/// zone `pumpAndSettle` controls — so this case needs `runAsync`.
Future<void> _pumpAvatarRealAsync(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.pumpWidget(_app);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pump();
}

void main() {
  tearDown(() {
    profile.value = User();
  });

  testWidgets('falls back to initial when no picture is set', (tester) async {
    profile.value = User(firstName: 'Demo', email: 'demo@bitsave.io');

    await _pumpAvatar(tester);

    expect(find.text('D'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back to initial when local file is missing',
      (tester) async {
    profile.value = User(
      firstName: 'Demo',
      picture: Picture(url: '/nonexistent/avatar.jpg'),
    );

    await _pumpAvatarRealAsync(tester);

    expect(find.text('D'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falls back to initial when remote image fails to load',
      (tester) async {
    profile.value = User(
      firstName: 'Demo',
      picture: Picture(url: 'https://invalid.example.com/avatar.jpg'),
    );

    await _pumpAvatar(tester);

    expect(find.text('D'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
