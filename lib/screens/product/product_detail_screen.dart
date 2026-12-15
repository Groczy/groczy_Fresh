// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../constants/app_constants.dart';
import '../../data/dummy_product_data.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/web_navbar.dart';
import '../../widgets/login_prompt.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _selectedImage = 0;

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final w = MediaQuery.of(context).size.width;
    final hPad = w > 1100 ? 80.0 : 24.0;

    return Scaffold(
      appBar: const WebNavBar(showBack: true),
      backgroundColor: AppColors.background,
      body: productAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Failed to load product')),
        data: (product) {
          if (product == null) {
            return const Center(child: Text('Product not found'));
          }

          // Sold-out products are hidden from all lists; if one is opened
          // directly (bookmark/banner), show this instead of the product.
          if (product.isSoldOut) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.remove_shopping_cart_outlined,
                      size: 52, color: AppColors.textHint),
                  const SizedBox(height: 14),
                  const Text('This product is sold out',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  const Text('Please browse other products instead.',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.home),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Browse products',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Breadcrumb
                Container(
                  color: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.go(AppRoutes.home),
                        child: const Text('Home',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ),
                      const Text('  /  ',
                          style: TextStyle(fontSize: 13, color: AppColors.textHint)),
                      if (product.categoryName.isNotEmpty) ...[
                        GestureDetector(
                          onTap: () => context.go(
                              '${AppRoutes.category}/${product.categoryId}?name=${Uri.encodeComponent(product.categoryName)}'),
                          child: Text(product.categoryName,
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.textSecondary)),
                        ),
                        const Text('  /  ',
                            style: TextStyle(fontSize: 13, color: AppColors.textHint)),
                      ],
                      Flexible(
                        child: Text(product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),

                // Main detail card
                Container(
                  margin: EdgeInsets.symmetric(horizontal: hPad, vertical: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4))
                    ],
                  ),
                  child: w > 700
                      ? _WideLayout(
                          product: product,
                          selectedImage: _selectedImage,
                          onImageSelect: (i) => setState(() => _selectedImage = i),
                        )
                      : _NarrowLayout(
                          product: product,
                          selectedImage: _selectedImage,
                          onImageSelect: (i) => setState(() => _selectedImage = i),
                        ),
                ),

                // Ratings & reviews (real reviews first, dummy fill-in).
                _ReviewsSection(product: product, hPad: hPad),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Wide Layout (desktop) ─────────────────────────────────────────────────────
class _WideLayout extends StatelessWidget {
  final dynamic product;
  final int selectedImage;
  final ValueChanged<int> onImageSelect;

  const _WideLayout({
    required this.product,
    required this.selectedImage,
    required this.onImageSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Images column
          SizedBox(
            width: 380,
            child: Column(
              children: [
                // Main image
                Container(
                  height: 340,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F8F8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: product.imageUrls.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: product.imageUrls[selectedImage],
                            fit: BoxFit.contain,
                            errorWidget: (_, __, ___) => const Center(
                                child: Icon(Icons.image_outlined,
                                    size: 80, color: AppColors.textHint)),
                          )
                        : const Center(
                            child: Icon(Icons.image_outlined,
                                size: 80, color: AppColors.textHint)),
                  ),
                ),
                // Thumbnails
                if (product.imageUrls.length > 1) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(
                      product.imageUrls.length,
                      (i) => GestureDetector(
                        onTap: () => onImageSelect(i),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F8F8),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selectedImage == i
                                  ? AppColors.primary
                                  : const Color(0xFFEEEEEE),
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: product.imageUrls[i],
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 40),

          // Details
          Expanded(child: _ProductDetails(product: product)),
        ],
      ),
    );
  }
}

// ── Narrow Layout (mobile/tablet) ─────────────────────────────────────────────
class _NarrowLayout extends StatelessWidget {
  final dynamic product;
  final int selectedImage;
  final ValueChanged<int> onImageSelect;

