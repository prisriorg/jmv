import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_update.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'addresses_screen.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'help_support_screen.dart';
import 'home_screen.dart';
import 'legal_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tab = 0;
  String? _category;
  int? _minPrice;
  int? _maxPrice;
  DateTime? _lastBackPress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForMandatoryUpdate(context);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      checkForMandatoryUpdate(context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _go(int tab) => setState(() => _tab = tab);

  void _handleBack(bool didPop, Object? _) {
    if (didPop) return;

    // 1. Close navigation drawer if it is open.
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }

    // 2. Return to Home tab from any other tab.
    if (_tab != 0) {
      _go(0);
      return;
    }

    // 3. Require double back press on Home tab to exit.
    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
            content: Text('Press back again to exit'),
          ),
        );
      return;
    }

    SystemNavigator.pop();
  }

  Widget _drawerItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
    int badgeCount = 0,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: active
            ? const Color(0xFFF6D9B2).withValues(alpha: 0.55)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: Icon(
            icon,
            size: 21,
            color: active ? crimson : wine,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: active ? deepWine : const Color(0xFF3E1F1F),
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          trailing: badgeCount > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: wine,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: lightGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _drawerSection(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: wine.withValues(alpha: 0.6),
        ),
      ),
    ),
  );

  void _openPage(BuildContext context, Widget page) {
    Navigator.of(context).pop();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _drawer(BuildContext context) {
    return Drawer(
      backgroundColor: cream,
      child: ListenableBuilder(
        listenable: store,
        builder: (_, _) => Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 18,
                18,
                16,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [deepWine, wine, Color(0xFF8C1633)],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: gold.withValues(alpha: 0.75),
                    width: 1.4,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/images/jmv_logo.png',
                    height: 56,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Jai Maa Vaishno Garments\n& Shumitra Saree Ghar',
                    style: serif(13, color: lightGold, weight: 500),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_outline,
                          color: lightGold,
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          store.isLoggedIn
                              ? store.loggedInPhone!
                              : 'Guest Shopper',
                          style: const TextStyle(
                            color: cream,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 4, bottom: 12),
                children: [
                  _drawerSection('Shop'),
                  _drawerItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    active: _tab == 0,
                    onTap: () {
                      Navigator.of(context).pop();
                      _go(0);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.grid_view_rounded,
                    label: 'Categories',
                    active: _tab == 1,
                    onTap: () {
                      Navigator.of(context).pop();
                      _go(1);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.favorite_border_rounded,
                    label: 'Wishlist',
                    active: _tab == 2,
                    badgeCount: store.wishlist.length,
                    onTap: () {
                      Navigator.of(context).pop();
                      _go(2);
                    },
                  ),
                  _drawerItem(
                    icon: Icons.shopping_cart_outlined,
                    label: 'My Cart',
                    active: _tab == 3,
                    badgeCount: store.cartCount,
                    onTap: () {
                      Navigator.of(context).pop();
                      _go(3);
                    },
                  ),
                  _drawerSection('Account'),
                  _drawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'My Orders',
                    badgeCount: store.orders.length,
                    onTap: () => _openPage(context, const OrdersScreen()),
                  ),
                  _drawerItem(
                    icon: Icons.location_on_outlined,
                    label: 'Saved Addresses',
                    onTap: () => _openPage(context, const AddressesScreen()),
                  ),
                  _drawerItem(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifications',
                    badgeCount: store.unreadCount,
                    onTap: () =>
                        _openPage(context, const NotificationsScreen()),
                  ),
                  _drawerItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Profile',
                    active: _tab == 4,
                    onTap: () {
                      Navigator.of(context).pop();
                      _go(4);
                    },
                  ),
                  _drawerSection('Support & Legal'),
                  _drawerItem(
                    icon: Icons.support_agent_rounded,
                    label: 'Help & Support',
                    onTap: () =>
                        _openPage(context, const HelpSupportScreen()),
                  ),
                  _drawerItem(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Policy',
                    onTap: () => _openPage(
                      context,
                      const LegalScreen(type: LegalDocType.privacy),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: store.isLoggedIn
                          ? OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: crimson,
                                side: BorderSide(
                                  color: crimson.withValues(alpha: 0.55),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                store.logout();
                                Navigator.of(context).pop();
                              },
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: const Text('Logout'),
                            )
                          : FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: wine,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _openPage(
                                context,
                                const LoginScreen(popOnSuccess: true),
                              ),
                              icon: const Icon(
                                Icons.phone_android_rounded,
                                size: 18,
                              ),
                              label: const Text('Login with Phone'),
                            ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'JMV v1.0.0',
                      style: TextStyle(
                        fontSize: 11,
                        color: wine.withValues(alpha: 0.5),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page() => switch (_tab) {
    1 => CategoriesScreen(
      selected: _category,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      onSelect: (c) => setState(() => _category = c),
      onClearPrice: () => setState(() {
        _minPrice = null;
        _maxPrice = null;
      }),
    ),
    2 => WishlistScreen(onBrowse: () => _go(1)),
    3 => CartScreen(onBrowse: () => _go(1)),
    4 => const ProfileScreen(),
    _ => HomePage(
      onCategory: (c) => setState(() {
        _category = c;
        _minPrice = null;
        _maxPrice = null;
        _tab = 1;
      }),
      onPricePick: (minP, maxP) => setState(() {
        _category = null;
        _minPrice = minP;
        _maxPrice = maxP;
        _tab = 1;
      }),
      onCart: () => _go(3),
    ),
  };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handleBack,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          key: _scaffoldKey,
          drawer: _drawer(context),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .04),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: KeyedSubtree(key: ValueKey(_tab), child: _page()),
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: store,
          builder: (_, __) => NavigationBar(
            backgroundColor: cream,
            indicatorColor: const Color(0xFFF8D1A8),
            selectedIndex: _tab,
            onDestinationSelected: _go,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.grid_view),
                label: 'Categories',
              ),
              const NavigationDestination(
                icon: Icon(Icons.favorite_border),
                selectedIcon: Icon(Icons.favorite),
                label: 'Wishlist',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: store.cartCount > 0,
                  label: Text('${store.cartCount}'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                label: 'Cart',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
