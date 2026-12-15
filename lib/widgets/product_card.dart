// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_constants.dart';
import '../data/dummy_product_data.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import 'login_prompt.dart';

class ProductCard extends ConsumerWidget {
  final ProductModel product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems = ref.watch(cartProvider);
    final qty = cartItems
        .where((i) => i.productId == product.id && i.variantId == null)
        .fold(0, (sum, i) => sum + i.quantity);
    final uid = ref.watch(authStateProvider).valueOrNull?.uid;
    final wishlist = uid != null
        ? ref.watch(wishlistProvider(uid)).valueOrNull ?? []
        : <String>[];

    final cart = ref.read(cartProvider.notifier);

    return _ProductCardUI(
      product: product,
      qty: qty,
      cart: cart,
      onAdd: () async {
        final canBuy = await ensureLoggedIn(
          context,
          ref,
          message: 'Sign in to add items to your cart and place your order.',
        );
        if (canBuy) cart.addItem(product);
      },
      isWishlisted: wishlist.contains(product.id),
      onWishlistTap: () {
        if (uid == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please login to add to wishlist')),
          );
          return;
        }
        ref.read(productServiceProvider).toggleWishlist(uid, product.id);
      },
      onTap: () => context.go('${AppRoutes.productDetail}/${product.id}'),
    );
  }
}

class _ProductCardUI extends StatefulWidget {
  final ProductModel product;
  final int qty;
  final CartNotifier cart;
  final VoidCallback onAdd;
  final bool isWishlisted;
  final VoidCallback onWishlistTap;
  final VoidCallback onTap;

  const _ProductCardUI({
    required this.product,
    required this.qty,
    required this.cart,
    required this.onAdd,
    required this.isWishlisted,
    required this.onWishlistTap,
    required this.onTap,
  });

  @override
  State<_ProductCardUI> createState() => _ProductCardUIState();
}

class _ProductCardUIState extends State<_ProductCardUI> {
  bool _hovered = false;

  // Sold-out products are filtered out before reaching the card (service +
  // grid); this only guards a card built directly with such a product.
  bool get _isOutOfStock => widget.product.isSoldOut;
  bool get _isLowStock =>
      widget.product.stockQuantity > 0 && widget.product.stockQuantity <= 5;

