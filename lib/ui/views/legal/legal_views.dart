import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../common/app_theme.dart';
import '../../components/bitsave_components.dart';

/// One titled block inside a legal document.
class LegalSection {
  final String title;
  final String body;

  const LegalSection(this.title, this.body);
}

/// Shared reader for the in-app Terms of Service and Privacy Policy.
///
/// Keeping the documents inside the app means users can read them offline and
/// without leaving registration or Profile.
class LegalDocumentView extends StatelessWidget {
  final String title;
  final String subtitle;
  final String intro;
  final List<LegalSection> sections;

  const LegalDocumentView({
    super.key,
    required this.title,
    required this.subtitle,
    required this.intro,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    return Scaffold(
      backgroundColor: bs.background,
      appBar: BitSaveAppBar(title: title),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.base),
            children: [
              BitSaveCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      style: AppTextStyles.caption(color: bs.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Effective ${AppConfig.legalEffectiveDate} · '
                      'Version ${AppConfig.termsVersion}',
                      style: AppTextStyles.caption(color: bs.textSecondary)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              Text(
                intro,
                style: AppTextStyles.body(color: bs.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              ...sections.map(
                (section) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        style: AppTextStyles.heading3(color: bs.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        section.body,
                        style: AppTextStyles.body(color: bs.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(color: bs.border.withValues(alpha: 0.6)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Questions about this document? Email '
                '${AppConfig.supportEmail}.',
                style: AppTextStyles.caption(color: bs.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class TermsOfServiceView extends StatelessWidget {
  const TermsOfServiceView({super.key});

  static const List<LegalSection> _sections = [
    LegalSection(
      '1. Acceptance of these Terms',
      'By creating a bitSave account or using the app, you agree to these Terms '
          'and our Privacy Policy. If you do not agree, do not use the service.',
    ),
    LegalSection(
      '2. Eligibility',
      'You must be at least 18 years old and legally able to enter into a '
          'contract. You are responsible for complying with the laws that apply '
          'to you, including tax and foreign-exchange rules.',
    ),
    LegalSection(
      '3. Your account',
      'Provide accurate registration details and keep them up to date. You are '
          'responsible for activity under your account and for keeping your '
          'password, transaction PIN and device secure. Contact support '
          'immediately if you suspect unauthorised access.',
    ),
    LegalSection(
      '4. Naira and Bitcoin services',
      'bitSave lets you buy, hold, send and receive Bitcoin and fund purchases '
          'in Naira through third-party payment providers. Quotes are estimates '
          'and can expire. Bitcoin prices are volatile: the Naira value of your '
          'Bitcoin can rise or fall, and past performance is not a promise of '
          'future results. Nothing in the app is investment advice.',
    ),
    LegalSection(
      '5. Fees and third parties',
      'Conversion, network and payout fees are shown before you confirm a '
          'transaction. Payments, bank transfers, identity checks and Bitcoin '
          'delivery may be performed by regulated partners. Their terms and '
          'processing times also apply.',
    ),
    LegalSection(
      '6. Wallet and recovery responsibility',
      'Your Bitcoin wallet is self-custodial. bitSave does not store your '
          'private keys or recovery phrase on its servers. You are solely '
          'responsible for backing up your recovery phrase offline and for any '
          'loss caused by losing it or sharing it with someone else.',
    ),
    LegalSection(
      '7. Acceptable use',
      'Do not use bitSave to break the law, commit fraud, launder money, finance '
          'prohibited activities, interfere with the service, or attempt to '
          'access another user\'s account or data.',
    ),
    LegalSection(
      '8. Suspension and termination',
      'We may suspend or close an account where required by law, where we '
          'suspect abuse or fraud, or where a partner cannot complete required '
          'checks. You may stop using the app at any time.',
    ),
    LegalSection(
      '9. Disclaimers and liability',
      'The service is provided on an "as available" basis. To the extent '
          'permitted by law, bitSave is not liable for indirect losses, market '
          'movements, third-party outages, or losses caused by you sharing '
          'credentials or recovery details. Nothing here limits rights that '
          'cannot be limited by law.',
    ),
    LegalSection(
      '10. Changes to these Terms',
      'We may update these Terms as the product or regulations change. Material '
          'changes will be surfaced in the app before they take effect. The '
          'effective date and version above always identify the current copy.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Terms of Service',
      subtitle: 'The rules for using bitSave.',
      intro:
          'These Terms explain the agreement between you and bitSave when you '
          'use the app, buy or hold Bitcoin, or move money through our '
          'partners. Please read them carefully.',
      sections: _sections,
    );
  }
}

class PrivacyPolicyView extends StatelessWidget {
  const PrivacyPolicyView({super.key});

  static const List<LegalSection> _sections = [
    LegalSection(
      '1. Information we collect',
      'Account details you provide (such as name, email and phone number), '
          'identity information when verification is enabled, transaction '
          'records, support messages, and limited device and app diagnostics '
          'needed to keep the service secure and working.',
    ),
    LegalSection(
      '2. How we use your information',
      'To create and secure your account, process deposits, purchases, sends '
          'and withdrawals, prevent fraud and abuse, meet legal and regulatory '
          'obligations, provide support, and improve the app.',
    ),
    LegalSection(
      '3. Legal basis',
      'We process personal data to perform our contract with you, to comply '
          'with legal obligations, to protect against fraud, and where you have '
          'given consent. Where consent is the basis, you can withdraw it at any '
          'time, though this may limit some features.',
    ),
    LegalSection(
      '4. Sharing',
      'We share only what is necessary with payment, banking, identity '
          'verification, cloud hosting and support providers that help us run '
          'the service. We do not sell your personal data. We may disclose data '
          'where required by law or to protect users and the service.',
    ),
    LegalSection(
      '5. Security',
      'Authentication tokens are stored in the device secure storage, your '
          'transaction PIN is stored only as a SHA-256 hash, and data in transit '
          'uses encrypted connections. No system is perfectly secure, so keep '
          'your device, password and PIN private.',
    ),
    LegalSection(
      '6. Retention',
      'We keep account and transaction records for as long as your account is '
          'active and for the period required by financial, tax and '
          'anti-money-laundering rules. Diagnostic data is kept only as long as '
          'needed for security and improvement.',
    ),
    LegalSection(
      '7. Your rights',
      'Subject to applicable law, including the Nigeria Data Protection Act '
          '2023, you may request access to your data, correct inaccurate '
          'details, ask for deletion where retention is not required, withdraw '
          'consent, or object to certain processing. Contact support to make a '
          'request.',
    ),
    LegalSection(
      '8. Children',
      'bitSave is not intended for anyone under 18. We do not knowingly collect '
          'personal data from children.',
    ),
    LegalSection(
      '9. International transfers',
      'Some providers may process data outside Nigeria. Where that happens, we '
          'take steps to ensure an appropriate level of protection is in place.',
    ),
    LegalSection(
      '10. Changes to this Policy',
      'We may update this Policy as the service or regulations change. The '
          'effective date and version above identify the current copy, and '
          'material changes will be surfaced in the app.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Privacy Policy',
      subtitle: 'How bitSave handles your personal data.',
      intro: 'This Policy explains what we collect, why we collect it, who we '
          'share it with, and the choices you have. It applies to the bitSave '
          'mobile app and related support channels.',
      sections: _sections,
    );
  }
}
