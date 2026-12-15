// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../constants/app_constants.dart';

/// Terms & Conditions page, opened from the login page (and routable
/// directly at `/terms`).
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalPage(
      title: 'Terms & Conditions',
      icon: Icons.description_rounded,
      intro:
          'Welcome to Groczy. By signing in or using this app, you agree to '
          'the terms below. Please read them carefully before placing an order.',
      sections: [
        _LegalSection('1. Acceptance of these terms', [
          'By creating an account, signing in with Google, or placing an '
              'order through Groczy, you agree to these Terms & Conditions '
              'and our Privacy Policy. If you do not agree, please do not '
              'use the app.',
        ]),
        _LegalSection('2. Your account', [
          '• You sign in using your Google account. Please keep your '
              'account credentials safe — you are responsible for activity '
              'under your account.',
          '• Please provide accurate name, phone number and delivery '
              'address details so we can deliver your order correctly.',
          '• You must be legally able to enter into a contract to use '
              'this service.',
        ]),
        _LegalSection('3. Products, prices and availability', [
          '• Product images are for illustration and may differ slightly '
              'from the actual item.',
          '• Prices and offers may change at any time. The price charged '
              'is the price shown at checkout when you place your order.',
          '• Products are subject to availability. Sold-out items are '
              'not shown for ordering and may return when back in stock.',
          '• Weights and quantities (for example 500g or 1kg) are '
              'indicated on each product.',
        ]),
        _LegalSection('4. Orders and delivery', [
          '• We deliver fresh vegetables and groceries to the same day '
              'in our service areas.',
          '• Delivery charges, if any, are shown clearly at checkout '
              'before you confirm your order.',
          '• Please make sure someone is available at the delivery '
              'address, or follow the delivery instructions in your order.',
          '• If an item in your order is unavailable after ordering, we '
              'will contact you and refund or replace it as appropriate.',
        ]),
        _LegalSection('5. Payments and refunds', [
          '• Payments can be made using the options shown at checkout, '
              'such as online payment, wallet or cash on delivery.',
          '• If an order is cancelled or an item cannot be delivered, '
              'any refund will be issued to your original payment method '
              'or wallet, as applicable, within a reasonable time.',
          '• Please check your items at delivery and report any issue '
              'with your order promptly through the app.',
        ]),
        _LegalSection('6. Cancellations', [
          'You may cancel an order before it is packed or handed to the '
              'delivery partner. Once an order is out for delivery, '
              'cancellation may not be possible.',
        ]),
        _LegalSection('7. Acceptable use', [
          '• Do not misuse the app, attempt fraud, place fake orders, or '
              'try to disrupt the service.',
          '• Do not copy, scrape or resell content from the app without '
              'permission.',
          '• We may suspend accounts that misuse the service.',
        ]),
        _LegalSection('8. Our content', [
          'The Groczy name, logo and app content belong to Groczy or its '
              'licensors and may not be used without permission.',
        ]),
        _LegalSection('9. Limitation of liability', [
          'We work hard to keep product information accurate and food '
              'fresh, but the app is provided on an "as available" basis. '
              'To the extent permitted by law, Groczy is not liable for '
              'indirect or incidental losses arising from use of the '
              'service.',
        ]),
        _LegalSection('10. Changes to these terms', [
          'We may update these terms from time to time. The updated '
              'version will be posted on this page with a new "last '
              'updated" date, and continued use of the app means you '
              'accept the updated terms.',
        ]),
        _LegalSection('11. Contact us', [
          'For questions about these terms, please reach Groczy Support '
              'from the Profile section of the app.',
        ]),
      ],
      footerNote:
          'By continuing to use Groczy, you acknowledge that you have '
          'read and understood these Terms & Conditions.',
    );
  }
}