  const _NarrowLayout({
    required this.product,
    required this.selectedImage,
    required this.onImageSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 260,
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: product.imageUrls.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: product.imageUrls[selectedImage],
                      fit: BoxFit.contain,
                      width: double.infinity,
                    )
                  : const Center(
                      child: Icon(Icons.image_outlined, size: 60, color: AppColors.textHint)),
            ),
          ),
          const SizedBox(height: 20),
          _ProductDetails(product: product),
        ],
      ),
    );
  }
}

// ── Product Details ───────────────────────────────────────────────────────────
class _ProductDetails extends ConsumerWidget {
  final dynamic product;
  const _ProductDetails({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(cartProvider)
        .where((i) => i.productId == product.id && i.variantId == null)
        .fold(0, (sum, i) => sum + i.quantity);

    Future<void> addToCart() async {
      final canBuy = await ensureLoggedIn(
        context,
        ref,
        message: 'Sign in to add items to your cart and place your order.',
      );
      if (canBuy) ref.read(cartProvider.notifier).addItem(product);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badges row
        Row(
          children: [
            if (product.hasDiscount)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(6)),
                child: Text('${product.effectiveDiscount.toInt()}% OFF',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            if (product.isOrganic) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(6)),
                child: const Text('🌿 Organic',
                    style: TextStyle(
                        color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),

        // Name
        Text(product.name,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 4),

        // Unit
        Text(
          '${product.unitValue % 1 == 0 ? product.unitValue.toInt() : product.unitValue} ${product.unit}',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),

        // Rating + reviews + sold (real Firestore values win, else dummy).
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF388E3C),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, color: Colors.white, size: 13),
                  const SizedBox(width: 3),
                  Text(
                      DummyProductData.displayRating(product)
                          .toStringAsFixed(1),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${DummyProductData.formatCompact(DummyProductData.displayReviewCount(product))} reviews · '
                '${DummyProductData.formatSold(DummyProductData.displaySoldCount(product))}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Price
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('₹${product.price.toInt()}',
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            if (product.mrp != null && product.mrp > product.price) ...[
              const SizedBox(width: 10),
              Text('₹${product.mrp.toInt()}',
                  style: const TextStyle(
                      fontSize: 18,
                      color: AppColors.textHint,
                      decoration: TextDecoration.lineThrough)),
              const SizedBox(width: 8),
              Text('Save ₹${(product.mrp - product.price).toInt()}',
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF388E3C), fontWeight: FontWeight.w600)),
            ],
          ],
        ),

        const SizedBox(height: 20),
        const Divider(color: Color(0xFFF0F0F0)),
        const SizedBox(height: 20),

        // Add to cart
        qty == 0
            ? SizedBox(
                width: 180,
                height: 48,
                child: ElevatedButton(
                  onPressed: addToCart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_shopping_cart, size: 18, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Add to Cart',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                    ],
                  ),
                ),
              )
            : Container(
                width: 140,
                height: 48,
                decoration: BoxDecoration(
                    color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => ref
                            .read(cartProvider.notifier)
                            .updateQuantity(product.id, qty - 1),
                        child: const SizedBox(
                            height: 48,
                            child: Icon(Icons.remove, color: Colors.white, size: 20)),
                      ),
                    ),
                    Text('$qty',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    Expanded(
                      child: GestureDetector(
                        onTap: addToCart,
                        child: const SizedBox(
                            height: 48,
                            child: Icon(Icons.add, color: Colors.white, size: 20)),
                      ),
                    ),
                  ],
                ),
              ),

        const SizedBox(height: 24),

        // Stock info
        if (product.stockQuantity > 0 && product.stockQuantity <= 5)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('Only ${product.stockQuantity} left in stock!',
                style: const TextStyle(
                    fontSize: 12, color: Colors.orange, fontWeight: FontWeight.w600)),
          ),

        const SizedBox(height: 24),
        const Divider(color: Color(0xFFF0F0F0)),
        const SizedBox(height: 16),

        // Description
        if (product.description.isNotEmpty) ...[
          const Text('About this product',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(product.description,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary, height: 1.6)),
          const SizedBox(height: 16),
        ],

        // Tags
        if (product.tags.isNotEmpty) ...[
          const Divider(color: Color(0xFFF0F0F0)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (product.tags as List)
                .map((tag) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F6F8),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                      ),
                      child: Text('#$tag',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }
}

