// ignore_for_file: deprecated_member_use

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../constants/app_constants.dart';
import '../../providers/providers.dart';

/// Veggie-themed, animated sign-in page.
///
/// Layout: on wide screens a green "fresh veggies" visual panel sits next to
/// the login card; on phones the panel collapses into a compact gradient
/// header above the card. Entrance is staggered (logo → title → button →
/// perks), and decorative veggies/blobs float gently on a loop.
class LoginScreen extends ConsumerStatefulWidget {
  /// Where to go after a successful sign-in (e.g. `/checkout`).
  final String? redirect;
  const LoginScreen({super.key, this.redirect});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  bool _loading = false;

  late final AnimationController _entranceCtrl;
  late final AnimationController _floatCtrl;
  late final Animation<double> _aPanel;
  late final Animation<double> _aLogo;
  late final Animation<double> _aTitle;
  late final Animation<double> _aButton;
  late final Animation<double> _aPerks;
  late final Animation<double> _aTerms;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    Animation<double> staggered(double begin, double end) =>
        CurvedAnimation(
          parent: _entranceCtrl,
          curve: Interval(begin, end, curve: Curves.easeOutCubic),
        );
    _aPanel = staggered(0.0, 0.55);
    _aLogo = staggered(0.05, 0.5);
    _aTitle = staggered(0.25, 0.65);
    _aButton = staggered(0.45, 0.8);
    _aPerks = staggered(0.6, 0.9);
    _aTerms = staggered(0.72, 1.0);

