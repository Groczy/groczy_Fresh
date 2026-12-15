// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_constants.dart';
import '../../constants/responsive.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/product_grid.dart';
import '../../widgets/web_navbar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey _catalogKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToCatalog() {
    final ctx = _catalogKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final featuredProducts = ref.watch(featuredProductsProvider).valueOrNull ?? [];
    final topDeals = ref.watch(topDealsProvider).valueOrNull ?? [];
    final banners = ref.watch(bannersProvider).valueOrNull ?? [];
    final allProducts = ref.watch(allProductsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final horizontal = Responsive.pagePadding(context).left;
    final gap = Responsive.sectionGap(context);

    return Scaffold(
      appBar: const WebNavBar(),
      backgroundColor: AppColors.background,
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Hero(onBrowse: _scrollToCatalog),
              SizedBox(height: gap),

              if (categories.isNotEmpty) ...[
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: const _SectionHeader(
                    title: 'Shop by category',
                    subtitle: 'Everything you need, sorted',
                  ),
                ),
                const SizedBox(height: 14),
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: _CategoryGrid(categories: categories),
                ),
                SizedBox(height: gap),
              ],

              if (featuredProducts.isNotEmpty) ...[
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: _SectionHeader(
                    title: 'Featured picks',
                    subtitle: 'Handpicked favourites this week',
                    actionLabel: 'See all',
                    onAction: () => context.go(AppRoutes.offers),
                  ),
                ),
                const SizedBox(height: 14),
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  // Exactly two rows, no horizontal sliding.
                  child: ProductGrid(products: featuredProducts, maxRows: 2),
                ),
                SizedBox(height: gap),
              ],

              _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: const _SectionHeader(
                    title: 'Special offers',
                    subtitle: 'Limited-time deals you should not miss',
                  ),
                ),
                const SizedBox(height: 14),
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: _BannerGrid(banners: [...banners, _groczyPlansBanner]),
                ),
                SizedBox(height: gap),

              if (topDeals.isNotEmpty) ...[
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: _SectionHeader(
                    title: 'Top deals',
                    subtitle: 'Big savings on everyday essentials',
                    actionLabel: 'View all',
                    onAction: () => context.go(AppRoutes.offers),
                  ),
                ),
                const SizedBox(height: 14),
                _Container(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: ProductGrid(products: topDeals),
                ),
                SizedBox(height: gap),
              ],

              // ── Full catalog ───────────────────────────────────────────────
              _Container(
                key: _catalogKey,
                padding: EdgeInsets.symmetric(horizontal: horizontal),
                child: _SectionHeader(
                  title: 'All products',
                  subtitle: allProducts.maybeWhen(
                    data: (list) => '${list.length} items available today',
                    orElse: () => 'Loading the freshest picks',
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _Container(
                padding: EdgeInsets.symmetric(horizontal: horizontal),
                child: allProducts.when(
                  data: (list) => list.isEmpty
                      ? const _EmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: 'No products available yet',
                          message: 'Check back soon, new stock is on the way.',
                        )
                      : ProductGrid(products: list),
                  loading: () => const _LoadingGrid(),
                  error: (error, _) => _EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load products',
                    message: '$error',
                  ),
                ),
              ),

              SizedBox(height: gap),
              const _Footer(),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Layout container ──────────────────────────────────────────────────────────
class _Container extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Container({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Responsive.centered(
      Padding(padding: padding, child: child),
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  final VoidCallback onBrowse;
  const _Hero({required this.onBrowse});

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final horizontal = Responsive.pagePadding(context).left;

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withOpacity(0.28)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt_rounded, size: 14, color: Colors.white),
              SizedBox(width: 5),
              Text(
                'Same Day Delivery',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Fresh Veggies,\ndelivered to your door',
          style: TextStyle(
            fontSize: isMobile ? 30 : 44,
            height: 1.14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Text(
            'Farm-fresh produce, dairy, snacks and daily essentials at the best prices. '
            'Order today and get it delivered the very same day.',
            style: TextStyle(
              fontSize: isMobile ? 13.5 : 15,
              height: 1.55,
              color: Colors.white.withOpacity(0.86),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              onPressed: onBrowse,
              icon: const Icon(Icons.shopping_basket_outlined, size: 18),
              label: const Text('Shop now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 17),
              ),
            ),
            ElevatedButton.icon(
              onPressed: openGroczyPlans,
              icon: const Icon(Icons.local_offer, size: 18),
              label: const Text('Groczy Plans'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 17,
                ),
              ),
            ),
            OutlinedButton(
              onPressed: () => context.go(AppRoutes.offers),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withOpacity(0.6), width: 1.4),
                padding: const EdgeInsets.symmetric(
                    horizontal: 22, vertical: 16),
              ),
              child: const Text('Today\'s deals'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Wrap(
          spacing: 22,
          runSpacing: 10,
          children: [
            _HeroPerk(icon: Icons.verified_outlined, label: '100% fresh'),
            _HeroPerk(icon: Icons.local_shipping_outlined, label: 'Free over ₹499'),
            _HeroPerk(icon: Icons.currency_rupee_rounded, label: 'Best prices'),
          ],
        ),
      ],
    );

    final image = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.asset(
          'assets/images/hero_basket.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            height: 220,
            color: Colors.white.withOpacity(0.12),
            child: const Center(
              child: Icon(Icons.shopping_basket_outlined,
                  size: 56, color: Colors.white),
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 0),
      child: Responsive.centered(
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1B5E20), Color(0xFF2E7D32), Color(0xFF43A047)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.22),
                blurRadius: 34,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Decorative shapes
              Positioned(
                right: -60,
                top: -70,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.06),
                  ),
                ),
              ),
              Positioned(
                left: -40,
                bottom: -90,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isMobile ? 22 : 40),
                child: isMobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          copy,
                          const SizedBox(height: 24),
                          Center(
                            child: SizedBox(
                              width: 230,
                              height: 230,
                              child: image,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 6, child: copy),
                          const SizedBox(width: 32),
                          Expanded(
                            flex: 4,
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: image,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPerk extends StatelessWidget {
  final IconData icon;
  final String label;
  const _HeroPerk({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.white.withOpacity(0.9)),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.9),
          ),
        ),
      ],
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: Responsive.isMobile(context) ? 18 : 20,
                    ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton.icon(
            onPressed: onAction,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 16),
            label: Text(actionLabel!),
          ),
      ],
    );
  }
}