// ── Ratings & Reviews section ─────────────────────────────────────────────────
// Shows real Firestore reviews when available and fills the page with
// deterministic, per-product dummy reviews (Hinglish + English, all unique)
// otherwise — so the section is never empty or repetitive.
class _ReviewsSection extends ConsumerWidget {
  final ProductModel product;
  final double hPad;
  const _ReviewsSection({required this.product, required this.hPad});

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  Widget _stars(double rating, {double size = 14}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return Icon(
          i < rating.round() ? Icons.star_rounded : Icons.star_border_rounded,
          size: size,
          color: i < rating.round()
              ? const Color(0xFFFF8F00)
              : AppColors.textHint,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final real = ref.watch(productReviewsProvider(product.id)).valueOrNull ??
        const <ReviewModel>[];
    final reviews = DummyProductData.mergeReviews(
      real,
      DummyProductData.reviewsFor(product, count: 6),
    );
    if (reviews.isEmpty) return const SizedBox.shrink();

    final rating = DummyProductData.displayRating(product);
    final reviewCount = DummyProductData.displayReviewCount(product);
    final sold = DummyProductData.displaySoldCount(product);

    // Plausible rating distribution derived from the average rating.
    final five = (30 + (rating - 3.8) * 55).clamp(42.0, 80.0);
    final four = (22 + (rating - 3.8) * -14).clamp(12.0, 26.0);
    var three = (100 - five - four - 6).clamp(3.0, 15.0);
    const two = 3.0;
    final one = (100 - five - four - three - two).clamp(1.0, 8.0);
    three = 100 - five - four - two - one;
    final distribution = <(int, double)>[
      (5, five),
      (4, four),
      (3, three),
      (2, two),
      (1, one),
    ];

    return Container(
      margin: EdgeInsets.fromLTRB(hPad, 4, hPad, 0),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ratings & Reviews',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 16),

          // Summary: average + distribution bars + sold count.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Text(rating.toStringAsFixed(1),
                      style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  _stars(rating, size: 16),
                  const SizedBox(height: 6),
                  Text(
                      '${DummyProductData.formatCompact(reviewCount)} ratings\n'
                      '${DummyProductData.formatSold(sold)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary)),
                ],
              ),
              const SizedBox(width: 28),
              Expanded(
                child: Column(
                  children: distribution.map((e) {
                    final (star, pct) = e;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 26,
                            child: Text('$star★',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600)),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (pct / 100).clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: const Color(0xFFEEEEEE),
                                color: const Color(0xFF388E3C),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 38,
                            child: Text('${pct.round()}%',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
          const Divider(color: Color(0xFFF0F0F0)),

          ...reviews.map((r) => _ReviewTile(
                review: r,
                stars: _stars(r.rating),
                dateLabel: _fmtDate(r.createdAt),
              )),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final ReviewModel review;
  final Widget stars;
  final String dateLabel;
  const _ReviewTile({
    required this.review,
    required this.stars,
    required this.dateLabel,
  });

  @override
  Widget build(BuildContext context) {
    final initial = review.userName.isNotEmpty
        ? review.userName.trim()[0].toUpperCase()
        : '?';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primarySurface,
                child: Text(initial,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        stars,
                        const SizedBox(width: 8),
                        Text(dateLabel,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textHint)),
                        if (review.isVerifiedPurchase) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.verified,
                              size: 12, color: Color(0xFF388E3C)),
                          const SizedBox(width: 2),
                          const Text('Verified Purchase',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF388E3C),
                                  fontWeight: FontWeight.w600)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((review.comment ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(review.comment!.trim(),
                style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.55)),
          ],
        ],
      ),
    );
  }
}