/// Privacy Policy page, opened from the login page (and routable directly
/// at `/privacy`).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalPage(
      title: 'Privacy Policy',
      icon: Icons.privacy_tip_rounded,
      intro:
          'This policy explains what information Groczy collects when you '
          'use the app, how we use it, and the choices you have.',
      sections: [
        _LegalSection('1. Information we collect', [
          '• Account information: your name, email address and profile '
              'photo when you sign in with Google.',
          '• Order information: delivery address, phone number, items '
              'ordered and order history.',
          '• App activity: your cart and wishlist, which are saved on '
              'your device and account so you can pick up where you '
              'left off.',
          '• Technical information: basic device and usage information '
              'needed to run and secure the app.',
        ]),
        _LegalSection('2. How we use your information', [
          '• To create and secure your account and sign you in.',
          '• To process, deliver and support your orders.',
          '• To show your cart, wishlist and order history.',
          '• To send order updates and important service messages.',
          '• To prevent fraud and misuse, and to improve the app.',
        ]),
        _LegalSection('3. Cookies and local storage', [
          'We store small amounts of information on your device — for '
              'example your cart — so the app works smoothly between '
              'visits. Clearing your browser or app storage will remove '
              'this locally stored information.',
        ]),
        _LegalSection('4. Sharing of information', [
          'We do not sell your personal information. We share only what '
              'is needed with:',
          '• Delivery partners, so they can deliver your order;',
          '• Payment providers, to process payments securely;',
          '• Authorities, where required by law.',
        ]),
        _LegalSection('5. Data retention', [
          'We keep your account and order information for as long as '
              'your account is active or as needed to provide the '
              'service and meet legal obligations.',
        ]),
        _LegalSection('6. Security', [
          'We use reasonable technical and organisational measures to '
              'protect your information. However, no system is completely '
              'secure, so please also keep your Google account safe.',
        ]),
        _LegalSection('7. Your choices', [
          '• You can review and correct your profile and address '
              'information in the app at any time.',
          '• You can sign out of your account whenever you like.',
          '• For access or deletion requests regarding your personal '
              'information, please contact Groczy Support from the '
              'Profile section of the app.',
        ]),
        _LegalSection('8. Children', [
          'Groczy is not directed at children below the age required by '
              'law in your region, and we do not knowingly collect their '
              'personal information.',
        ]),
        _LegalSection('9. Changes to this policy', [
          'We may update this policy from time to time. Updates will be '
              'posted on this page with a new "last updated" date.',
        ]),
        _LegalSection('10. Contact us', [
          'For questions about this Privacy Policy, please reach '
              'Groczy Support from the Profile section of the app.',
        ]),
      ],
      footerNote:
          'Your trust matters to us. We only use your information to '
          'run Groczy and deliver your orders.',
    );
  }
}

// ── Shared legal page layout ──────────────────────────────────────────────────
class _LegalSection {
  final String heading;
  final List<String> paragraphs;
  const _LegalSection(this.heading, this.paragraphs);
}

class _LegalPage extends StatelessWidget {
  final String title;
  final IconData icon;
  final String intro;
  final List<_LegalSection> sections;
  final String footerNote;

  const _LegalPage({
    required this.title,
    required this.icon,
    required this.intro,
    required this.sections,
    required this.footerNote,
  });

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () => _goBack(context),
        ),
        title: const Text('Groczy',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.divider),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(icon,
                                size: 26, color: AppColors.primary),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title,
                                    style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4,
                                        color: AppColors.textPrimary)),
                                const SizedBox(height: 4),
                                const Text('Last updated: 8 December 2026',
                                    style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textHint)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(intro,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.6,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      const Divider(height: 32),
                      ...sections.map((s) => Padding(
                            padding: const EdgeInsets.only(bottom: 22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.heading,
                                    style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark)),
                                const SizedBox(height: 8),
                                ...s.paragraphs.map((p) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 7),
                                      child: Text(p,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              height: 1.65,
                                              color:
                                                  AppColors.textSecondary)),
                                    )),
                              ],
                            ),
                          )),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primarySurface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.eco_rounded,
                                size: 18, color: AppColors.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(footerNote,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.5,
                                      color: AppColors.primaryDark)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
