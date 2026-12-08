import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bitSave/core/config/app_config.dart';
import 'package:bitSave/ui/views/legal/legal_views.dart';

Future<void> _pumpLegal(WidgetTester tester, Widget view) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(home: view));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Terms shows title, effective date and first section',
      (tester) async {
    await _pumpLegal(tester, const TermsOfServiceView());

    expect(find.text('Terms of Service'), findsWidgets);
    expect(
      find.textContaining('Effective ${AppConfig.legalEffectiveDate}'),
      findsOneWidget,
    );
    expect(find.textContaining('Version ${AppConfig.termsVersion}'),
        findsOneWidget);
    expect(find.text('1. Acceptance of these Terms'), findsOneWidget);
  });

  testWidgets('Privacy shows title and a known section', (tester) async {
    await _pumpLegal(tester, const PrivacyPolicyView());

    expect(find.text('Privacy Policy'), findsWidgets);
    expect(find.text('1. Information we collect'), findsOneWidget);
  });

  testWidgets('LegalDocumentView renders every provided section',
      (tester) async {
    await _pumpLegal(
      tester,
      const LegalDocumentView(
        title: 'Test Document',
        subtitle: 'Subtitle',
        intro: 'Intro text.',
        sections: [
          LegalSection('Alpha', 'Alpha body.'),
          LegalSection('Beta', 'Beta body.'),
        ],
      ),
    );

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Alpha body.'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.text('Beta body.'), findsOneWidget);
  });
}
