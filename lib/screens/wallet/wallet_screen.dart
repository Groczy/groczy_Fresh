// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../constants/app_constants.dart';
import '../../constants/responsive.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/razorpay.dart';
import '../../widgets/web_navbar.dart';

/// Wallet balance, top-up and activity history.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: const WebNavBar(showBack: true, backTo: AppRoutes.profile),
      backgroundColor: AppColors.background,
      body: Scrollbar(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Padding(
                padding: Responsive.pagePadding(context),
                child: userAsync.when(
                  loading: () => const _WalletSkeleton(),
                  error: (_, __) => const _MessageCard(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load your wallet',
                    message: 'Please check your connection and try again.',
                  ),
                  data: (user) {
                    if (user == null) {
                      return const _MessageCard(
                        icon: Icons.lock_outline_rounded,
                        title: 'Sign in to view your wallet',
                        message: 'Your balance and top-ups are linked to your '
                            'Groczy account.',
                      );
                    }
                    return _WalletBody(user: user);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WalletBody extends ConsumerWidget {
  final UserModel user;
  const _WalletBody({required this.user});

  Future<void> _addMoney(BuildContext context, WidgetRef ref) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddMoneyDialog(user: user),
    );
    if (added == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Money added to your wallet')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(walletTransactionsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _BalanceCard(
          user: user,
          onAddMoney: () => _addMoney(context, ref),
        ),
        const SizedBox(height: 16),
        _TransactionsCard(transactions: transactions),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ── Balance hero ──────────────────────────────────────────────────────────────
class _BalanceCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onAddMoney;
  const _BalanceCard({required this.user, required this.onAddMoney});

  @override
  Widget build(BuildContext context) {
    final isNarrow = Responsive.width(context) < 560;
    final balance = '₹${user.walletBalance.toStringAsFixed(2)}';

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.account_balance_wallet_rounded,
                  color: Colors.white, size: 21),
            ),
            const SizedBox(width: 12),
            const Text(
              'Groczy Wallet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Available balance',
          style: TextStyle(color: Colors.white70, fontSize: 12.5),
        ),
        const SizedBox(height: 4),
        Text(
          balance,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${user.loyaltyPoints} loyalty points · secure payments',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );

    final addButton = FilledButton.icon(
      onPressed: onAddMoney,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Add money'),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        textStyle:
            const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: isNarrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: addButton),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: heading),
                const SizedBox(width: 20),
                addButton,
              ],
            ),
    );
  }
}

// ── Activity ──────────────────────────────────────────────────────────────────
class _TransactionsCard extends StatelessWidget {
  final AsyncValue<List<WalletTransaction>> transactions;
  const _TransactionsCard({required this.transactions});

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
          const Text(
            'Recent activity',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Top-ups, refunds and cashback',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          transactions.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => const _EmptyActivity(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load activity',
              message: 'Pull to refresh or try again later.',
            ),
            data: (items) {
              if (items.isEmpty) {
                return const _EmptyActivity(
                  icon: Icons.receipt_long_outlined,
                  title: 'No wallet activity yet',
                  message: 'Add money to your wallet and it will show up here.',
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 20, color: AppColors.divider),
                    _TransactionRow(transaction: items[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final WalletTransaction transaction;
  const _TransactionRow({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final credit = transaction.isCredit;
    final color = credit ? AppColors.primary : AppColors.error;
    final sign = credit ? '+' : '-';

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: credit
                ? AppColors.primarySurface
                : const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            credit ? Icons.south_west_rounded : Icons.north_east_rounded,
            size: 18,
            color: color,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction.description.isEmpty
                    ? (credit ? 'Wallet credit' : 'Wallet debit')
                    : transaction.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('d MMM yyyy, h:mm a')
                    .format(transaction.createdAt),
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$sign₹${transaction.amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  const _EmptyActivity({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.textSecondary, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Add money dialog ──────────────────────────────────────────────────────────
class _AddMoneyDialog extends ConsumerStatefulWidget {
  final UserModel user;
  const _AddMoneyDialog({required this.user});

  @override
  ConsumerState<_AddMoneyDialog> createState() => _AddMoneyDialogState();
}

class _AddMoneyDialogState extends ConsumerState<_AddMoneyDialog> {
  static const _presets = [100.0, 250.0, 500.0, 1000.0, 2000.0];
  static const _minAmount = 10.0;
  static const _maxAmount = 10000.0;

  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  bool _paying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountCtrl.text = '500';
    _amountCtrl.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _amountCtrl.removeListener(_onAmountChanged);
    _amountCtrl.dispose();
    super.dispose();
  }

  void _onAmountChanged() => setState(() {});

  double get _amount => double.tryParse(_amountCtrl.text.trim()) ?? 0;

  Future<void> _pay() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _paying = true;
      _error = null;
    });

    try {
      final key = await ref.read(razorpayKeyProvider.future);
      if (key.isEmpty) {
        setState(() {
          _paying = false;
          _error = 'Online payments are not configured yet. '
              'Please try again later.';
        });
        return;
      }

      final paymentId = await openRazorpayCheckout(
        key: key,
        amount: _amount,
        name: widget.user.name,
        email: widget.user.email,
        phone: widget.user.phone,
        description: 'Wallet top-up',
      );
      if (paymentId == null) {
        if (mounted) setState(() => _paying = false);
        return;
      }

      await ref.read(walletServiceProvider).topUp(
            uid: widget.user.uid,
            amount: _amount,
            paymentId: paymentId,
          );

      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _paying = false;
          _error = 'Payment could not be completed. '
              'If money was deducted, please contact support.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Add money'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose an amount',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _presets)
                    _AmountChip(
                      amount: preset,
                      selected: _amount == preset,
                      onTap: () {
                        _amountCtrl.text = preset.toInt().toString();
                        _amountCtrl.selection = TextSelection.collapsed(
                            offset: _amountCtrl.text.length);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                enabled: !_paying,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Or enter an amount',
                  prefixText: '₹ ',
                  helperText: 'Between ₹10 and ₹10,000',
                ),
                validator: (value) {
                  final amount = double.tryParse((value ?? '').trim());
                  if (amount == null) return 'Enter an amount';
                  if (amount < _minAmount) return 'Minimum ₹10';
                  if (amount > _maxAmount) return 'Maximum ₹10,000';
                  return null;
                },
                onFieldSubmitted: (_) => _pay(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.error),
                ),
              ],
              const SizedBox(height: 14),
              const Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 14, color: AppColors.textSecondary),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Secure payment via Razorpay',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _paying ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: _paying ? null : _pay,
          child: _paying
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Text(_amount > 0
                  ? 'Pay ₹${_amount.toInt()}'
                  : 'Add money'),
        ),
      ],
    );
  }
}

class _AmountChip extends StatelessWidget {
  final double amount;
  final bool selected;
  final VoidCallback onTap;

  const _AmountChip({
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySurface : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Text(
          '₹${amount.toInt()}',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

// ── States ────────────────────────────────────────────────────────────────────
class _WalletSkeleton extends StatelessWidget {
  const _WalletSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          height: 168,
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECECF1)),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      ],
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
      margin: const EdgeInsets.symmetric(vertical: 40),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECECF1)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppColors.primary, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.profile),
            child: const Text('Back to profile'),
          ),
        ],
      ),
    );
  }
}
