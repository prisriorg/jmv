import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/store.dart';
import 'addresses_screen.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _payment = 'Cash on Delivery';
  bool _placing = false;

  Future<void> _placeOrder() async {
    if (_placing) return;
    final addr = store.defaultAddress;
    if (addr == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: crimson,
            content: const Text('Please add a delivery address first'),
            action: SnackBarAction(
              label: 'ADD',
              textColor: lightGold,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AddressesScreen(),
                ),
              ),
            ),
          ),
        );
      return;
    }

    setState(() => _placing = true);
    try {
      final order = await store.placeOrder(
        paymentMethod: _payment,
        addressSummary:
            '${addr.name} • ${addr.phone} • ${addr.line}, ${addr.city} - ${addr.pincode}',
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderSuccessScreen(order: order),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: crimson,
            content: Text('Order could not be placed. Please try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('Checkout', style: serif(22, color: lightGold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final addr = store.defaultAddress;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Delivery Address', style: serif(19)),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AddressesScreen(),
                            ),
                          ),
                          child: const Text('Change'),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gold.withValues(alpha: 0.6)),
                      ),
                      child: addr == null
                          ? Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'No delivery address added yet',
                                    style: TextStyle(color: crimson),
                                  ),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: wine,
                                  ),
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const AddressesScreen(),
                                    ),
                                  ),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Add'),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  addr.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(addr.phone),
                                const SizedBox(height: 4),
                                Text(
                                  '${addr.line}, ${addr.city} - ${addr.pincode}',
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 20),
                    Text('Payment Method', style: serif(19)),
                    const SizedBox(height: 8),
                    for (final (label, icon) in const [
                      ('Cash on Delivery', Icons.payments_outlined),
                      ('UPI (GPay / PhonePe)', Icons.account_balance_wallet_outlined),
                      ('Credit / Debit Card', Icons.credit_card_outlined),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: const Color(0xFFFFF8F0),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: _payment == label
                                  ? wine
                                  : gold.withValues(alpha: 0.5),
                              width: _payment == label ? 1.5 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: Icon(icon, color: wine),
                            title: Text(label),
                            trailing: Icon(
                              _payment == label
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: wine,
                            ),
                            onTap: () => setState(() => _payment = label),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text('Order Summary', style: serif(19)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gold.withValues(alpha: 0.6)),
                      ),
                      child: Column(
                        children: [
                          for (final line in store.cartLines.values)
                            if (store.findProduct(line.productId) case final p?)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${p.name} (${line.color}, ${line.size}) × ${line.qty}',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                    Text(
                                      '₹${p.price * line.qty}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          const Divider(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Payable (${store.cartCount} items)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '₹${store.total}',
                                style: serif(22, color: wine, weight: 700),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                color: const Color(0xFFFFF8F0),
                child: SafeArea(
                  top: false,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: wine,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _placeOrder,
                    child: const Text(
                      'Place Order',
                      style: TextStyle(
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
}
