// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:groczy_web/constants/app_constants.dart';
import 'package:groczy_web/constants/app_theme.dart';
import 'package:groczy_web/screens/auth/login_screen.dart';
import 'package:groczy_web/screens/legal/legal_screens.dart';

Widget _legalApp(Widget home) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: home,
  );
}

void main() {
  testWidgets('Terms page shows title and sections', (tester) async {
    await tester.pumpWidget(_legalApp(const TermsScreen()));
    await tester.pump();

    expect(find.widgetWithText(AppBar, 'Groczy'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.textContaining('Acceptance of these terms'), findsOneWidget);
    expect(find.textContaining('Same Day'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Privacy page shows title and sections', (tester) async {
    await tester.pumpWidget(_legalApp(const PrivacyScreen()));
    await tester.pump();

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(
        find.textContaining('Information we collect'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login links open legal pages and back returns',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: AppRoutes.login,
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.terms,
          builder: (_, __) => const TermsScreen(),
        ),
        GoRoute(
          path: AppRoutes.privacy,
          builder: (_, __) => const PrivacyScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    // Let the staggered entrance finish so the footer links are settled.
    await tester.pump(const Duration(milliseconds: 1200));

    // Terms & Conditions link → Terms page.
    await tester.tap(find.text('Terms & Conditions'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(TermsScreen), findsOneWidget);

    // Back → login again.
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(TermsScreen), findsNothing);

    // Privacy Policy link → Privacy page.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Privacy Policy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PrivacyScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
