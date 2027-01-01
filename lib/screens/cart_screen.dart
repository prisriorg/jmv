import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/product_image.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.onBrowse});

  final VoidCallback? onBrowse;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  void _applyCoupon() {
    final code = _couponController.text.trim().toUpperCase();
    final err = store.applyCoupon(code);
    final pct = store.appliedCouponPct;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: err == null ? wine : Colors.red.shade700,
          content: Text(
            err ?? 'Coupon ${store.appliedCoupon} applied ($pct% off)',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('My Cart', style: serif(22, color: lightGold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final entries = <(CartLine, Product)>[];
          for (final line in store.cartLines.values) {
            final p = store.findProduct(line.productId);
            if (p != null) entries.add((line, p));
          }
          if (entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: 64,
                      color: wine.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 12),
                    Text('Your cart is empty', style: serif(20)),
                    if (widget.onBrowse != null) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: wine),
                        onPressed: widget.onBrowse,
                        child: const Text('Start Shopping'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    if (store.freeDeliveryAbove > 0 &&
                        store.subtotal < store.freeDeliveryAbove)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEFD9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: gold.withValues(alpha: 0.6)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_shipping_outlined,
                              color: wine,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Add ₹${store.freeDeliveryAbove - store.subtotal} more for FREE delivery',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: wine,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final (line, p) in entries)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8F0),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: gold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: productImage(
                                store.imageForLine(line, p),
                                width: 64,
                                height: 76,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${line.color} • Size: ${line.size}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₹${p.price * line.qty}',
                                    style: const TextStyle(
                                      color: wine,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      store.removeCartLine(line.key),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: crimson,
                                    size: 20,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          store.changeLineQty(line.key, -1),
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                        color: wine,
                                        size: 21,
                                      ),
                                    ),
                                    Text(
                                      '${line.qty}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          store.changeLineQty(line.key, 1),
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                        color: wine,
                                        size: 21,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gold.withValues(alpha: 0.6)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_offer_outlined,
                            color: wine,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _couponController,
                              decoration: const InputDecoration(
                                hintText: 'Coupon code (e.g. JMV10)',
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          if (store.appliedCoupon != null)
                            IconButton(
                              onPressed: store.clearCoupon,
                              icon: const Icon(Icons.close, size: 18),
                            )
                          else
                            TextButton(
                              onPressed: _applyCoupon,
                              child: const Text('Apply'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gold.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        children: [
                          _billRow('Subtotal', '₹${store.subtotal}'),
                          if (store.discountAmount > 0)
                            _billRow(
                              'Coupon (${store.appliedCoupon})',
                              '-₹${store.discountAmount}',
                              color: Colors.green.shade700,
                            ),
                          if (store.gstAmount > 0)
                            _billRow(
                              store.settings.gstType == 'percent'
                                  ? 'GST (${store.settings.gstValue}%)'
                                  : 'GST',
                              '₹${store.gstAmount}',
                            ),
                          _billRow(
                            'Delivery',
                            store.deliveryFee == 0
                                ? 'FREE'
                                : '₹${store.deliveryFee}',
                          ),
                          const Divider(height: 18),
                          _billRow('Total', '₹${store.total}', bold: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F0),
                  border: Border(
                    top: BorderSide(color: gold.withValues(alpha: 0.5)),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: wine,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CheckoutScreen(),
                      ),
                    ),
                    child: Text(
                      'Proceed to Checkout • ₹${store.total}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _billRow(String label, String value, {bool bold = false, Color? color}) {
    final style = TextStyle(
      fontSize: bold ? 16 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: color ?? (bold ? wine : const Color(0xFF4A2525)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