    _entranceCtrl.forward();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
      if (mounted) {
        final target = widget.redirect;
        context.go(
            target != null && target.isNotEmpty ? target : AppRoutes.home);
      }
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('canceled') || msg.contains('cancelled')) return;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg.contains('network')
              ? 'No internet connection.'
              : 'Google Sign-In failed. Please try again.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _rise(Animation<double> anim, Widget child, {bool fromLeft = false}) {
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(fromLeft ? -0.06 : 0, fromLeft ? 0 : 0.12),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 820;

    return Scaffold(
      body: Stack(
        children: [
          // Soft veggie gradient backdrop.
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF6FBEF),
                    AppColors.primarySurface,
                    Color(0xFFFFF8E6),
                  ],
                ),
              ),
            ),
          ),
          _AnimatedBlobs(animation: _floatCtrl),
          _FloatingVeggies(animation: _floatCtrl, wide: isWide),
          if (isWide)
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: _LoginBackButton(
                    onTap: () => context.go(AppRoutes.home),
                  ),
                ),
              ),
            ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final content = SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 40 : 20,
                    vertical: isWide ? 32 : 16,
                  ),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight - 32),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                flex: 5,
                                child: _rise(
                                  _aPanel,
                                  const _VeggiePanel(),
                                  fromLeft: true,
                                ),
                              ),
                              const SizedBox(width: 44),
                              Expanded(
                                flex: 4,
                                child: Center(child: _buildCard()),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _rise(
                                _aPanel,
                                _MobileHeader(
                                  onBack: () => context.go(AppRoutes.home),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Center(child: _buildCard()),
                              const SizedBox(height: 8),
                            ],
                          ),
                  ),
                );
                return content;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      width: 430,
      constraints: const BoxConstraints(maxWidth: 430),
      padding: const EdgeInsets.fromLTRB(34, 38, 34, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.20),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _rise(_aLogo, _buildLogo()),
          const SizedBox(height: 20),
          _rise(
            _aTitle,
            const Column(
              children: [
                Text(
                  'Welcome to Groczy!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Sign in to order fresh veggies\ndelivered to your door, same day.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 16),
                _SocialProof(),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _rise(
            _aButton,
            Column(
              children: [
                _GoogleSignInButton(
                  loading: _loading,
                  onPressed: _loading ? null : _signInWithGoogle,
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, size: 12, color: AppColors.primary),
                    SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'Secure sign-in · No spam, ever',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _rise(
            _aPerks,
            const Row(
              children: [
                Expanded(
                    child: _PerkChip(
                        icon: Icons.delivery_dining_rounded,
                        color: Color(0xFFFF6F00),
                        label: 'Same Day',
                        sub: 'Delivery')),
                SizedBox(width: 10),
                Expanded(
                    child: _PerkChip(
                        icon: Icons.eco_rounded,
                        color: AppColors.primary,
                        label: '100%',
                        sub: 'Fresh')),
                SizedBox(width: 10),
                Expanded(
                    child: _PerkChip(
                        icon: Icons.credit_card_rounded,
                        color: Color(0xFF3949AB),
                        label: 'Safe',
                        sub: 'Payment')),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _rise(
            _aTerms,
            Column(
              children: [
                const Text(
                  'By continuing, you agree to our',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11.5,
                      height: 1.5,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    _LegalLink(
                      label: 'Terms & Conditions',
                      onTap: () => context.push(AppRoutes.terms),
                    ),
                    const Text('&',
                        style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary)),
                    _LegalLink(
                      label: 'Privacy Policy',
                      onTap: () => context.push(AppRoutes.privacy),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => context.go(AppRoutes.home),
                  icon: const Icon(Icons.arrow_back_rounded, size: 15),
                  label: const Text('Continue browsing'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _floatCtrl,
      builder: (context, child) {
        final dy = math.sin(_floatCtrl.value * math.pi * 2) * 4;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: Container(
        width: 86,
        height: 86,
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF1F8E9), Colors.white],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.primarySurface, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.22),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.asset(
            'assets/images/groczylogo.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Center(
              child: Icon(Icons.eco_rounded,
                  size: 40, color: AppColors.primary),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Left visual panel (wide screens) ──────────────────────────────────────────
class _VeggiePanel extends StatelessWidget {
  const _VeggiePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            Color(0xFF43A047),
          ],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withOpacity(0.35),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            // Decorative soft circles.
            Positioned(
              top: -70,
              right: -50,
              child: _circle(220, Colors.white.withOpacity(0.10)),
            ),
            Positioned(
              bottom: -90,
              left: -60,
              child: _circle(260, Colors.white.withOpacity(0.08)),
            ),
            Positioned(
              top: 140,
              right: 60,
              child: _circle(70, Colors.white.withOpacity(0.10)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(38, 40, 38, 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(100),
                      border:
                          Border.all(color: Colors.white.withOpacity(0.35)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.eco_rounded,
                            size: 15, color: Colors.white),
                        SizedBox(width: 7),
                        Text(
                          '100% FRESH VEGGIES',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Fresh veggies,\nstraight to\nyour door.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 39,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'From local farms to your kitchen, delivered the '
                    'very same day — fresh, clean and full of flavour.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.88),
                      fontSize: 15,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(150),
                          topRight: Radius.circular(150),
                          bottomLeft: Radius.circular(24),
                          bottomRight: Radius.circular(24),
                        ),
                        child: Image.asset(
                          'assets/images/hero_basket.jpg',
                          height: 245,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 245,
                            color: Colors.white.withOpacity(0.14),
                            alignment: Alignment.center,
                            child: Icon(Icons.eco_rounded,
                                size: 72, color: Colors.white.withOpacity(0.7)),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 16,
                        right: 16,
                        child: _glassBadge(
                          icon: Icons.grass_rounded,
                          iconColor: AppColors.primary,
                          title: 'Picked This Morning',
                          sub: 'Straight from farms',
                        ),
                      ),
                      Positioned(
                        bottom: 16,
                        left: 16,
                        child: _glassBadge(
                          icon: Icons.delivery_dining_rounded,
                          iconColor: const Color(0xFFFF6F00),
                          title: 'Same Day Delivery',
                          sub: 'Fresh always',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                          child: _miniPerk(
                              Icons.grass_rounded, 'Fresh Veggies')),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _miniPerk(
                              Icons.bolt_rounded, 'Super Fast')),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _miniPerk(
                              Icons.savings_rounded, 'Best Prices')),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  Widget _glassBadge({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String sub,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              Text(sub,
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniPerk(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.22)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 21, color: Colors.white),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ── Mobile header (narrow screens) ────────────────────────────────────────────
class _MobileHeader extends StatelessWidget {
  final VoidCallback onBack;
  const _MobileHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 22, 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF43A047)],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.30),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            visualDensity: VisualDensity.compact,
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_rounded,
                  color: Colors.white, size: 19),
            ),
          ),
          const SizedBox(width: 4),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/groczylogo.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.eco_rounded,
                      size: 26, color: AppColors.primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Groczy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Fresh Veggies, Delivered Same Day',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular back control used on the login screen's wide layout.
class _LoginBackButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LoginBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.9),
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: AppColors.primary.withOpacity(0.25),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.arrow_back_rounded,
              size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

// ── Animated background decorations ───────────────────────────────────────────
class _AnimatedBlobs extends StatelessWidget {
  final Animation<double> animation;
  const _AnimatedBlobs({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value * math.pi * 2;
        return Stack(
          children: [
            Positioned(
              top: -90 + math.sin(t) * 8,
              right: -70 + math.cos(t) * 6,
              child: _blob(300, AppColors.primaryLight.withOpacity(0.16)),
            ),
            Positioned(
              bottom: -110 + math.cos(t + 1.2) * 9,
              left: -80 + math.sin(t + 0.6) * 7,
              child: _blob(330, AppColors.secondaryLight.withOpacity(0.14)),
            ),
            Positioned(
              top: 180 + math.sin(t + 2.1) * 6,
              left: 40,
              child: _blob(90, AppColors.primary.withOpacity(0.08)),
            ),
          ],
        );
      },
    );
  }

  Widget _blob(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

class _FloatingVeggies extends StatelessWidget {
  final Animation<double> animation;
  final bool wide;
  const _FloatingVeggies({required this.animation, required this.wide});

  /// A veggie icon in a soft white bubble, bobbing gently. Material icons
  /// (instead of emoji) render identically on every platform.
  Widget _veggie(
    IconData icon,
    Color color, {
    double? left,
    double? right,
    required double top,
    required double phase,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final dy = math.sin((animation.value * 2 + phase) * math.pi) * 11;
        final dx = math.cos((animation.value * 2 + phase) * math.pi) * 5;
        return Positioned(
          left: left == null ? null : left + dx,
          right: right == null ? null : right - dx,
          top: top + dy,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.75),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: color),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _veggie(Icons.grass_rounded, const Color(0xFF43A047),
            left: 22, top: 66, phase: 0.0),
        _veggie(Icons.apple_rounded, const Color(0xFFE53935),
            right: 30, top: 104, phase: 0.7),
        _veggie(Icons.egg_alt_rounded, const Color(0xFFFB8C00),
            right: wide ? 84 : 18, top: wide ? 330 : 430, phase: 1.3),
        if (wide) ...[
          _veggie(Icons.eco_rounded, const Color(0xFF2E7D32),
              left: 54, top: 430, phase: 0.4),
          _veggie(Icons.spa_rounded, const Color(0xFF7CB342),
              right: 112, top: 54, phase: 1.8),
        ],
      ],
    );
  }
}

// ── Small pieces ──────────────────────────────────────────────────────────────
class _SocialProof extends StatelessWidget {
  const _SocialProof();

  @override
  Widget build(BuildContext context) {
    const avatars = [
      ('P', Color(0xFF2E7D32)),
      ('R', Color(0xFFFF8F00)),
      ('S', Color(0xFF43A047)),
      ('A', Color(0xFFFB8C00)),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 86,
          height: 26,
          child: Stack(
            children: [
              for (var i = 0; i < avatars.length; i++)
                Positioned(
                  left: i * 20.0,
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: avatars[i].$2,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      avatars[i].$1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        const Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, size: 13, color: Color(0xFFFF8F00)),
                  Icon(Icons.star_rounded, size: 13, color: Color(0xFFFF8F00)),
                  Icon(Icons.star_rounded, size: 13, color: Color(0xFFFF8F00)),
                  Icon(Icons.star_rounded, size: 13, color: Color(0xFFFF8F00)),
                  Icon(Icons.star_rounded, size: 13, color: Color(0xFFFF8F00)),
                  SizedBox(width: 4),
                  Text('4.8',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                ],
              ),
              Text(
                '10,000+ happy customers',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PerkChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String sub;
  const _PerkChip(
      {required this.icon,
      required this.color,
      required this.label,
      required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF1F8E9), Color(0xFFFAFDF6)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primarySurface),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withOpacity(0.13),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: color),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
              height: 1.2,
            ),
          ),
          Text(
            sub,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

/// Underlined footer link (Terms & Conditions / Privacy Policy) that opens
/// the matching legal page on top of sign-in, so Back returns to login.
class _LegalLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _LegalLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Google sign-in button with a gentle hover lift (web/desktop).
class _GoogleSignInButton extends StatefulWidget {
  final bool loading;
  final VoidCallback? onPressed;
  const _GoogleSignInButton({required this.loading, this.onPressed});

  @override
  State<_GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<_GoogleSignInButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.onPressed != null;
    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.identity()
          ..translate(0.0, _hovered && active ? -2.0 : 0.0),
        height: 56,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered && active
                ? AppColors.primary.withOpacity(0.45)
                : const Color(0xFFE3E7E3),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered && active
                  ? AppColors.primary.withOpacity(0.28)
                  : Colors.black.withOpacity(0.08),
              blurRadius: _hovered && active ? 20 : 12,
              offset: Offset(0, _hovered && active ? 8 : 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.onPressed,
            child: Center(
              child: widget.loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.primary),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _GoogleLogo(),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            'Continue with Google',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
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
  }
}

// Draws the Google "G" logo using CustomPaint — no image asset needed.
// Four coloured quadrants (red top-left, yellow top-right, green
// bottom-left, blue bottom-right) plus the blue horizontal spur of the G.
// The ring is inset by half the stroke width so nothing is clipped.
class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(26, 26), painter: _GoogleLogoPainter());
  }
}

class _GoogleLogoPainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _red = Color(0xFFEA4335);
  static const _yellow = Color(0xFFFBBC05);
  static const _green = Color(0xFF34A853);

  Paint _arcPaint(Color color, double strokeWidth) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.butt;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.22;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Small gap at each cardinal boundary so the four colours stay
    // visually separate instead of smearing into each other.
    const gap = 0.05;
    const sweep = math.pi / 2 - 2 * gap;

    // Canvas angles: 0 = 3 o'clock, positive = clockwise.
    // Yellow: top → right
    canvas.drawArc(rect, -math.pi / 2 + gap, sweep, false,
        _arcPaint(_yellow, stroke));
    // Blue: right → bottom
    canvas.drawArc(
        rect, gap, sweep, false, _arcPaint(_blue, stroke));
    // Green: bottom → left
    canvas.drawArc(rect, math.pi / 2 + gap, sweep, false,
        _arcPaint(_green, stroke));
    // Red: top → left (counter-clockwise)
    canvas.drawArc(rect, -math.pi / 2 + gap, -sweep, false,
        _arcPaint(_red, stroke));

    // Blue horizontal spur of the "G": centre → right edge, merging
    // seamlessly into the blue arc above it.
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - stroke / 2,
        radius + stroke / 2,
        stroke,
      ),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}
