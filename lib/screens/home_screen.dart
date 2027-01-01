import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/product_card.dart';
import '../widgets/product_image.dart';
import '../widgets/skeleton.dart';
import 'notifications_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.onCategory,
    required this.onCart,
    this.onPricePick,
  });

  final ValueChanged<String?> onCategory;
  final VoidCallback onCart;
  final void Function(int? minPrice, int? maxPrice)? onPricePick;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final showSkeleton = store.isLoading && !store.isSynced;
        final found = products
            .where(
              (p) => '${p.name} ${p.category}'.toLowerCase().contains(
                _query.toLowerCase(),
              ),
            )
            .toList();

        return RefreshIndicator(
          color: wine,
          onRefresh: store.syncFromBackend,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(context),
              Reveal(
                delay: 150,
                child: BannerSlider(onShopNow: () => widget.onCategory(null)),
              ),
              Reveal(
                delay: 300,
                child: showSkeleton
                    ? const HomeCategoryRowSkeleton()
                    : _categoryRow(),
              ),
              Reveal(
                delay: 450,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium,
                        color: Color(0xFFC9861F),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text('New Arrivals', style: serif(21))),
                      TextButton(
                        onPressed: () => widget.onCategory(null),
                        child: const Text('View All →'),
                      ),
                    ],
                  ),
                ),
              ),
              Reveal(
                delay: 600,
                child: showSkeleton
                    ? const HomeHorizontalProductsSkeleton()
                    : SizedBox(
                        height: 230,
                        child: found.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      store.syncError ?? 'No products found',
                                      textAlign: TextAlign.center,
                                    ),
                                    if (store.syncError != null) ...[
                                      const SizedBox(height: 10),
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: wine,
                                        ),
                                        onPressed: store.syncFromBackend,
                                        icon: const Icon(
                                          Icons.refresh_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Retry'),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  10,
                                ),
                                itemCount: found.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (_, i) => SizedBox(
                                  width: 132,
                                  child: ProductCard(
                                    found[i],
                                    tag: 'home-${found[i].id}',
                                  ),
                                ),
                              ),
                      ),
              ),
              Reveal(
                delay: 750,
                child: Bouncy(
                  onTap: () => widget.onCategory(null),
                  child: const OfferBanner(),
                ),
              ),
              Reveal(
                delay: 820,
                child: _sectionHeader(
                  Icons.auto_awesome,
                  'Shop by Occasion',
                  onTap: () => widget.onCategory(null),
                ),
              ),
              Reveal(delay: 880, child: _occasionRow()),
              Reveal(
                delay: 920,
                child: _sectionHeader(
                  Icons.local_fire_department,
                  'Best Sellers',
                  onTap: () => widget.onCategory(null),
                ),
              ),
              Reveal(
                delay: 960,
                child: showSkeleton
                    ? const CategoryGridSkeleton(itemCount: 4)
                    : _bestSellersGrid(found),
              ),
              Reveal(delay: 1000, child: _pricePicksRow()),
              Reveal(delay: 1040, child: _bridalSpotlight()),
              const Reveal(delay: 1080, child: _TrustStrip()),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        border: Border(
          bottom: BorderSide(color: gold.withValues(alpha: 0.55), width: 1.2),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332A0208),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(23)),
        child: SizedBox(
          height: topPad + 184,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/header_bg.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.18),
              ),
              Positioned(
                top: topPad + 6,
                left: 0,
                right: 0,
                child: Center(
                  child: Hero(
                    tag: 'jmv-logo',
                    createRectTween: (begin, end) =>
                        MaterialRectArcTween(begin: begin, end: end),
                    child: Image.asset(
                      'assets/images/jmv_logo.png',
                      height: 102,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: topPad + 18,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Scaffold.of(context).openDrawer(),
                      icon: const Icon(
                        Icons.menu_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const Spacer(),
                    ListenableBuilder(
                      listenable: store,
                      builder: (_, _) => IconButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        ),
                        icon: Badge(
                          isLabelVisible: store.unreadCount > 0,
                          backgroundColor: const Color(0xFFE5262F),
                          textColor: Colors.white,
                          label: Text(
                            '${store.unreadCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          offset: const Offset(6, -6),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: store,
                      builder: (_, _) => IconButton(
                        onPressed: widget.onCart,
                        icon: Badge(
                          isLabelVisible: store.cartCount > 0,
                          backgroundColor: const Color(0xFFE5262F),
                          textColor: Colors.white,
                          label: Text(
                            '${store.cartCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          offset: const Offset(6, -6),
                          child: const Icon(
                            Icons.shopping_cart_outlined,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: cream,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    textAlignVertical: TextAlignVertical.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFF3E1F1F),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search for Sarees, Garments...',
                      hintStyle: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF836A63),
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF4A2525),
                        size: 24,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () => ScaffoldMessenger.of(context)
                            .showSnackBar(
                              const SnackBar(
                                content: Text('Visual search coming soon'),
                              ),
                            ),
                        icon: const Icon(
                          Icons.center_focus_weak_rounded,
                          color: Color(0xFF4A2525),
                          size: 22,
                        ),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(
    IconData icon,
    String title, {
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFC9861F), size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: serif(20))),
          if (onTap != null)
            TextButton(onPressed: onTap, child: const Text('View All →')),
        ],
      ),
    );
  }

  Widget _occasionRow() {
    const occasions = [
      ('Wedding', 'Lehengas', Icons.diamond_outlined),
      ('Festive', 'Sarees', Icons.celebration_outlined),
      ('Party Wear', 'Suits', Icons.star_outline_rounded),
      ('Daily Wear', 'Kurtis', Icons.checkroom_outlined),
    ];

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        itemCount: occasions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final item = occasions[i];
          return Bouncy(
            onTap: () => widget.onCategory(item.$2),
            child: Container(
              width: 112,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: i.isEven
                      ? const [wine, deepWine]
                      : const [Color(0xFF4A0414), wine],
                ),
                border: Border.all(color: gold.withValues(alpha: 0.7)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$3, color: lightGold, size: 26),
                  const SizedBox(height: 6),
                  Text(
                    item.$1,
                    style: serif(14, color: cream, weight: 600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _bestSellersGrid(List<Product> found) {
    final items = found.take(4).toList();
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: Text('No products found')),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.70,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) => ProductCard(
          items[i],
          tag: 'best-${items[i].id}',
        ),
      ),
    );
  }

  Widget _pricePicksRow() {
    const picks = <(String, int?, int?)>[
      ('Under ₹999', null, 999),
      ('Under ₹1,499', null, 1499),
      ('Under ₹1,999', null, 1999),
      ('Premium Edit', 2000, null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(Icons.local_offer_outlined, 'Shop by Price'),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            itemCount: picks.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final (label, minP, maxP) = picks[i];
              return Bouncy(
                onTap: () {
                  if (widget.onPricePick != null) {
                    widget.onPricePick!(minP, maxP);
                  } else {
                    widget.onCategory(null);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8F0),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: gold, width: 1.2),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: wine,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _bridalSpotlight() {
    return Bouncy(
      onTap: () => widget.onCategory('Lehengas'),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [deepWine, wine, crimson],
          ),
          border: Border.all(color: gold, width: 1.2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bridal Collection', style: script(26)),
                  const SizedBox(height: 2),
                  Text(
                    'Royal Silk & Zari',
                    style: serif(19, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Explore →',
                      style: TextStyle(
                        color: deepWine,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                'assets/images/p1.png',
                width: 92,
                height: 112,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryRow() {
    final items = categoryItems;
    if (items.isEmpty) return const SizedBox.shrink();

    Widget buildCatTile(CategoryItem cat) => Bouncy(
      onTap: () => widget.onCategory(cat.name),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cream,
              border: Border.all(color: gold, width: 1.6),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x226B0A1E),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: cat.image.isNotEmpty
                  ? productImage(
                      cat.image,
                      fit: BoxFit.cover,
                      width: 60,
                      height: 60,
                    )
                  : Center(
                      child: Text(
                        cat.name.isNotEmpty ? cat.name[0].toUpperCase() : 'J',
                        style: serif(22, color: wine),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            cat.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF3A1A1A),
              height: 1.15,
            ),
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 4),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: 0.55)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x146B0A1E),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: items.length <= 5
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final cat in items) Expanded(child: buildCatTile(cat)),
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final cat in items)
                    SizedBox(width: 78, child: buildCatTile(cat)),
                ],
              ),
            ),
    );
  }
}

/// Small garment silhouettes in the order of [categories].
class GarmentPainter extends CustomPainter {
  GarmentPainter(this.type);

  final int type;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final fill = Paint()..color = wine;
    final line = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    Path poly(List<double> v) {
      final path = Path()..moveTo(v[0], v[1]);
      for (var i = 2; i < v.length; i += 2) {
        path.lineTo(v[i], v[i + 1]);
      }
      return path..close();
    }

    switch (type) {
      case 0: // saree
        canvas.drawPath(
          poly([38, 18, 62, 18, 66, 44, 78, 84, 22, 84, 34, 44]),
          fill,
        );
        canvas.drawLine(const Offset(62, 20), const Offset(28, 74), line);
      case 1: // kurti
        canvas.drawPath(
          poly([
            38,
            18,
            62,
            18,
            78,
            30,
            74,
            52,
            63,
            44,
            74,
            82,
            26,
            82,
            37,
            44,
            26,
            52,
            22,
            30,
          ]),
          fill,
        );
        canvas.drawLine(const Offset(50, 22), const Offset(50, 46), line);
      case 2: // suit
        canvas.drawPath(
          poly([
            36,
            18,
            64,
            18,
            76,
            28,
            78,
            66,
            66,
            66,
            68,
            84,
            32,
            84,
            34,
            66,
            22,
            66,
            24,
            28,
          ]),
          fill,
        );
        canvas.drawLine(const Offset(50, 22), const Offset(50, 82), line);
      case 3: // lehenga
        canvas.drawPath(
          poly([40, 16, 44, 16, 50, 24, 56, 16, 60, 16, 60, 42, 40, 42]),
          fill,
        );
        canvas.drawPath(poly([40, 45, 60, 45, 82, 84, 18, 84]), fill);
        canvas.drawLine(const Offset(24, 76), const Offset(76, 76), line);
      default: // shirt
        canvas.drawPath(
          poly([
            36,
            18,
            64,
            18,
            80,
            30,
            84,
            72,
            70,
            74,
            68,
            46,
            68,
            82,
            32,
            82,
            32,
            46,
            30,
            74,
            16,
            72,
            20,
            30,
          ]),
          fill,
        );
        canvas.drawPath(poly([40, 18, 50, 30, 60, 18]), line);
        canvas.drawLine(const Offset(50, 30), const Offset(50, 80), line);
    }
  }

  @override
  bool shouldRepaint(GarmentPainter old) => old.type != type;
}

class BannerSlider extends StatefulWidget {
  const BannerSlider({super.key, this.onShopNow});

  final VoidCallback? onShopNow;

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  static const _slides = [
    ('Trendy Fashion', 'For Every You'),
    ('Festive Silks', 'Shine Bright'),
    ('Wedding Edit', 'Made to Dazzle'),
  ];

  final _page = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_page.hasClients) return;
      _page.animateToPage(
        (_index + 1) % _slides.length,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 196,
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold),
        color: wine,
      ),
      child: Stack(
        children: [
          PageView.builder(
            controller: _page,
            onPageChanged: (i) => setState(() => _index = i),
            itemCount: _slides.length,
            itemBuilder: (_, i) => Stack(
              fit: StackFit.expand,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => const LinearGradient(
                      colors: [Colors.transparent, Colors.black],
                      stops: [0, .35],
                    ).createShader(r),
                    child: Image.asset(
                      'assets/images/hero.png',
                      height: 196,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Reveal(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _slides[i].$1,
                            style: serif(23, color: Colors.white),
                          ),
                          Text(_slides[i].$2, style: script(26)),
                          const SizedBox(height: 14),
                          Bouncy(
                            onTap: widget.onShopNow ?? () {},
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: gold),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Shop Now →',
                                style: TextStyle(color: lightGold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.local_shipping_outlined, 'Free\nDelivery'),
      (Icons.replay_rounded, 'Easy\nReturns'),
      (Icons.payments_outlined, 'COD\nAvailable'),
      (Icons.verified_outlined, 'Authentic\nQuality'),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gold.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Column(
                children: [
                  Icon(item.$1, color: wine, size: 24),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: wine,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class OfferBanner extends StatefulWidget {
  const OfferBanner({super.key});

  @override
  State<OfferBanner> createState() => _OfferBannerState();
}

class _OfferBannerState extends State<OfferBanner>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Shine(
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 4, 10, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(colors: [wine, deepWine]),
          border: Border.all(color: gold),
        ),
        child: Row(
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (_, child) => Transform.rotate(
                angle: sin(_c.value * 2 * pi) * .08,
                child: child,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset('assets/images/gift.png', width: 90),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Flat', style: serif(18, color: Colors.white)),
                    Text('50% OFF', style: serif(34, color: gold, weight: 800)),
                    Text(
                      'On Your First Order',
                      style: serif(15, color: lightGold, weight: 500),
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
}
