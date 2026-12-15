// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_constants.dart';
import '../../providers/providers.dart';
import '../../widgets/web_navbar.dart';

class OffersScreen extends ConsumerWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiers = ref.watch(allOffersProvider);
    final subtotal = ref.watch(cartProvider.notifier).subtotal;

    return Scaffold(
      appBar: const WebNavBar(showBack: true),
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.local_offer_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text('Offers for You',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Add items to cart to unlock exclusive offers!',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 24),

                tiers.when(
                  data: (list) {
                    if (list.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            children: [
                              Text('🎁', style: TextStyle(fontSize: 48)),
                              SizedBox(height: 12),
                              Text('No offers available right now',
                                  style: TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: list.map((tier) => _OfferCard(tier: tier, subtotal: subtotal)).toList(),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Center(child: Text('Failed to load offers')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final Map<String, dynamic> tier;
  final double subtotal;
  const _OfferCard({required this.tier, required this.subtotal});

  @override
  Widget build(BuildContext context) {
    final isFree = tier['type'] == 'free';
    final isEnabled = tier['enabled'] == true || tier['enabled'] == null;
    final minAmt = (tier['min_order_amount'] as num?)?.toDouble() ?? 0;
    final offerPrice = (tier['offer_price'] as num?)?.toDouble() ?? 0;
    final mrp = (tier['product_mrp'] as num?)?.toDouble();
    final productName = tier['product_name'] as String? ?? '';
    final productImage = tier['product_image'] as String? ?? '';
    final productUnit = tier['product_unit'] as String? ?? '';
    final isUnlocked = isEnabled && subtotal >= minAmt;
    final progress = minAmt > 0 ? (subtotal / minAmt).clamp(0.0, 1.0) : 0.0;
    final remaining = (minAmt - subtotal).clamp(0.0, minAmt);

    final accentColor = !isEnabled
        ? Colors.grey
        : isFree
            ? const Color(0xFF2E7D32)
            : const Color(0xFF1565C0);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnlocked ? accentColor.withOpacity(0.4) : Colors.grey.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isUnlocked ? accentColor.withOpacity(0.08) : Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top color strip
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: isUnlocked ? accentColor : Colors.grey.shade300,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Product image
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: productImage.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: productImage,
                          width: 80, height: 80, fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            width: 80, height: 80,
                            color: isFree ? const Color(0xFFE8F5E9) : const Color(0xFFE3F2FD),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            width: 80, height: 80,
                            color: isFree ? const Color(0xFFE8F5E9) : const Color(0xFFE3F2FD),
                            child: Icon(isFree ? Icons.card_giftcard : Icons.discount_outlined,
                                color: accentColor, size: 36),
                          ),
                        )
                      : Container(
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            color: isFree ? const Color(0xFFE8F5E9) : const Color(0xFFE3F2FD),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(isFree ? Icons.card_giftcard : Icons.discount_outlined,
                              color: accentColor, size: 36),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isFree ? '🎁 FREE PRODUCT' : '🏷️ SPECIAL OFFER',
                          style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w800,
                            color: accentColor, letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(productName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      if (productUnit.isNotEmpty)
                        Text(productUnit, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (mrp != null && mrp > offerPrice) ...[
                            Text('₹${mrp.toInt()}',
                                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary,
                                    decoration: TextDecoration.lineThrough)),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            isFree ? 'FREE' : '₹${offerPrice.toInt()}',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: accentColor),
                          ),
                          const SizedBox(width: 8),
                          Text('on orders above ₹${minAmt.toInt()}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isUnlocked ? accentColor : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        isUnlocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                        color: isUnlocked ? Colors.white : Colors.grey,
                        size: 20,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isUnlocked ? 'UNLOCKED' : 'LOCKED',
                        style: TextStyle(
                          fontSize: 9, fontWeight: FontWeight.w800,
                          color: isUnlocked ? Colors.white : Colors.grey,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Progress bar
          if (!isUnlocked)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE8F5E9),
                      valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add ₹${remaining.toInt()} more to unlock this offer',
                    style: TextStyle(fontSize: 12, color: accentColor, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: accentColor, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      '🎉 You\'ve unlocked this offer! Add to cart at checkout.',
                      style: TextStyle(fontSize: 12, color: accentColor, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
