import 'package:flutter/material.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'addresses_screen.dart';
import 'help_support_screen.dart';
import 'legal_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        title: Text('Profile', style: serif(22, color: lightGold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Reveal(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  image: const DecorationImage(
                    image: AssetImage('assets/images/header_bg.jpg'),
                    fit: BoxFit.cover,
                    alignment: Alignment(0, -0.2),
                  ),
                  border: Border.all(color: gold.withValues(alpha: 0.7)),
                ),
                child: Column(
                  children: [
                    Image.asset('assets/images/jmv_logo.png', height: 84),
                    const SizedBox(height: 8),
                    Text(
                      store.isLoggedIn
                          ? store.loggedInPhone!
                          : 'Jai Maa Vaishno Garments\n& Shumitra Saree Ghar',
                      textAlign: TextAlign.center,
                      style: serif(16, color: lightGold),
                    ),
                    const SizedBox(height: 10),
                    if (store.isLoggedIn)
                      TextButton.icon(
                        onPressed: store.logout,
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: gold,
                          size: 18,
                        ),
                        label: const Text(
                          'Logout',
                          style: TextStyle(color: gold),
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: lightGold,
                          side: const BorderSide(color: gold),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const LoginScreen(popOnSuccess: true),
                          ),
                        ),
                        icon: const Icon(Icons.phone_android_rounded, size: 18),
                        label: const Text('Login with Phone'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _stat('${store.orders.length}', 'Orders'),
                const SizedBox(width: 8),
                _stat('${store.wishlist.length}', 'Wishlist'),
                const SizedBox(width: 8),
                _stat('${store.cartCount}', 'In Cart'),
              ],
            ),
            const SizedBox(height: 16),
            _tile(
              context,
              Icons.inventory_2_outlined,
              'My Orders',
              const OrdersScreen(),
            ),
            _tile(
              context,
              Icons.favorite_border,
              'Wishlist',
              const WishlistScreen(),
            ),
            _tile(
              context,
              Icons.location_on_outlined,
              'Saved Addresses',
              const AddressesScreen(),
            ),
            _tile(
              context,
              Icons.notifications_none_rounded,
              'Notifications',
              const NotificationsScreen(),
            ),
            _tile(
              context,
              Icons.support_agent,
              'Help & Support',
              const HelpSupportScreen(),
            ),
            const SizedBox(height: 8),
            _tile(
              context,
              Icons.privacy_tip_outlined,
              'Privacy Policy',
              const LegalScreen(type: LegalDocType.privacy),
            ),
            _tile(
              context,
              Icons.description_outlined,
              'Terms & Conditions',
              const LegalScreen(type: LegalDocType.terms),
            ),
            _tile(
              context,
              Icons.assignment_return_outlined,
              'Return & Refund Policy',
              const LegalScreen(type: LegalDocType.returns),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: const Color(0xFFFFF8F0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: crimson.withValues(alpha: 0.4)),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: crimson,
                  ),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: crimson,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: crimson),
                  onTap: () => _confirmDeleteAccount(context),
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text(
                'JMV v1.0.0',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cream,
        title: Text('Delete Account?', style: serif(20)),
        content: const Text(
          'This will permanently delete your account, saved addresses, orders, wishlist, and cart data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: crimson),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await store.deleteAccount();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: wine,
                    content: Text('Account and associated data deleted'),
                  ),
                );
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: crimson,
                    content: Text(
                      'Could not delete account. Please try again.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          Text(value, style: serif(22, color: wine, weight: 700)),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );

  Widget _tile(
    BuildContext context,
    IconData icon,
    String label,
    Widget screen,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: const Color(0xFFFFF8F0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: gold.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon, color: wine),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right, color: wine),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => screen)),
      ),
    ),
  );
}