  bool _isValidUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && uri.hasAuthority;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        widget.product.imageUrls.isNotEmpty ? widget.product.imageUrls.first : '';
    final hasValidImage = _isValidUrl(imageUrl);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          transform: _hovered
              ? (Matrix4.identity()..translate(0.0, -4.0))
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered
                  ? AppColors.primary.withOpacity(0.35)
                  : const Color(0xFFECECF1),
            ),
            boxShadow: [
              BoxShadow(
                color: _hovered
                    ? AppColors.primary.withOpacity(0.14)
                    : Colors.black.withOpacity(0.05),
                blurRadius: _hovered ? 22 : 10,
                offset: Offset(0, _hovered ? 10 : 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Image ─────────────────────────────────────────────────
                Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      color: const Color(0xFFFAFAFC),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: hasValidImage
                              ? CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.contain,
                                  errorWidget: (_, __, ___) => _placeholder(),
                                  placeholder: (_, __) => _placeholder(),
                                )
                              : _placeholder(),
                        ),
                      ),
                    ),

                    // Sold out overlay
                    if (_isOutOfStock)
                      Positioned.fill(
                        child: Container(
                          color: Colors.white.withOpacity(0.72),
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: AppColors.error.withOpacity(0.4)),
                            ),
                            child: const Text('SOLD OUT',
                                style: TextStyle(
                                    color: AppColors.error,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6)),
                          ),
                        ),
                      ),

                    // Discount badge
                    if (widget.product.hasDiscount && !_isOutOfStock)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                              '${widget.product.effectiveDiscount.toInt()}% OFF',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2)),
                        ),
                      ),

                    // Bestseller / fresh tag (kept on the image so every card's
                    // text block is exactly the same height)
                    if (!_isOutOfStock &&
                        (widget.product.isOrganic || widget.product.isFeatured))
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: AppColors.success.withOpacity(0.35)),
                          ),
                          child: Text(
                              widget.product.isFeatured
                                  ? 'Bestseller'
                                  : 'Fresh',
                              style: const TextStyle(
                                  color: AppColors.success,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),

                    // Wishlist
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: widget.onWishlistTap,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 6)
                            ],
                          ),
                          child: Icon(
                            widget.isWishlisted
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 15,
                            color: widget.isWishlisted
                                ? Colors.redAccent
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // ── Info ──────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Fixed 2-line block keeps every card in a row aligned.
                      SizedBox(
                        height: 35,
                        child: Text(
                          widget.product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              height: 1.3),
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Single line: unit + optional low-stock note.
                      Text(
                        '${widget.product.unitValue % 1 == 0 ? widget.product.unitValue.toInt() : widget.product.unitValue} ${widget.product.unit}'
                        '${_isLowStock && !_isOutOfStock ? '  ·  Only ${widget.product.stockQuantity} left' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: _isLowStock && !_isOutOfStock
                              ? AppColors.warning
                              : AppColors.textSecondary,
                          fontWeight: _isLowStock && !_isOutOfStock
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),

                      const SizedBox(height: 7),

                      // Rating + sold (real Firestore values win, else
                      // deterministic per-product dummies).
                      SizedBox(
                        height: 18,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF388E3C),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star,
                                      color: Colors.white, size: 10),
                                  const SizedBox(width: 2),
                                  Text(
                                    DummyProductData.displayRating(
                                            widget.product)
                                        .toStringAsFixed(1),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '(${DummyProductData.formatCompact(DummyProductData.displayReviewCount(widget.product))}) · ${DummyProductData.formatSold(DummyProductData.displaySoldCount(widget.product))}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('₹${widget.product.price.toInt()}',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary)),
                          if (widget.product.mrp != null &&
                              widget.product.mrp! > widget.product.price) ...[
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text('₹${widget.product.mrp!.toInt()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.error,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: AppColors.error)),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 9),

                      SizedBox(
                        width: double.infinity,
                        child: _isOutOfStock
                            ? const _NotifyButton()
                            : _AddButton(
                                product: widget.product,
                                qty: widget.qty,
                                cart: widget.cart,
                                onAdd: widget.onAdd,
                                hovered: _hovered,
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

  Widget _placeholder() => const Center(
        child: Icon(Icons.shopping_basket_outlined,
            color: AppColors.textHint, size: 34),
      );
}

// ── Notify Button ─────────────────────────────────────────────────────────────
class _NotifyButton extends StatelessWidget {
  const _NotifyButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      child: const Text('Notify Me',
          style: TextStyle(
              fontSize: 11,
              color: AppColors.primary,
              fontWeight: FontWeight.w700)),
    );
  }
}

// ── Add / Qty Button ──────────────────────────────────────────────────────────
class _AddButton extends StatelessWidget {
  final ProductModel product;
  final int qty;
  final CartNotifier cart;
  final VoidCallback onAdd;
  final bool hovered;
  const _AddButton({
    required this.product,
    required this.qty,
    required this.cart,
    required this.onAdd,
    required this.hovered,
  });

  @override
  Widget build(BuildContext context) {
    if (qty == 0) {
      return GestureDetector(
        onTap: onAdd,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hovered ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: AppColors.primary, width: 1.4),
          ),
          child: Text('ADD',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: hovered ? Colors.white : AppColors.primary,
                  letterSpacing: 0.8)),
        ),
      );
    }

    return Container(
      height: 34,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => cart.updateQuantity(product.id, qty - 1),
              child: const SizedBox(
                  height: 34,
                  child: Icon(Icons.remove_rounded,
                      color: Colors.white, size: 15)),
            ),
          ),
          Text('$qty',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5)),
          Expanded(
            child: InkWell(
              onTap: onAdd,
              child: const SizedBox(
                  height: 34,
                  child:
                      Icon(Icons.add_rounded, color: Colors.white, size: 15)),
            ),
          ),
        ],
      ),
    );
  }
}
