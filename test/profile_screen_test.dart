// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groczy_web/constants/app_theme.dart';
import 'package:groczy_web/models/models.dart';
import 'package:groczy_web/providers/providers.dart';
import 'package:groczy_web/screens/profile/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app({List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
  );
}

/// Renders [ProfileOverview] on its own — no Firebase, no navigation bar.
Widget _overview({
  required UserModel user,
  List<OrderModel> orders = const [],
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: SingleChildScrollView(
        child: ProfileOverview(
          user: user,
          ordersAsync: AsyncValue.data(orders),
        ),
      ),
    ),
  );
}

Future<void> _pumpProfile(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_app(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    authStateProvider.overrideWith((ref) => Stream.value(null)),
    currentUserProvider.overrideWith((ref) => Stream.value(null)),
  ]));
  await tester.pump(const Duration(milliseconds: 400));
}

AddressModel _address({
  required String id,
  String label = 'Home',
  bool isDefault = false,
}) {
  return AddressModel(
    id: id,
    label: label,
    fullAddress: '12 Market Road',
    landmark: 'Near the temple',
    city: 'Pune',
    state: 'Maharashtra',
    pincode: '411001',
    name: 'Asha Verma',
    contact: '9876543210',
    latitude: 0,
    longitude: 0,
    isDefault: isDefault,
  );
}

UserModel _user({
  List<AddressModel> addresses = const [],
  String? defaultAddressId,
  String referralCode = 'GrocZY1234',
}) {
  return UserModel(
    uid: 'uid-1',
    name: 'Asha Verma',
    phone: '9876543210',
    email: 'asha@example.com',
    photoUrl: null,
    addresses: addresses,
    defaultAddressId: defaultAddressId,
    walletBalance: 250.5,
    loyaltyPoints: 120,
    createdAt: DateTime(2025, 4, 12),
    referralCode: referralCode,
    totalOrders: 7,
    totalReferrals: 2,
  );
}

void main() {
  group('ProfileScreen', () {
    testWidgets('shows a sign-in prompt when logged out', (tester) async {
      await _pumpProfile(tester, const Size(1400, 900));

      expect(find.text('Login to view your profile'), findsOneWidget);
      // The navbar also renders a "Login" button, so target the dialog one.
      expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
      expect(find.text('My Account'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('mobile layout renders without overflow', (tester) async {
      await _pumpProfile(tester, const Size(390, 844));

      expect(find.text('Login to view your profile'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('ProfileOverview', () {
    testWidgets('shows identity, stats and referral code', (tester) async {
      await tester.pumpWidget(_overview(user: _user()));
      await tester.pump(const Duration(milliseconds: 200));

      // Identity
      expect(find.text('Asha Verma'), findsWidgets);
      expect(find.text('9876543210'), findsWidgets);
      expect(find.text('asha@example.com'), findsOneWidget);
      expect(find.textContaining('Member since'), findsOneWidget);

      // Stats
      expect(find.text('₹250.50'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Referral
      expect(find.text('GrocZY1234'), findsOneWidget);

      // Sections
      expect(find.text('Saved addresses'), findsOneWidget);
      expect(find.text('Recent orders'), findsOneWidget);
      expect(find.text('Quick links'), findsOneWidget);
      expect(find.text('Help & legal'), findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('renders saved addresses with a default badge', (tester) async {
      await tester.pumpWidget(_overview(
        user: _user(
          addresses: [
            _address(id: 'a1', label: 'Home', isDefault: true),
            _address(id: 'a2', label: 'Work'),
          ],
          defaultAddressId: 'a1',
        ),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('12 Market Road'), findsNWidgets(2));
      expect(find.text('Pune, Maharashtra, 411001'), findsNWidgets(2));
      expect(find.text('Landmark: Near the temple'), findsNWidgets(2));
      expect(find.text('Default'), findsOneWidget);
      expect(find.text('2 addresses saved'), findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('shows an empty state when there are no addresses',
        (tester) async {
      await tester.pumpWidget(_overview(user: _user()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('No saved addresses yet'), findsOneWidget);
      expect(find.textContaining('You have not placed any orders yet'),
          findsOneWidget);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('mobile layout renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_overview(
        user: _user(addresses: [_address(id: 'a1')]),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Asha Verma'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('small mobile layout renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_overview(user: _user()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('AddressModel.copyWith', () {
    test('replaces only the supplied fields', () {
      final base = _address(id: 'a1', isDefault: true);
      final copy = base.copyWith(label: 'Work');

      expect(copy.id, 'a1');
      expect(copy.label, 'Work');
      expect(copy.fullAddress, base.fullAddress);
      expect(copy.pincode, base.pincode);
      expect(copy.isDefault, isTrue, reason: 'untouched fields are preserved');
    });

    test('can clear the default flag', () {
      final base = _address(id: 'a1', isDefault: true);
      expect(base.copyWith(isDefault: false).isDefault, isFalse);
    });
  });
}
