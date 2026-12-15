// ignore_for_file: deprecated_member_use

// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/web_navbar.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  String _statusLabel(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending: return 'Pending';
      case OrderStatus.placed: return 'Placed';
      case OrderStatus.confirmed: return 'Confirmed';
      case OrderStatus.packing: return 'Packing';
      case OrderStatus.packed: return 'Packed';
      case OrderStatus.outForDelivery: return 'Out for Delivery';
      case OrderStatus.delivered: return 'Delivered';
      case OrderStatus.cancelled: return 'Cancelled';
      case OrderStatus.refunded: return 'Refunded';
    }
  }

  Color _statusColor(OrderStatus s) {
    switch (s) {
      case OrderStatus.delivered: return AppColors.success;
      case OrderStatus.cancelled: return AppColors.error;
      case OrderStatus.outForDelivery: return AppColors.info;
      default: return AppColors.warning;
    }
  }

  Future<void> _showCancelDialog(BuildContext context, WidgetRef ref, String orderId) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Are you sure you want to cancel this order?'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(orderServiceProvider).cancelOrder(
        orderId,
        reasonCtrl.text.trim().isEmpty ? 'Cancelled by customer' : reasonCtrl.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order cancelled successfully')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      appBar: const WebNavBar(
        showBack: true,
        backTo: AppRoutes.orders,
      ),
      backgroundColor: AppColors.background,
      body: orderAsync.when(
        data: (order) {
          if (order == null) return const Center(child: Text('Order not found'));
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Order #${order.id}',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              Text(DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt),
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: _statusColor(order.status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(_statusLabel(order.status),
                              style: TextStyle(color: _statusColor(order.status), fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Items
                    _Card(
                      title: 'Items Ordered',
                      child: Column(
                        children: order.items.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(child: Text('${item.productName} × ${item.quantity}',
                                  style: const TextStyle(fontSize: 14))),
                              Text('₹${item.totalPrice.toInt()}',
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        )).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Price breakdown
                    _Card(
                      title: 'Price Details',
                      child: Column(
                        children: [
                          _Row('Subtotal', '₹${order.subtotal.toInt()}'),
                          _Row('Delivery', order.deliveryFee == 0 ? 'FREE' : '₹${order.deliveryFee.toInt()}'),
                          if (order.discount > 0) _Row('Discount', '-₹${order.discount.toInt()}', color: AppColors.success),
                          const Divider(height: 16),
                          _Row('Total Paid', '₹${order.grandTotal.toInt()}', bold: true),
                          _Row('Payment', order.paymentMethod.toUpperCase()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Delivery address
                    _Card(
                      title: 'Delivery Address',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.deliveryAddress.name,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(order.deliveryAddress.fullAddress,
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          Text('${order.deliveryAddress.city}, ${order.deliveryAddress.pincode}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ),

                    // Cancel order button
                    if (order.status == OrderStatus.pending ||
                        order.status == OrderStatus.placed ||
                        order.status == OrderStatus.confirmed) ...[  
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _showCancelDialog(context, ref, order.id),
                          icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
                          label: const Text('Cancel Order', style: TextStyle(color: AppColors.error)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.error),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Failed to load order')),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          child,
        ],
      ),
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
          Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: color ?? (bold ? AppColors.primary : AppColors.textPrimary))),
        ],
      ),
    );
  }
}