// ── Category grid (no horizontal scrolling) ──────────────────────────────────
class _CategoryGrid extends StatelessWidget {
  final List<CategoryModel> categories;

  const _CategoryGrid({required this.categories});

  @override
  Widget build(BuildContext context) {
    const bgColors = [
      Color(0xFFE8F5E9),
      Color(0xFFFFF3E0),
      Color(0xFFE3F2FD),
      Color(0xFFFCE4EC),
      Color(0xFFF3E5F5),
      Color(0xFFE0F7FA),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Same column rhythm as ProductGrid so category cards line up with the
        // product cards above/below them; every tile gets an identical size.
        final available = constraints.maxWidth;
        const spacing = 12.0;
        final columns = available < 480
            ? 2
            : available < 760
                ? 3
                : available < 1024
                    ? 4
                    : available < 1240
                        ? 5
                        : 6;
        final tileWidth =
            (available - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: List.generate(categories.length, (i) {
            return _CategoryTile(
              category: categories[i],
              tint: bgColors[i % bgColors.length],
              width: tileWidth,
              height: 128,
            );
          }),
        );
      },
    );
  }
}

class _CategoryTile extends StatefulWidget {
  final CategoryModel category;
  final Color tint;
  final double width;
  final double height;
  const _CategoryTile({
    required this.category,
    required this.tint,
    required this.width,
    required this.height,
  });

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.category.iconUrl.isNotEmpty
        ? widget.category.iconUrl
        : widget.category.imageUrl;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => context.go(
          '${AppRoutes.category}/${widget.category.id}'
          '?name=${Uri.encodeComponent(widget.category.name)}',
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: widget.width,
          height: widget.height,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
                color: Colors.black.withOpacity(_hovered ? 0.09 : 0.04),
                blurRadius: _hovered ? 16 : 8,
                offset: Offset(0, _hovered ? 8 : 3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: widget.tint,
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => _fallback(),
                        placeholder: (_, __) => _fallback(),
                      )
                    : _fallback(),
              ),
              const SizedBox(height: 9),
              // Fixed 2-line block: every tile is the same height whether the
              // category name takes one line or two.
              SizedBox(
                height: 30,
                child: Center(
                  child: Text(
                    widget.category.name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallback() {
    final name = widget.category.name;
    return Center(
      child: Text(
        name.isNotEmpty ? name.characters.first.toUpperCase() : '🛒',
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

// ── Banner grid (no horizontal scrolling) ────────────────────────────────────
class _BannerGrid extends StatelessWidget {
  final List<BannerModel> banners;

  const _BannerGrid({required this.banners});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 520
            ? 1
            : constraints.maxWidth < 900
                ? 2
                : 3;
        const spacing = 14.0;
        final width = (constraints.maxWidth - spacing * (columns - 1)) /
            columns;
        final height = (width / 2.2).clamp(130.0, 200.0);

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: banners.map((banner) {
            return SizedBox(
              width: width,
              height: height,
              child: GestureDetector(
                onTap: () {
                  if (banner.actionType == 'category' &&
                      (banner.actionValue ?? '').isNotEmpty) {
                    context.go(
                        '${AppRoutes.category}/${banner.actionValue}?name=Offer');
                  } else if (banner.actionType == 'product' &&
                      (banner.actionValue ?? '').isNotEmpty) {
                    context.go(
                        '${AppRoutes.productDetail}/${banner.actionValue}');
                  } else if (banner.actionType == 'url' &&
                      (banner.actionValue ?? '').isNotEmpty) {
                    openGroczyPlans();
                  } else {
                    context.go(AppRoutes.offers);
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFECECF1)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: CachedNetworkImage(
                    imageUrl: banner.imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const Center(
                      child: Icon(Icons.image_not_supported_outlined,
                          color: AppColors.textHint),
                    ),
                    placeholder: (_, __) =>
                        Container(color: AppColors.surfaceVariant),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ── Loading / empty states ────────────────────────────────────────────────────
class _LoadingGrid extends StatelessWidget {
  const _LoadingGrid();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.textHint),
          const SizedBox(height: 12),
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
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Footer ────────────────────────────────────────────────────────────────────
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.pagePadding(context).left;

    return Container(
      color: const Color(0xFF12281A),
      padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 18),
      child: Responsive.centered(
        Text(
          '© ${DateTime.now().year} ${AppStrings.appName}. All rights reserved.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            color: Colors.white.withOpacity(0.6),
          ),
        ),
      ),
    );
  }
}

/// Opens the Groczy plans HTML page in a new tab.
Future<void> openGroczyPlans() async {
  final uri = Uri.base.resolve('groczy.html');
  await launchUrl(uri, webOnlyWindowName: '_blank');
}

/// Groczy plans banner model — opens grocyz.html when tapped.
final BannerModel _groczyPlansBanner = BannerModel(
  id: 'groczy_plans',
  imageUrl:
      'https://images.unsplash.com/photo-1509395176807-ab34da8960ba?ixlib=rb-4.0.3&auto=format&fit=crop&w=600&q=80',
  title: 'Groczy Plans',
  subtitle: 'Weekly vegetable plans — book once, get daily',
  actionType: 'url',
  actionValue: 'groczy.html',
  sortOrder: 1,
  isActive: true,
);
