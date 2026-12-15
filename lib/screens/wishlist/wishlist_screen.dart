import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../constants/app_constants.dart';
import '../../constants/responsive.dart';
import '../../providers/providers.dart';
import '../../widgets/product_grid.dart';
import '../../widgets/web_navbar.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authStateProvider).valueOrNull != null;
    final horizontal = Responsive.pagePadding(context).left;

    if (!isLoggedIn) {
      return Scaffold(
        appBar: const WebNavBar(showBack: true),
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFECECF1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite_border_rounded,
                      size: 52, color: AppColors.textHint),
                  const SizedBox(height: 16),
                  Text(
                    'Login to see your wishlist',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Save the products you love and find them here anytime.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, height: 1.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () =>
                        context.go('${AppRoutes.login}?redirect=%2Fwishlist'),
                    child: const Text('Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final products = ref.watch(wishlistProductsProvider);

    return Scaffold(
      appBar: const WebNavBar(showBack: true),
      backgroundColor: AppColors.background,
      body: Scrollbar(
        child: SingleChildScrollView(
          child: Responsive.centered(
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontal),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.favorite_rounded,
                            color: Colors.redAccent, size: 19),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My wishlist',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontSize:
                                      Responsive.isMobile(context) ? 19 : 22,
                                ),
                          ),
                          products.maybeWhen(
                            data: (list) => Text(
                              '${list.length} saved ${list.length == 1 ? 'item' : 'items'}',
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary),
                            ),
                            orElse: () => const Text(
                              'Your saved favourites',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  products.when(
                    data: (list) => list.isEmpty
                        ? const _WishlistEmpty()
                        : ProductGrid(products: list),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, __) => const _WishlistEmpty(
                      title: 'Could not load your wishlist',
                      message: 'Please try again in a moment.',
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WishlistEmpty extends StatelessWidget {
  final String title;
  final String message;
  const _WishlistEmpty({
    this.title = 'Your wishlist is empty',
    this.message = 'Tap the heart on any product to save it for later.',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Column(
        children: [
          const Icon(Icons.favorite_border_rounded,
              size: 46, color: AppColors.textHint),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 12.5, height: 1.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () => context.go(AppRoutes.home),
            child: const Text('Explore products'),
          ),
        ],
      ),
    );
  }
}
