import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_constants.dart';
import '../../constants/responsive.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/web_navbar.dart';

/// Live URL of the customer web app — used when sharing a referral code.
const String _kSiteUrl = 'https://groczy.github.io/groczy_customer/';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authStateProvider).valueOrNull != null;
    final horizontal = Responsive.pagePadding(context).left;

    if (!isLoggedIn) return const _SignInRequired();

    final userAsync = ref.watch(currentUserProvider);
    final ordersAsync = ref.watch(userOrdersProvider);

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
                  const _PageHeader(),
                  const SizedBox(height: 20),
                  userAsync.when(
                    loading: () => const _ProfileSkeleton(),
                    error: (_, __) => const _MessageCard(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not load your profile',
                      message: 'Please check your connection and try again.',
                    ),
                    data: (user) {
                      if (user == null) {
                        return const _MessageCard(
                          icon: Icons.person_off_outlined,
                          title: 'Profile not found',
                          message:
                              'We could not find your account details yet. Try signing in again.',
                        );
                      }
                      return ProfileOverview(
                        user: user,
                        ordersAsync: ordersAsync,
                      );
                    },
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Body ──────────────────────────────────────────────────────────────────────

/// The signed-in account view.
///
/// Kept separate from [ProfileScreen] so it can be rendered (and tested)
/// without the Firebase-backed providers and the navigation bar.
class ProfileOverview extends StatelessWidget {
  final UserModel user;
  final AsyncValue<List<OrderModel>> ordersAsync;

  const ProfileOverview({
    super.key,
    required this.user,
    required this.ordersAsync,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = Responsive.width(context) >= 900;

    final mainColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AddressesCard(user: user),
        const SizedBox(height: 20),
        _RecentOrdersCard(ordersAsync: ordersAsync),
      ],
    );

    final sideColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReferralCard(user: user),
        const SizedBox(height: 20),
        const _QuickLinksCard(),
        const SizedBox(height: 20),
        const _LegalLinksCard(),
        const SizedBox(height: 20),
        const _SignOutButton(),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProfileHero(user: user),
        const SizedBox(height: 18),
        _StatsRow(user: user),
        const SizedBox(height: 22),
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: mainColumn),
              const SizedBox(width: 20),
              Expanded(flex: 2, child: sideColumn),
            ],
          )
        else ...[
          mainColumn,
          const SizedBox(height: 20),
          sideColumn,
        ],
      ],
    );
  }
}

// ── Page header ───────────────────────────────────────────────────────────────
class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 19),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Account',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: Responsive.isMobile(context) ? 19 : 22,
                  ),
            ),
            const Text(
              'Manage your details, addresses and rewards',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────
class _ProfileHero extends ConsumerWidget {
  final UserModel user;
  const _ProfileHero({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = Responsive.isMobile(context);
    final hasPhoto = user.photoUrl != null && user.photoUrl!.isNotEmpty;

    final identity = Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: isMobile ? 30 : 34,
                backgroundColor: Colors.white,
                backgroundImage:
                    hasPhoto ? NetworkImage(user.photoUrl!) : null,
                child: hasPhoto
                    ? null
                    : Text(
                        user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                        style: TextStyle(
                          fontSize: isMobile ? 26 : 30,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
              ),
            ),
            Positioned(
              right: -2,
              bottom: -2,
              child: GestureDetector(
                onTap: () => _editProfile(context, ref, user),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primaryDark, width: 2),
                  ),
                  child: const Icon(Icons.edit_rounded,
                      size: 13, color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name.isEmpty ? 'Your account' : user.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              if (user.phone.isNotEmpty)
                _HeroLine(icon: Icons.phone_rounded, text: user.phone),
              if (user.email != null && user.email!.isNotEmpty)
                _HeroLine(icon: Icons.mail_outline_rounded, text: user.email!),
              _HeroLine(
                icon: Icons.calendar_today_rounded,
                text: 'Member since ${DateFormat('MMMM yyyy').format(user.createdAt)}',
              ),
            ],
          ),
        ),
      ],
    );

    final editButton = OutlinedButton.icon(
      onPressed: () => _editProfile(context, ref, user),
      icon: const Icon(Icons.edit_outlined, size: 16),
      label: const Text('Edit profile'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white54),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 26),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [identity, const SizedBox(height: 18), editButton],
            )
          : Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: 16),
                editButton,
              ],
            ),
    );
  }
}

