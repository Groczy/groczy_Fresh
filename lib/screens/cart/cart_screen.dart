// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../constants/app_constants.dart';
import '../../providers/providers.dart';
import '../../widgets/web_navbar.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(cartProvider);
    final cart = ref.read(cartProvider.notifier);
    final isLoggedIn = ref.watch(authStateProvider).valueOrNull != null;

    return Scaffold(
      appBar: const WebNavBar(showBack: true),
      backgroundColor: AppColors.background,
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/empty_cart.jpg', height: 180),
                  const SizedBox(height: 16),
                  const Text('Your cart is empty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.home),
                    child: const Text('Shop Now'),
                  ),
                ],
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cart items
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('My Cart (${items.length} items)',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 16),
                            ...items.map((item) => Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: CachedNetworkImage(
                                      imageUrl: item.imageUrl,
                                      width: 72, height: 72, fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => Container(
                                        width: 72, height: 72, color: AppColors.surfaceVariant,
                                        child: const Icon(Icons.image_outlined, color: AppColors.textHint),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.productName,
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                        Text('${item.unitValue.toInt()} ${item.unit}',
                                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                        const SizedBox(height: 4),
                                        Text('₹${item.price.toInt()} each',
                                            style: const TextStyle(color: AppColors.primary, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                  // Qty controls
                                  Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.primary),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        IconButton(
                                          onPressed: () => cart.updateQuantity(item.productId, item.quantity - 1, variantId: item.variantId),
                                          icon: const Icon(Icons.remove, size: 16),
                                          color: AppColors.primary,
                                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                          padding: EdgeInsets.zero,
                                        ),
                                        Text('${item.quantity}',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        IconButton(
                                          onPressed: () => cart.updateQuantity(item.productId, item.quantity + 1, variantId: item.variantId),
                                          icon: const Icon(Icons.add, size: 16),
                                          color: AppColors.primary,
                                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                          padding: EdgeInsets.zero,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Text('₹${item.totalPrice.toInt()}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: () => cart.removeItem(item.productId, variantId: item.variantId),
                                    icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                  ),
                                ],
                              ),
                            )),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      // Order summary
                      SizedBox(
                        width: 280,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10)],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Order Summary',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              _SummaryRow('Subtotal', '₹${cart.subtotal.toInt()}'),
                              _SummaryRow('Delivery', cart.deliveryFee == 0 ? 'FREE' : '₹${cart.deliveryFee.toInt()}'),
                              const Divider(height: 24),
                              _SummaryRow('Total', '₹${cart.grandTotal.toInt()}', bold: true),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () {
                                    if (!isLoggedIn) {
                                      context.go(
                                          '${AppRoutes.login}?redirect=${Uri.encodeComponent(AppRoutes.checkout)}');
                                    } else {
                                      context.go(AppRoutes.checkout);
                                    }
                                  },
                                  child: const Text('Proceed to Checkout'),
                                ),
                              ),
                            ],
                          ),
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

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: bold ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(
              color: value == 'FREE' ? AppColors.success : (bold ? AppColors.primary : AppColors.textPrimary),
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 16 : 14)),
        ],
      ),
    );
  }
}
