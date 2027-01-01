import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/store.dart';
import 'login_screen.dart';

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  Future<void> _openAddSheet(BuildContext context) async {
    if (!store.isLoggedIn) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(popOnSuccess: true),
        ),
      );
      if (!store.isLoggedIn || !context.mounted) return;
    }
    final name = TextEditingController();
    final phone = TextEditingController();
    final line = TextEditingController();
    final city = TextEditingController();
    final pincode = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.viewInsetsOf(ctx).bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add Delivery Address', style: serif(20)),
              const SizedBox(height: 12),
              _field(name, 'Full Name'),
              _field(phone, 'Phone Number', type: TextInputType.phone),
              _field(line, 'House / Street / Area'),
              Row(
                children: [
                  Expanded(child: _field(city, 'City')),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(
                      pincode,
                      'Pincode',
                      type: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: wine,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () async {
                  final n = name.text.trim();
                  final ph = phone.text.replaceAll(RegExp(r'\D'), '');
                  final ln = line.text.trim();
                  final ct = city.text.trim();
                  final pin = pincode.text.replaceAll(RegExp(r'\D'), '');
                  final validPhone = RegExp(r'^[6-9]\d{9}$').hasMatch(ph);
                  final validPin = RegExp(r'^\d{6}$').hasMatch(pin);
                  if (n.isEmpty ||
                      !validPhone ||
                      ln.isEmpty ||
                      ct.isEmpty ||
                      !validPin) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: crimson,
                        content: Text(
                          'Enter name, valid 10-digit mobile, address, city & 6-digit pincode',
                        ),
                      ),
                    );
                    return;
                  }
                  try {
                    await store.addAddress(
                      name: n,
                      phone: ph,
                      line: ln,
                      city: ct,
                      pincode: pin,
                      isDefault: true,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (_) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: crimson,
                        content: Text(
                          'Could not save address. Please try again.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Save Address'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _field(
    TextEditingController c,
    String hint, {
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: hint,
        filled: true,
        fillColor: const Color(0xFFFFF8F0),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('Addresses', style: serif(22, color: lightGold)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: wine,
        foregroundColor: lightGold,
        onPressed: () => _openAddSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Address'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          if (store.addresses.isEmpty) {
            return const Center(child: Text('No addresses saved'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
            itemCount: store.addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final a = store.addresses[i];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: a.isDefault ? wine : gold.withValues(alpha: 0.6),
                    width: a.isDefault ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            a.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (a.isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: gold.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Default',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: wine,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(a.phone),
                    const SizedBox(height: 2),
                    Text('${a.line}, ${a.city} - ${a.pincode}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (!a.isDefault)
                          TextButton(
                            onPressed: () async {
                              try {
                                await store.setDefaultAddress(a.id);
                              } catch (_) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: crimson,
                                    content: Text(
                                      'Could not update default address.',
                                    ),
                                  ),
                                );
                              }
                            },
                            child: const Text('Set Default'),
                          ),
                        const Spacer(),
                        IconButton(
                          onPressed: () async {
                            try {
                              await store.removeAddress(a.id);
                            } catch (_) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: crimson,
                                  content: Text('Could not delete address.'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            color: crimson,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