class _HeroLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HeroLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 13, color: Colors.white70),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats ─────────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final UserModel user;
  const _StatsRow({required this.user});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _StatTile(
        icon: Icons.account_balance_wallet_rounded,
        iconColor: AppColors.primary,
        iconBg: AppColors.primarySurface,
        label: 'Wallet balance',
        value: '₹${user.walletBalance.toStringAsFixed(2)}',
        hint: '+ Add money',
        hintColor: AppColors.primary,
        onTap: () => context.go(AppRoutes.wallet),
      ),
      _StatTile(
        icon: Icons.stars_rounded,
        iconColor: const Color(0xFFF59E0B),
        iconBg: const Color(0xFFFEF3C7),
        label: 'Loyalty points',
        value: '${user.loyaltyPoints}',
        hint: 'Reward points earned',
      ),
      _StatTile(
        icon: Icons.receipt_long_rounded,
        iconColor: AppColors.info,
        iconBg: const Color(0xFFDBEAFE),
        label: 'Total orders',
        value: '${user.totalOrders}',
        hint: 'All time',
      ),
      _StatTile(
        icon: Icons.card_giftcard_rounded,
        iconColor: const Color(0xFF7C3AED),
        iconBg: const Color(0xFFEDE9FE),
        label: 'Referrals',
        value: '${user.totalReferrals}',
        hint: 'Friends joined',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // 4 columns once each tile is wide enough for its label, 2 columns on
        // phones that can fit them, and a single column on very narrow ones.
        final columns = constraints.maxWidth >= 880
            ? 4
            : constraints.maxWidth >= 344
                ? 2
                : 1;
        final width =
            (constraints.maxWidth - (columns - 1) * 14) / columns;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [for (final tile in tiles) SizedBox(width: width, child: tile)],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final String hint;
  final Color? hintColor;
  final VoidCallback? onTap;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.hint,
    this.hintColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          hint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            color: hintColor ?? AppColors.textHint,
            fontWeight:
                hintColor == null ? FontWeight.w400 : FontWeight.w700,
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Side-by-side icon + text needs room for the full label; when
                // the tile is narrow (2-up on phones) stack the icon above.
                if (constraints.maxWidth < 210) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      iconBox,
                      const SizedBox(height: 10),
                      textBlock,
                    ],
                  );
                }
                return Row(
                  children: [
                    iconBox,
                    const SizedBox(width: 12),
                    Expanded(child: textBlock),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ── Addresses ─────────────────────────────────────────────────────────────────
class _AddressesCard extends ConsumerWidget {
  final UserModel user;
  const _AddressesCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = user.addresses;
    final defaultId = user.defaultAddressId;

    return _Card(
      title: 'Saved addresses',
      subtitle: addresses.isEmpty
          ? 'Add an address for faster checkout'
          : '${addresses.length} ${addresses.length == 1 ? 'address' : 'addresses'} saved',
      trailing: FilledButton.icon(
        onPressed: () => _openAddressDialog(context, ref),
        icon: const Icon(Icons.add_rounded, size: 17),
        label: const Text('Add new'),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      child: addresses.isEmpty
          ? const _EmptyHint(
              icon: Icons.location_on_outlined,
              message:
                  'No saved addresses yet. Add one so checkout is just a tap.',
            )
          : Column(
              children: [
                for (var i = 0; i < addresses.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _AddressTile(
                    address: addresses[i],
                    isDefault: addresses[i].id == defaultId ||
                        (defaultId == null && addresses[i].isDefault),
                    onSetDefault: () async {
                      try {
                        await ref
                            .read(authServiceProvider)
                            .setDefaultAddress(user.uid, addresses[i].id);
                      } catch (_) {
                        if (context.mounted) {
                          _toast(context, 'Could not update the default address');
                        }
                      }
                    },
                    onEdit: () => _openAddressDialog(context, ref,
                        existing: addresses[i]),
                    onDelete: () => _confirmDelete(context, ref, addresses[i]),
                  ),
                ],
              ],
            ),
    );
  }

  Future<void> _openAddressDialog(
    BuildContext context,
    WidgetRef ref, {
    AddressModel? existing,
  }) async {
    final draft = await showDialog<_AddressDraft>(
      context: context,
      builder: (_) => _AddressDialog(
        existing: existing,
        hasOtherAddresses: user.addresses.isNotEmpty,
      ),
    );
    if (draft == null || !context.mounted) return;

    try {
      await ref.read(authServiceProvider).saveAddress(
            user.uid,
            draft.address,
            makeDefault: draft.makeDefault,
          );
      if (context.mounted) {
        _toast(context, existing == null ? 'Address saved' : 'Address updated');
      }
    } catch (e) {
      if (context.mounted) _toast(context, 'Could not save the address');
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, AddressModel address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete address?'),
        content: Text(
          '${address.fullAddress}\n\nThis cannot be undone.',
          style: const TextStyle(fontSize: 13.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref.read(authServiceProvider).deleteAddress(user.uid, address.id);
      if (context.mounted) _toast(context, 'Address deleted');
    } catch (_) {
      if (context.mounted) _toast(context, 'Could not delete the address');
    }
  }
}

class _AddressTile extends StatelessWidget {
  final AddressModel address;
  final bool isDefault;
  final VoidCallback onSetDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AddressTile({
    required this.address,
    required this.isDefault,
    required this.onSetDefault,
    required this.onEdit,
    required this.onDelete,
  });

  IconData get _labelIcon {
    switch (address.label.toLowerCase()) {
      case 'work':
        return Icons.work_outline_rounded;
      case 'other':
        return Icons.place_outlined;
      default:
        return Icons.home_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = [
      address.city,
      if (address.state.isNotEmpty) address.state,
      if (address.pincode.isNotEmpty) address.pincode,
    ].where((e) => e.isNotEmpty).join(', ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDefault ? AppColors.primarySurface : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDefault
              ? AppColors.primary.withValues(alpha: 0.3)
              : Colors.transparent,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(_labelIcon, color: AppColors.primary, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        address.name.isEmpty ? address.label : address.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Tag(label: address.label),
                    if (isDefault) ...[
                      const SizedBox(width: 6),
                      const _Tag(label: 'Default', filled: true),
                    ],
                  ],
                ),
                if (address.contact.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      address.contact,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  address.fullAddress,
                  style: const TextStyle(
                      fontSize: 12.5, height: 1.45, color: AppColors.textSecondary),
                ),
                if (address.landmark != null && address.landmark!.isNotEmpty)
                  Text(
                    'Landmark: ${address.landmark}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                if (location.isNotEmpty)
                  Text(
                    location,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                const SizedBox(height: 6),
                // Wrap so the actions reflow onto a second line on narrow
                // screens instead of overflowing.
                Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  children: [
                    if (!isDefault)
                      _InlineAction(
                        icon: Icons.star_outline_rounded,
                        label: 'Set default',
                        onTap: onSetDefault,
                      ),
                    _InlineAction(
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                      onTap: onEdit,
                    ),
                    _InlineAction(
                      icon: Icons.delete_outline_rounded,
                      label: 'Delete',
                      color: AppColors.error,
                      onTap: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final bool filled;
  const _Tag({required this.label, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: filled ? null : Border.all(color: AppColors.divider),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: filled ? Colors.white : AppColors.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InlineAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _InlineAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: c),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Recent orders ─────────────────────────────────────────────────────────────
class _RecentOrdersCard extends StatelessWidget {
  final AsyncValue<List<OrderModel>> ordersAsync;
  const _RecentOrdersCard({required this.ordersAsync});

  @override
  Widget build(BuildContext context) {
    final orders = ordersAsync.valueOrNull;
    final recent = (orders ?? const <OrderModel>[])
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final visible = recent.take(3).toList();

    return _Card(
      title: 'Recent orders',
      subtitle: recent.isEmpty
          ? 'Your order history will appear here'
          : '${recent.length} ${recent.length == 1 ? 'order' : 'orders'} so far',
      trailing: TextButton(
        onPressed: () => context.go(AppRoutes.orders),
        child: const Text('View all'),
      ),
      child: ordersAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => const _EmptyHint(
          icon: Icons.cloud_off_rounded,
          message: 'Could not load your orders right now.',
        ),
        data: (_) => visible.isEmpty
            ? _EmptyHint(
                icon: Icons.receipt_long_outlined,
                message: 'You have not placed any orders yet.',
                actionLabel: 'Start shopping',
                onAction: () => context.go(AppRoutes.home),
              )
            : Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _OrderRow(order: visible[i]),
                  ],
                ],
              ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final OrderModel order;
  const _OrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final itemCount = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final names = order.items.map((i) => i.productName).join(', ');

    return InkWell(
      onTap: () => context.go('${AppRoutes.orderDetail}/${order.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.shopping_bag_outlined,
                  color: AppColors.primary, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    names.isEmpty ? 'Order' : names,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '#${order.id.length > 8 ? order.id.substring(0, 8) : order.id} · '
                    '${DateFormat('d MMM yyyy').format(order.createdAt)} · '
                    '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${order.grandTotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                _StatusChip(status: order.status),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final OrderStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
            color: color, fontWeight: FontWeight.w600, fontSize: 10.5),
      ),
    );
  }
}

// ── Referral ──────────────────────────────────────────────────────────────────
class _ReferralCard extends StatelessWidget {
  final UserModel user;
  const _ReferralCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final code = user.referralCode;

    if (code.isEmpty) {
      return const _Card(
        title: 'Refer & earn',
        subtitle: 'Invite friends to Groczy',
        child: _EmptyHint(
          icon: Icons.card_giftcard_outlined,
          message: 'Your referral code will appear here shortly.',
        ),
      );
    }

    return _Card(
      title: 'Refer & earn',
      subtitle: 'Share your code, earn rewards',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                const Text(
                  'Your referral code',
                  style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.3),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  code,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (context.mounted) _toast(context, 'Referral code copied');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  label: const Text('Copy code'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _share(context, code),
                  icon: const Icon(Icons.share_outlined, size: 15),
                  label: const Text('Share'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
          if (user.totalReferrals > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${user.totalReferrals} ${user.totalReferrals == 1 ? 'friend has' : 'friends have'} joined with your code',
              style: const TextStyle(
                  fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _share(BuildContext context, String code) async {
    final message =
        'Hi! Shop fresh veggies with Groczy — delivered the same day. Use my referral code $code and get a welcome reward: $_kSiteUrl';
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        _toast(context, 'Could not open WhatsApp — copy the code instead');
      }
    } catch (_) {
      if (context.mounted) {
        _toast(context, 'Could not open WhatsApp — copy the code instead');
      }
    }
  }
}

// ── Quick links ───────────────────────────────────────────────────────────────
class _QuickLinksCard extends StatelessWidget {
  const _QuickLinksCard();

  @override
  Widget build(BuildContext context) {
    const links = <_LinkData>[
      _LinkData(Icons.receipt_long_outlined, 'My Orders', AppRoutes.orders),
      _LinkData(Icons.favorite_border_rounded, 'Wishlist', AppRoutes.wishlist),
      _LinkData(Icons.local_offer_outlined, 'Offers', AppRoutes.offers),
      _LinkData(Icons.shopping_cart_outlined, 'Cart', AppRoutes.cart),
    ];

    return _Card(
      title: 'Quick links',
      subtitle: 'Jump to what you need',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 320 ? 2 : 1;
          final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final link in links)
                SizedBox(
                  width: width,
                  child: _LinkTile(
                    icon: link.icon,
                    label: link.label,
                    onTap: () => context.go(link.route),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LinkData {
  final IconData icon;
  final String label;
  final String route;
  const _LinkData(this.icon, this.label, this.route);
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _LinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Legal ─────────────────────────────────────────────────────────────────────
class _LegalLinksCard extends StatelessWidget {
  const _LegalLinksCard();

  @override
  Widget build(BuildContext context) {
    return _Card(
      title: 'Help & legal',
      subtitle: 'Policies and information',
      child: Column(
        children: [
          _LinkTile(
            icon: Icons.description_outlined,
            label: 'Terms & conditions',
            onTap: () => context.go(AppRoutes.terms),
          ),
          const SizedBox(height: 10),
          _LinkTile(
            icon: Icons.privacy_tip_outlined,
            label: 'Privacy policy',
            onTap: () => context.go(AppRoutes.privacy),
          ),
        ],
      ),
    );
  }
}

// ── Sign out ──────────────────────────────────────────────────────────────────
class _SignOutButton extends ConsumerWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              shape:
                  RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Log out?'),
              content: const Text(
                'You will need to sign in again to view your orders and addresses.',
                style: TextStyle(fontSize: 13.5, height: 1.5),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Stay signed in',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style:
                      ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                  child: const Text('Log out'),
                ),
              ],
            ),
          );
          if (confirmed != true || !context.mounted) return;

          await ref.read(authServiceProvider).signOut();
          if (context.mounted) context.go(AppRoutes.home);
        },
        icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 18),
        label: const Text('Logout',
            style: TextStyle(color: AppColors.error)),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.error),
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// ── Dialogs ───────────────────────────────────────────────────────────────────
class _AddressDraft {
  final AddressModel address;
  final bool makeDefault;
  const _AddressDraft(this.address, this.makeDefault);
}

class _AddressDialog extends StatefulWidget {
  final AddressModel? existing;
  final bool hasOtherAddresses;

  const _AddressDialog({this.existing, required this.hasOtherAddresses});

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _contactCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _landmarkCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _pincodeCtrl;

  late String _label;
  late bool _makeDefault;

  static const _labels = ['Home', 'Work', 'Other'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _contactCtrl = TextEditingController(text: existing?.contact ?? '');
    _addressCtrl = TextEditingController(text: existing?.fullAddress ?? '');
    _landmarkCtrl = TextEditingController(text: existing?.landmark ?? '');
    _cityCtrl = TextEditingController(text: existing?.city ?? '');
    _stateCtrl = TextEditingController(text: existing?.state ?? '');
    _pincodeCtrl = TextEditingController(text: existing?.pincode ?? '');
    _label = _labels.contains(existing?.label) ? existing!.label : 'Home';
    _makeDefault = existing?.isDefault ?? !widget.hasOtherAddresses;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _addressCtrl.dispose();
    _landmarkCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pincodeCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _AddressDraft(
        AddressModel(
          id: widget.existing?.id ?? '',
          label: _label,
          fullAddress: _addressCtrl.text.trim(),
          landmark: _landmarkCtrl.text.trim().isEmpty
              ? null
              : _landmarkCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          state: _stateCtrl.text.trim(),
          pincode: _pincodeCtrl.text.trim(),
          name: _nameCtrl.text.trim(),
          contact: _contactCtrl.text.trim(),
          latitude: widget.existing?.latitude ?? 0,
          longitude: widget.existing?.longitude ?? 0,
          isDefault: _makeDefault,
        ),
        _makeDefault,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(widget.existing == null ? 'Add address' : 'Edit address'),
      content: SizedBox(
        width: 460,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Dialog content is ~260px wide on a 390px phone: stack the
            // side-by-side fields and drop the segmented-button icons so
            // labels stay on one line.
            final narrow = constraints.maxWidth < 380;
            final nameField = TextFormField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Full name *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null,
            );
            final contactField = TextFormField(
              controller: _contactCtrl,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Phone'),
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty) return null;
                if (!RegExp(r'^[0-9+\-\s]{6,15}$').hasMatch(value)) {
                  return 'Invalid phone';
                }
                return null;
              },
            );
            final cityField = TextFormField(
              controller: _cityCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'City *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'City is required' : null,
            );
            final stateField = TextFormField(
              controller: _stateCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'State'),
            );
            final pincodeField = TextFormField(
              controller: _pincodeCtrl,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Pincode *'),
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty) return 'Required';
                if (!RegExp(r'^[0-9]{4,10}$').hasMatch(value)) {
                  return 'Invalid';
                }
                return null;
              },
            );

            return SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Label',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        for (final l in _labels)
                          ButtonSegment(
                            value: l,
                            label: Text(l),
                            icon: narrow
                                ? null
                                : Icon(
                                    l == 'Home'
                                        ? Icons.home_outlined
                                        : l == 'Work'
                                            ? Icons.work_outline_rounded
                                            : Icons.place_outlined,
                                    size: 15,
                                  ),
                          ),
                      ],
                      selected: {_label},
                      showSelectedIcon: false,
                      style: narrow
                          ? const ButtonStyle(
                              padding: WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(horizontal: 6)),
                              textStyle: WidgetStatePropertyAll(
                                  TextStyle(fontSize: 12.5)),
                            )
                          : null,
                      onSelectionChanged: (s) => setState(() => _label = s.first),
                    ),
                    const SizedBox(height: 14),
                    if (narrow) ...[
                      nameField,
                      const SizedBox(height: 10),
                      contactField,
                    ] else
                      Row(
                        children: [
                          Expanded(child: nameField),
                          const SizedBox(width: 10),
                          Expanded(child: contactField),
                        ],
                      ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      textInputAction: TextInputAction.next,
                      decoration:
                          const InputDecoration(labelText: 'Full address *'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Address is required'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _landmarkCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Landmark (optional)'),
                    ),
                    const SizedBox(height: 10),
                    if (narrow) ...[
                      cityField,
                      const SizedBox(height: 10),
                      stateField,
                      const SizedBox(height: 10),
                      pincodeField,
                    ] else
                      Row(
                        children: [
                          Expanded(child: cityField),
                          const SizedBox(width: 10),
                          Expanded(child: stateField),
                          const SizedBox(width: 10),
                          Expanded(child: pincodeField),
                        ],
                      ),
                    const SizedBox(height: 6),
                    CheckboxListTile(
                      value: _makeDefault,
                      onChanged: (v) =>
                          setState(() => _makeDefault = v ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.primary,
                      dense: true,
                      title: const Text(
                        'Set as default delivery address',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.existing == null ? 'Save address' : 'Update'),
        ),
      ],
    );
  }
}

Future<void> _editProfile(
    BuildContext context, WidgetRef ref, UserModel user) async {
  final result = await showDialog<_ProfileDraft>(
    context: context,
    builder: (_) => _EditProfileDialog(user: user),
  );
  if (result == null || !context.mounted) return;

  try {
    await ref.read(authServiceProvider).updateUserProfile(
          uid: user.uid,
          name: result.name,
          email: result.email,
        );
    if (context.mounted) _toast(context, 'Profile updated');
  } catch (_) {
    if (context.mounted) _toast(context, 'Could not update your profile');
  }
}

class _ProfileDraft {
  final String name;
  final String? email;
  const _ProfileDraft(this.name, this.email);
}

class _EditProfileDialog extends StatefulWidget {
  final UserModel user;
  const _EditProfileDialog({required this.user});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _emailCtrl = TextEditingController(text: widget.user.email ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final email = _emailCtrl.text.trim();
    Navigator.of(context).pop(
      _ProfileDraft(_nameCtrl.text.trim(), email.isEmpty ? null : email),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Edit profile'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Name is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) {
                  final value = (v ?? '').trim();
                  if (value.isEmpty) return null;
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),
              if (widget.user.phone.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.user.phone,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    helperText: 'Contact support to change',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Save changes')),
      ],
    );
  }
}

// ── Shared pieces ─────────────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Widget child;

  const _Card({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyHint({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: AppColors.textHint),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 12.5, height: 1.5, color: AppColors.textSecondary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.textHint),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 12.5, height: 1.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: bar(double.infinity, 78)),
            const SizedBox(width: 14),
            Expanded(child: bar(double.infinity, 78)),
            const SizedBox(width: 14),
            Expanded(child: bar(double.infinity, 78)),
            const SizedBox(width: 14),
            Expanded(child: bar(double.infinity, 78)),
          ],
        ),
        const SizedBox(height: 22),
        bar(double.infinity, 260),
      ],
    );
  }
}

