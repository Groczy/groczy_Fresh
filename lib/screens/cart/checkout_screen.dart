// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../constants/app_constants.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../utils/razorpay.dart';
import '../../widgets/web_navbar.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _couponCtrl = TextEditingController();
  String _paymentMethod = 'cod';
  bool _placing = false;
  bool _useExistingAddress = false;
  AddressModel? _selectedAddress;

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _addressCtrl.dispose();
    _cityCtrl.dispose(); _stateCtrl.dispose(); _pincodeCtrl.dispose();
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cart = ref.read(cartProvider.notifier);
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) { context.go(AppRoutes.login); return; }

    AddressModel address;
    if (_useExistingAddress && _selectedAddress != null) {
      address = _selectedAddress!;
    } else {
      if (_nameCtrl.text.isEmpty || _addressCtrl.text.isEmpty || _cityCtrl.text.isEmpty || _pincodeCtrl.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all address fields')));
        return;
      }
      address = AddressModel(
        id: const Uuid().v4(),
        label: 'Home',
        fullAddress: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        state: _stateCtrl.text.trim(),
        pincode: _pincodeCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        contact: _phoneCtrl.text.trim(),
        latitude: 0,
        longitude: 0,
      );
    }

    final coupon = ref.read(couponProvider);
    final discount = coupon != null ? coupon.calculateDiscount(cart.subtotal) : 0.0;
    final grandTotal = cart.grandTotal - discount;

    if (_paymentMethod == 'online') {
      await _handleRazorpayPayment(user, address, discount, grandTotal);
    } else {
      await _submitOrder(user, address, discount, grandTotal, null);
    }
  }

  Future<void> _handleRazorpayPayment(
    UserModel user,
    AddressModel address,
    double discount,
    double grandTotal,
  ) async {
    final razorpayKey = await ref.read(razorpayKeyProvider.future);
    if (razorpayKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Online payment not configured. Please use Cash on Delivery.')),
      );
      return;
    }

    setState(() => _placing = true);
    try {
      final paymentId = await openRazorpayCheckout(
        key: razorpayKey,
        amount: grandTotal,
        name: user.name,
        email: user.email,
        phone: user.phone,
        description: 'Grocery Order',
      );
      if (paymentId == null) {
        setState(() => _placing = false);
        return; // User dismissed
      }

      await _submitOrder(user, address, discount, grandTotal, paymentId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Payment failed: $e')));
        setState(() => _placing = false);
      }
    }
  }

  Future<void> _submitOrder(
    UserModel user,
    AddressModel address,
    double discount,
    double grandTotal,
    String? paymentId,
  ) async {
    final cart = ref.read(cartProvider.notifier);
    final coupon = ref.read(couponProvider);

    final order = OrderModel(
      id: '',
      userId: user.uid,
      userName: user.name,
      userPhone: user.phone,
      items: ref.read(cartProvider),
      deliveryAddress: address,
      subtotal: cart.subtotal,
      deliveryFee: cart.deliveryFee,
      discount: discount,
      walletUsed: 0,
      grandTotal: grandTotal,
      status: OrderStatus.pending,
      paymentMethod: _paymentMethod,
      paymentId: paymentId,
      isPaid: paymentId != null,
      couponCode: coupon?.code,
      createdAt: DateTime.now(),
    );

    setState(() => _placing = true);
    try {
      await ref.read(orderServiceProvider).placeOrder(order);
      ref.read(cartProvider.notifier).clearCart();
      ref.read(couponProvider.notifier).removeCoupon();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order placed successfully!')),
        );
        context.go(AppRoutes.home);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Order failed: $e')));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.read(cartProvider.notifier);
    final items = ref.watch(cartProvider);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final coupon = ref.watch(couponProvider);
    final discount = coupon != null ? coupon.calculateDiscount(cart.subtotal) : 0.0;

    if (items.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => context.go(AppRoutes.cart));
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: const WebNavBar(
        showBack: true,
        backTo: AppRoutes.cart,
      ),
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: Address + Payment
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Checkout', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 20),

                      // Existing addresses
                      if (user != null && user.addresses.isNotEmpty) ...[
                        _SectionCard(
                          title: 'Saved Addresses',
                          child: Column(
                            children: [
                              ...user.addresses.map((addr) => RadioListTile<String>(
                                value: addr.id,
                                groupValue: _useExistingAddress ? _selectedAddress?.id : null,
                                onChanged: (v) => setState(() {
                                  _useExistingAddress = true;
                                  _selectedAddress = addr;
                                }),
                                title: Text('${addr.name} — ${addr.fullAddress}',
                                    style: const TextStyle(fontSize: 13)),
                                subtitle: Text('${addr.city}, ${addr.pincode}',
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                activeColor: AppColors.primary,
                              )),
                              RadioListTile<String>(
                                value: 'new',
                                groupValue: _useExistingAddress ? null : 'new',
                                onChanged: (_) => setState(() { _useExistingAddress = false; _selectedAddress = null; }),
                                title: const Text('Add new address', style: TextStyle(fontSize: 13)),
                                activeColor: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // New address form
                      if (!_useExistingAddress)
                        _SectionCard(
                          title: 'Delivery Address',
                          child: Column(
                            children: [
                              Row(children: [
                                Expanded(child: _Field(ctrl: _nameCtrl, label: 'Full Name')),
                                const SizedBox(width: 12),
                                Expanded(child: _Field(ctrl: _phoneCtrl, label: 'Phone')),
                              ]),
                              const SizedBox(height: 12),
                              _Field(ctrl: _addressCtrl, label: 'Full Address', maxLines: 2),
                              const SizedBox(height: 12),
                              Row(children: [
                                Expanded(child: _Field(ctrl: _cityCtrl, label: 'City')),
                                const SizedBox(width: 12),
                                Expanded(child: _Field(ctrl: _stateCtrl, label: 'State')),
                                const SizedBox(width: 12),
                                Expanded(child: _Field(ctrl: _pincodeCtrl, label: 'Pincode')),
                              ]),
                            ],
                          ),
                        ),

                      const SizedBox(height: 16),

                      // Payment
                      _SectionCard(
                        title: 'Payment Method',
                        child: Column(
                          children: [
                            RadioListTile<String>(
                              value: 'cod',
                              groupValue: _paymentMethod,
                              onChanged: (v) => setState(() => _paymentMethod = v!),
                              title: const Text('Cash on Delivery'),
                              activeColor: AppColors.primary,
                            ),
                            RadioListTile<String>(
                              value: 'online',
                              groupValue: _paymentMethod,
                              onChanged: (v) => setState(() => _paymentMethod = v!),
                              title: const Text('Online Payment (Razorpay)'),
                              activeColor: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),

                // Right: Order summary
                SizedBox(
                  width: 300,
                  child: _SectionCard(
                    title: 'Order Summary',
                    child: Column(
                      children: [
                        ...items.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text('${item.productName} x${item.quantity}',
                                  style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
                              Text('₹${item.totalPrice.toInt()}', style: const TextStyle(fontSize: 13)),
                            ],
                          ),
                        )),
                        const Divider(height: 20),
                        // Coupon
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _couponCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'Coupon code',
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () async {
                                final uid = ref.read(authStateProvider).valueOrNull?.uid ?? '';
                                final ok = await ref.read(couponProvider.notifier)
                                    .applyCoupon(_couponCtrl.text.trim(), cart.subtotal, uid);
                                if (!ok && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(ref.read(couponProvider.notifier).errorMessage ?? 'Invalid coupon'),
                                  ));
                                }
                              },
                              child: const Text('Apply'),
                            ),
                          ],
                        ),
                        if (coupon != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Coupon (${coupon.code})', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                              Row(children: [
                                Text('-₹${discount.toInt()}', style: const TextStyle(color: AppColors.success, fontSize: 12)),
                                IconButton(
                                  onPressed: () => ref.read(couponProvider.notifier).removeCoupon(),
                                  icon: const Icon(Icons.close, size: 14),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ]),
                            ],
                          ),
                        ],
                        const Divider(height: 20),
                        _Row('Subtotal', '₹${cart.subtotal.toInt()}'),
                        _Row('Delivery', cart.deliveryFee == 0 ? 'FREE' : '₹${cart.deliveryFee.toInt()}'),
                        if (discount > 0) _Row('Discount', '-₹${discount.toInt()}', color: AppColors.success),
                        const Divider(height: 16),
                        _Row('Total', '₹${(cart.grandTotal - discount).toInt()}', bold: true),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _placing ? null : _placeOrder,
                            child: _placing
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Place Order'),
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

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final int maxLines;
  const _Field({required this.ctrl, required this.label, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, isDense: true),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;
  const _Row(this.label, this.value, {this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: AppColors.textSecondary,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: color ?? (bold ? AppColors.primary : AppColors.textPrimary))),
        ],
      ),
    );
  }
}
