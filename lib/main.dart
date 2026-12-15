import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'constants/app_constants.dart';
import 'constants/app_theme.dart';
import 'providers/providers.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/product/category_screen.dart';
import 'screens/product/product_detail_screen.dart';
import 'screens/product/search_screen.dart';
import 'screens/cart/cart_screen.dart';
import 'screens/cart/checkout_screen.dart';
import 'screens/orders/orders_screen.dart';
import 'screens/orders/order_detail_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/wallet/wallet_screen.dart';
import 'screens/offers/offers_screen.dart';
import 'screens/wishlist/wishlist_screen.dart';
import 'screens/legal/legal_screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const GroczyWebApp(),
  ));
}

class GroczyWebApp extends ConsumerWidget {
  const GroczyWebApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = _buildRouter(ref);
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }

  GoRouter _buildRouter(WidgetRef ref) {
    return GoRouter(
      initialLocation: AppRoutes.home,
      redirect: (context, state) {
        final isLoggedIn = ref.read(authStateProvider).valueOrNull != null;
        final protectedRoutes = [AppRoutes.checkout, AppRoutes.profile, AppRoutes.wallet];
        final isProtected = protectedRoutes.any((r) => state.matchedLocation.startsWith(r));
        if (!isLoggedIn && isProtected) {
          return '${AppRoutes.login}?redirect=${Uri.encodeComponent(state.uri.toString())}';
        }
        return null;
      },
      routes: [
        GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, state) => LoginScreen(
            redirect: state.uri.queryParameters['redirect'],
          ),
        ),
        GoRoute(
          path: '${AppRoutes.category}/:id',
          builder: (_, state) => CategoryScreen(
            categoryId: state.pathParameters['id']!,
            categoryName: state.uri.queryParameters['name'] ?? 'Products',
          ),
        ),
        GoRoute(
          path: '${AppRoutes.productDetail}/:id',
          builder: (_, state) => ProductDetailScreen(productId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (_, state) => SearchScreen(query: state.uri.queryParameters['q'] ?? ''),
        ),
        GoRoute(path: AppRoutes.cart, builder: (_, __) => const CartScreen()),
        GoRoute(path: AppRoutes.checkout, builder: (_, __) => const CheckoutScreen()),
        GoRoute(path: AppRoutes.orders, builder: (_, __) => const OrdersScreen()),
        GoRoute(
          path: '${AppRoutes.orderDetail}/:id',
          builder: (_, state) => OrderDetailScreen(orderId: state.pathParameters['id']!),
        ),
        GoRoute(path: AppRoutes.profile, builder: (_, __) => const ProfileScreen()),
        GoRoute(path: AppRoutes.wallet, builder: (_, __) => const WalletScreen()),
        GoRoute(path: AppRoutes.offers, builder: (_, __) => const OffersScreen()),
        GoRoute(path: AppRoutes.wishlist, builder: (_, __) => const WishlistScreen()),
        GoRoute(path: AppRoutes.terms, builder: (_, __) => const TermsScreen()),
        GoRoute(path: AppRoutes.privacy, builder: (_, __) => const PrivacyScreen()),
      ],
    );
  }
}
