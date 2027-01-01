import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/product_image.dart';
import 'cart_screen.dart';

class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key, required this.orderId});

  final String orderId;

  static const _steps = [
    'Order Confirmed',
    'Packed',
    'Shipped',
    'Out for Delivery',
    'Delivered',
  ];

  void _confirmCancel(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cream,
        title: Text('Cancel Order?', style: serif(20)),
        content: Text('Are you sure you want to cancel order $orderId?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Order'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: crimson),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await store.cancelOrder(orderId);
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: crimson,
                    content: Text('Could not cancel order. Please try again.'),
                  ),
                );
              }
            },
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('Order $orderId', style: serif(21, color: lightGold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final idx = store.orders.indexWhere((o) => o.id == orderId);
          if (idx == -1) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 56,
                      color: wine.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 12),
                    Text('Order not found', style: serif(20)),
                    const SizedBox(height: 6),
                    Text(
                      'Order $orderId could not be located.',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            );
          }
          final order = store.orders[idx];
          final cancelled = order.status == 'Cancelled';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Status banner & tracking timeline
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: gold.withValues(alpha: 0.65)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Tracking Status', style: serif(18)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: cancelled
                                ? Colors.red.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: cancelled
                                  ? Colors.red.shade300
                                  : Colors.green.shade300,
                            ),
                          ),
                          child: Text(
                            order.status,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: cancelled
                                  ? Colors.red.shade800
                                  : Colors.green.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (cancelled)
                      const Text(
                        'This order has been cancelled.',
                        style: TextStyle(color: crimson),
                      )
                    else
                      for (var i = 0; i < _steps.length; i++)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                Icon(
                                  i <= order.stepIndex
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  size: 20,
                                  color: i <= order.stepIndex
                                      ? wine
                                      : Colors.grey.shade400,
                                ),
                                if (i < _steps.length - 1)
                                  Container(
                                    width: 2,
                                    height: 22,
                                    color: i < order.stepIndex
                                        ? wine
                                        : Colors.grey.shade300,
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Text(
                                _steps[i],
                                style: TextStyle(
                                  fontWeight: i <= order.stepIndex
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: i <= order.stepIndex
                                      ? wine
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ],
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Items ordered
              Text('Items (${order.itemCount})', style: serif(18)),
              const SizedBox(height: 8),
              for (final item in order.items)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8F0),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: gold.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: productImage(
                          item.product.image,
                          width: 56,
                          height: 66,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Size: ${item.size} • Qty: ${item.qty}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '₹${item.product.price * item.qty}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: wine,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),

              // Delivery & Payment
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: gold.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Delivery & Payment', style: serif(17)),
                    const SizedBox(height: 6),
                    Text(order.addressSummary),
                    const SizedBox(height: 4),
                    Text(
                      'Payment: ${order.paymentMethod}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Bill summary
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: gold.withValues(alpha: 0.5)),
                ),
                child: Column(
                  children: [
                    _row('Subtotal', '₹${order.subtotal}'),
                    if (order.discount > 0)
                      _row(
                        'Discount',
                        '-₹${order.discount}',
                        color: Colors.green.shade700,
                      ),
                    if (order.gstAmount > 0)
                      _row('GST', '₹${order.gstAmount}'),
                    _row(
                      'Delivery',
                      order.deliveryFee == 0 ? 'FREE' : '₹${order.deliveryFee}',
                    ),
                    const Divider(height: 16),
                    _row('Total', '₹${order.total}', bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Actions
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: wine,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () {
                  store.reorder(order);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CartScreen()),
                  );
                },
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Reorder Items'),
              ),
              if (!cancelled && order.stepIndex <= 1) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: crimson,
                    side: const BorderSide(color: crimson),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => _confirmCancel(context),
                  child: const Text('Cancel Order'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    final s = TextStyle(
      fontSize: bold ? 16 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: color ?? (bold ? wine : const Color(0xFF4A2525)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: s), Text(value, style: s)],
      ),
    );
  }
}