class _SignInRequired extends StatelessWidget {
  const _SignInRequired();

  @override
  Widget build(BuildContext context) {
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
                const Icon(Icons.account_circle_outlined,
                    size: 52, color: AppColors.textHint),
                const SizedBox(height: 16),
                Text(
                  'Login to view your profile',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Track orders, manage addresses and earn rewards.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13, height: 1.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () =>
                      context.go('${AppRoutes.login}?redirect=%2Fprofile'),
                  child: const Text('Login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String _statusLabel(OrderStatus s) {
  switch (s) {
    case OrderStatus.pending:
      return 'Pending';
    case OrderStatus.placed:
      return 'Placed';
    case OrderStatus.confirmed:
      return 'Confirmed';
    case OrderStatus.packing:
      return 'Packing';
    case OrderStatus.packed:
      return 'Packed';
    case OrderStatus.outForDelivery:
      return 'Out for delivery';
    case OrderStatus.delivered:
      return 'Delivered';
    case OrderStatus.cancelled:
      return 'Cancelled';
    case OrderStatus.refunded:
      return 'Refunded';
  }
}

Color _statusColor(OrderStatus s) {
  switch (s) {
    case OrderStatus.delivered:
      return AppColors.success;
    case OrderStatus.cancelled:
      return AppColors.error;
    case OrderStatus.refunded:
      return AppColors.warning;
    case OrderStatus.outForDelivery:
      return AppColors.info;
    default:
      return AppColors.primary;
  }
}
