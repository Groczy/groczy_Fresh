// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groczy_web/constants/app_theme.dart';
import 'package:groczy_web/screens/auth/login_screen.dart';

Widget _app() {
  return ProviderScope(
    child: MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
  );
}

Future<void> _pumpLogin(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app());
  // Let the entrance animation run a little (the floating-veggie loop never
  // settles, so pumpAndSettle cannot be used here).
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('wide layout shows veggie panel and Google sign-in',
      (tester) async {
    await _pumpLogin(tester, const Size(1400, 900));

    expect(find.textContaining('Welcome to Groczy'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.textContaining('straight to'), findsOneWidget);
    expect(find.textContaining('Fresh Veggies'), findsWidgets);
    expect(find.textContaining('Farm Fresh'), findsNothing);
    expect(find.text('Same Day Delivery'), findsWidgets);
    expect(find.textContaining('30 min'), findsNothing);
    expect(find.textContaining('Organic'), findsNothing);
    expect(find.textContaining('Hot'), findsNothing);
    expect(find.textContaining('Crisp'), findsNothing);
    expect(find.text('Continue browsing'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('mobile layout renders without overflow', (tester) async {
    await _pumpLogin(tester, const Size(390, 844));

    expect(find.textContaining('Welcome to Groczy'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.textContaining('Fresh Veggies, Delivered Same Day'),
        findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('small mobile layout renders without overflow', (tester) async {
    await _pumpLogin(tester, const Size(320, 640));

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
