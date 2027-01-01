import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_update.dart';
import '../core/theme.dart';
import '../data/store.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'home_screen.dart';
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

  Widget _drawer(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home', 0),
      (Icons.grid_view, 'Categories', 1),
      (Icons.favorite_border, 'Wishlist', 2),
      (Icons.shopping_cart_outlined, 'Cart', 3),
      (Icons.person_outline, 'Profile', 4),
    ];

    return Drawer(
      backgroundColor: cream,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 20,
              20,
              20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [deepWine, wine]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('JMV', style: serif(28, color: gold, weight: 700)),
                const SizedBox(height: 2),
                Text(
                  'Jai Maa Vaishno Garments\n& Shumitra Saree Ghar',
                  style: serif(13, color: lightGold, weight: 500),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final item in items)
            ListTile(
              leading: Icon(
                item.$1,
                color: _tab == item.$3 ? crimson : wine,
              ),
              title: Text(
                item.$2,
                style: TextStyle(
                  color: _tab == item.$3 ? crimson : wine,
                  fontWeight: _tab == item.$3
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              selected: _tab == item.$3,
              selectedTileColor: const Color(0xFFF8D1A8).withValues(alpha: 0.4),
              onTap: () {
                Navigator.of(context).pop();
                _go(item.$3);
              },
            ),
        ],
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
