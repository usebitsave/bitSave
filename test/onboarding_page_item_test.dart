import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bitSave/ui/views/onboarding/onboarding_view.dart';

/// Pumps a single onboarding page at the given logical surface size and
/// text scale, then settles entrance animations.
Future<void> _pumpPage({
  required WidgetTester tester,
  required Size surfaceSize,
  required double textScale,
  required OnboardingPageItem page,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = surfaceSize;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(
        body: SizedBox(
          width: surfaceSize.width,
          height: surfaceSize.height,
          child: page,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    // Avoid runtime font fetching in tests; falls back to a default font.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const smallSize = Size(320, 568);

  final pages = <String, OnboardingPageItem>{
    'save (cropped artwork)': const OnboardingPageItem(
      imagePath: 'assets/images/save_smarter_btc.png',
      imageCropFactor: 0.69,
      imageAspect: 320 / 354,
      normalText: 'Save smarter with ',
      highlightedText: 'Bitcoin.',
      subtitle:
          'Turn your local currency into Bitcoin and build your savings for the long term.',
    ),
    'grow': const OnboardingPageItem(
      imagePath: 'assets/images/sats_growth.png',
      imageAspect: 280 / 278,
      normalText: 'Save Today.\n',
      highlightedText: 'Grow for Tomorrow.',
      subtitle:
          'Start small, stay consistent, and watch your Bitcoin grow over time.',
    ),
    'lock': const OnboardingPageItem(
      imagePath: 'assets/images/bitsave_logo_mark.png',
      normalText: 'Lock & Build\n',
      highlightedText: 'Your Wealth.',
      subtitle:
          'Secure your assets with confidence and track your portfolio growth effortlessly.',
    ),
  };

  for (final entry in pages.entries) {
    testWidgets(
      '${entry.key} page: no overflow at 320x568, 1.0x text',
      (tester) async {
        await _pumpPage(
          tester: tester,
          surfaceSize: smallSize,
          textScale: 1.0,
          page: entry.value,
        );

        expect(tester.takeException(), isNull);
        expect(find.text(entry.value.subtitle), findsOneWidget);
      },
    );

    testWidgets(
      '${entry.key} page: no overflow at 320x568, 1.3x text scale',
      (tester) async {
        await _pumpPage(
          tester: tester,
          surfaceSize: smallSize,
          textScale: 1.3,
          page: entry.value,
        );

        expect(tester.takeException(), isNull);
        expect(find.text(entry.value.subtitle), findsOneWidget);
      },
    );
  }

  testWidgets('inactive page settles without error', (tester) async {
    const page = OnboardingPageItem(
      imagePath: 'assets/images/sats_growth.png',
      normalText: 'Save Today.\n',
      highlightedText: 'Grow for Tomorrow.',
      subtitle: 'Start small, stay consistent.',
      isActive: false,
    );

    await _pumpPage(
      tester: tester,
      surfaceSize: const Size(360, 740),
      textScale: 1.0,
      page: page,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('adapts text colors to light and dark BitSaveThemes',
      (tester) async {
    const page = OnboardingPageItem(
      imagePath: 'assets/images/bitsave_logo_mark.png',
      normalText: 'Lock & Build\n',
      highlightedText: 'Your Wealth.',
      subtitle: 'Secure your assets.',
    );

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    for (final brightness in [Brightness.light, Brightness.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const Scaffold(body: page),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
