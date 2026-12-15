// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import '../constants/responsive.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/product_service.dart';
import '../utils/geolocation.dart';

class WebNavBar extends ConsumerStatefulWidget implements PreferredSizeWidget {
  /// Shows a back button at the start of the bar (home leaves this off).
  final bool showBack;

  /// Where to go when there is no route to pop (for example after a direct
  /// link or a `go` navigation that replaced the stack).
  final String backTo;

  const WebNavBar({
    super.key,
    this.showBack = false,
    this.backTo = AppRoutes.home,
  });

  static const double _barHeight = 72;
  // The compact bar stacks a 52px logo row, a 4px gap and the 46px search
  // field, wrapped in 10/12px vertical padding. `_NavSurface` also draws a
  // 1px bottom border, which eats into the child's height — so the bar needs
  // one extra pixel for the content to fit exactly.
  static const double _compactHeight = 125;

  @override
  Size get preferredSize {
    // preferredSize has no BuildContext, so read the viewport directly.
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final width = views.isEmpty
        ? 1200.0
        : views.first.physicalSize.width / views.first.devicePixelRatio;
    return Size.fromHeight(
      width < AppBreakpoints.mobile ? _compactHeight : _barHeight,
    );
  }

  @override
  ConsumerState<WebNavBar> createState() => _WebNavBarState();
}

class _WebNavBarState extends ConsumerState<WebNavBar> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  List<ProductModel> _suggestions = [];
  Timer? _debounce;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    // Delay hide so overlay taps register before the overlay is removed
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 200), _hideSuggestions);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    _overlayEntry?.remove();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _searching = false;
        _suggestions = [];
      });
      _hideSuggestions();
      return;
    }

    // Show the dropdown immediately with a loading row, then filter as the
    // user keeps typing (debounced so we don't spam Firestore).
    setState(() => _searching = true);
    _showOverlay();

    _debounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        final results = await ProductService().searchProducts(query.trim());
        if (!mounted) return;
        setState(() {
          _suggestions = results.take(6).toList();
          _searching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _suggestions = [];
          _searching = false;
        });
      }
      if (mounted) _showOverlay();
    });
  }

  void _showOverlay() {
    _overlayEntry?.remove();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final overlayWidth = math.min(480.0, screenWidth - 32);
    _overlayEntry = OverlayEntry(
      builder: (_) => Positioned(
        width: overlayWidth,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 50),
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searching)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_suggestions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      child: Row(
                        children: [
                          const Icon(Icons.search_off_rounded,
                              size: 18, color: AppColors.textHint),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'No products found for "${_searchCtrl.text.trim()}"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ..._suggestions.map((p) => _SuggestionTile(
                        product: p,
                        onTap: () {
                          _hideSuggestions();
                          _searchCtrl.clear();
                          _focusNode.unfocus();
                          context.go('${AppRoutes.productDetail}/${p.id}');
                        },
                      )),
                  InkWell(
                    onTap: () {
                      final q = _searchCtrl.text.trim();
                      _hideSuggestions();
                      if (q.isNotEmpty) {
                        context.go('${AppRoutes.search}?q=${Uri.encodeComponent(q)}');
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: AppColors.divider)),
                        color: AppColors.surfaceVariant,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'See all results for "${_searchCtrl.text}"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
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
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hideSuggestions() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _doSearch() {
    final v = _searchCtrl.text.trim();
    if (v.isNotEmpty) {
      _hideSuggestions();
      _focusNode.unfocus();
      context.go('${AppRoutes.search}?q=${Uri.encodeComponent(v)}');
    }
  }

  void _openMobileMenu(bool isLoggedIn) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MobileMenuItem(
                icon: Icons.local_offer_outlined,
                label: 'Offers',
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go(AppRoutes.offers);
                },
              ),
              _MobileMenuItem(
                icon: Icons.favorite_border_rounded,
                label: 'Wishlist',
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go(AppRoutes.wishlist);
                },
              ),
              _MobileMenuItem(
                icon: Icons.receipt_long_outlined,
                label: 'My Orders',
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go(AppRoutes.orders);
                },
              ),
              _MobileMenuItem(
                icon: isLoggedIn
                    ? Icons.person_outline_rounded
                    : Icons.login_rounded,
                label: isLoggedIn ? 'My Profile' : 'Login / Sign up',
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go(isLoggedIn ? AppRoutes.profile : AppRoutes.login);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.backTo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartItemCountProvider);
    final isLoggedIn = ref.watch(authStateProvider).valueOrNull != null;
    final width = Responsive.width(context);
    final isCompact = width < AppBreakpoints.mobile;
    final isNarrow = width < AppBreakpoints.tablet;
    final hPad = Responsive.pagePadding(context).left;

    // The overlay dropdown is anchored to this target via _layerLink.
    final search = CompositedTransformTarget(
      link: _layerLink,
      child: _SearchField(
        controller: _searchCtrl,
        focusNode: _focusNode,
        onChanged: _onSearchChanged,
        onSubmitted: (_) => _doSearch(),
        onSearchTap: _doSearch,
        compact: isCompact,
      ),
    );

    final cartButton = _CartButton(count: cartCount);

    if (isCompact) {
      return _NavSurface(
        child: Padding(
          padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 52,
                child: Row(
                  children: [
                    if (widget.showBack) ...[
                      _BackButton(onTap: _goBack),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: _Logo(
                        onTap: () => context.go(AppRoutes.home),
                        height: 34,
                      ),
                    ),
                    const Spacer(),
                    cartButton,
                    IconButton(
                      onPressed: () => _openMobileMenu(isLoggedIn),
                      icon: const Icon(Icons.menu_rounded,
                          color: AppColors.textPrimary),
                      tooltip: 'Menu',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              search,
            ],
          ),
        ),
      );
    }

    return _NavSurface(
      child: SizedBox(
        height: WebNavBar._barHeight,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: Row(
            children: [
              if (widget.showBack) ...[
                _BackButton(onTap: _goBack),
                const SizedBox(width: 10),
              ],
              _Logo(onTap: () => context.go(AppRoutes.home), height: 38),
              const SizedBox(width: 18),
              if (!isNarrow) ...[
                const _LocationWidget(),
                const SizedBox(width: 18),
              ],
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: search,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              if (!isNarrow) ...[
                _NavLink(
                  icon: Icons.local_offer_outlined,
                  label: 'Offers',
                  onTap: () => context.go(AppRoutes.offers),
                ),
                _NavLink(
                  icon: Icons.favorite_border_rounded,
                  label: 'Wishlist',
                  onTap: () => context.go(AppRoutes.wishlist),
                ),
                _NavLink(
                  icon: Icons.receipt_long_outlined,
                  label: 'Orders',
                  onTap: () => context.go(AppRoutes.orders),
                ),
                const SizedBox(width: 8),
              ],
              cartButton,
              const SizedBox(width: 12),
              if (isLoggedIn)
                _AvatarButton(onTap: () => context.go(AppRoutes.profile))
              else
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.login),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Login'),
                ),
              if (isNarrow) ...[
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => _openMobileMenu(isLoggedIn),
                  icon: const Icon(Icons.menu_rounded,
                      color: AppColors.textPrimary),
                  tooltip: 'Menu',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Back button ───────────────────────────────────────────────────────────────
class _BackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Back',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.divider),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            size: 19,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

// ── Nav surface ───────────────────────────────────────────────────────────────
class _NavSurface extends StatelessWidget {
  final Widget child;
  const _NavSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.divider)),
        ),
        child: child,
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  final VoidCallback onTap;
  final double height;
  const _Logo({required this.onTap, required this.height});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Image.asset(
          'assets/images/groczylogo_appbar.png',
          height: height,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Text(
            AppStrings.appName,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ),
    );
  }
}

// ── Search field ──────────────────────────────────────────────────────────────
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onSearchTap;
  final bool compact;

  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onSearchTap,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.search_rounded,
              size: 19, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Center(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textAlignVertical: TextAlignVertical.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: compact
                      ? 'Search Veggies...'
                      : 'Search for Veggies, fruits, dairy...',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(4),
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                onTap: onSearchTap,
                borderRadius: BorderRadius.circular(9),
                child: const SizedBox(
                  width: 38,
                  height: 36,
                  child: Icon(Icons.search_rounded,
                      color: Colors.white, size: 19),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Cart button ───────────────────────────────────────────────────────────────
class _CartButton extends StatelessWidget {
  final int count;
  const _CartButton({required this.count});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go(AppRoutes.cart),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.shopping_bag_outlined,
                  color: Colors.white, size: 19),
              const SizedBox(width: 7),
              Text(
                count == 0 ? 'Cart' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AvatarButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary.withOpacity(0.25)),
        ),
        child: const Icon(Icons.person_outline_rounded,
            color: AppColors.primary, size: 20),
      ),
    );
  }
}

// ── Nav link ──────────────────────────────────────────────────────────────────
class _NavLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _NavLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MobileMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
      title: Text(
        label,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.chevron_right_rounded,
          size: 20, color: AppColors.textSecondary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

// ── Suggestion Tile ───────────────────────────────────────────────────────────
class _SuggestionTile extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  const _SuggestionTile({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: product.imageUrls.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: product.imageUrls.first,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => const Icon(
                            Icons.image_outlined,
                            color: AppColors.textHint,
                            size: 20),
                      )
                    : const Icon(Icons.image_outlined,
                        color: AppColors.textHint, size: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  Text(
                    '${product.unitValue % 1 == 0 ? product.unitValue.toInt() : product.unitValue} ${product.unit}',
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₹${product.price.toInt()}',
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                if (product.mrp != null && product.mrp! > product.price)
                  Text('₹${product.mrp!.toInt()}',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.error)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Location Widget ───────────────────────────────────────────────────────────
class _LocationWidget extends ConsumerStatefulWidget {
  const _LocationWidget();

  @override
  ConsumerState<_LocationWidget> createState() => _LocationWidgetState();
}

class _LocationWidgetState extends ConsumerState<_LocationWidget> {
  String _address = '';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _address = 'Detecting...';
      });
    }
    try {
      final coords = await requestCurrentPosition();
      if (coords == null) {
        if (mounted) setState(() => _address = 'Set location');
        return;
      }

      final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse'
          '?lat=${coords['lat']}&lon=${coords['lng']}&format=json');
      final response = await http
          .get(uri, headers: {'Accept-Language': 'en'})
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final addr = data['address'] as Map<String, dynamic>? ?? {};
        final suburb = addr['suburb'] as String?;
        final city = addr['city'] as String? ??
            addr['town'] as String? ??
            addr['village'] as String?;
        final parts = [suburb, city].where((s) => s != null && s.isNotEmpty);
        if (mounted) {
          setState(() {
            _address = parts.isNotEmpty ? parts.join(', ') : 'Location found';
          });
        }
      } else {
        if (mounted) setState(() => _address = 'Location found');
      }
    } catch (_) {
      if (mounted) setState(() => _address = 'Set location');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _fetchLocation,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 170),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on_rounded,
                size: 15, color: AppColors.primary),
            const SizedBox(width: 5),
            Flexible(
              child: _loading
                  ? const SizedBox(
                      width: 60,
                      height: 10,
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        backgroundColor: AppColors.divider,
                        color: AppColors.primary,
                      ),
                    )
                  : Text(
                      _address.isEmpty ? 'Detecting...' : _address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 15, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
