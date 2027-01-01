import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/product_card.dart';
import '../widgets/product_image.dart';
import 'cart_screen.dart';
import 'checkout_screen.dart';

class ProductPage extends StatefulWidget {
  const ProductPage(this.product, {super.key, required this.tag});

  final Product product;
  final String tag;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  final _imageKey = GlobalKey();
  final _cartIconKey = GlobalKey();
  String _size = 'Free Size';
  int _variantIndex = -1;
  bool _cartBounce = false;
  bool _isFlying = false;

  @override
  void initState() {
    super.initState();
    final idx = widget.product.variants.indexWhere(
      (v) => v.image == widget.product.image,
    );
    _variantIndex = idx;
  }

  String _activeImage(Product p) {
    if (_variantIndex >= 0 && _variantIndex < p.variants.length) {
      return p.variants[_variantIndex].image;
    }
    return p.image;
  }

  String _activeColor(Product p) {
    if (_variantIndex >= 0 && _variantIndex < p.variants.length) {
      return p.variants[_variantIndex].name;
    }
    return p.variants.isNotEmpty ? p.variants.first.name : 'Standard';
  }

  void _onAddToCart(Product p) {
    if (_isFlying) return;
    setState(() => _isFlying = true);
    final chosenImage = _activeImage(p);
    final chosenColor = _activeColor(p);
    flyToCart(
      context: context,
      fromKey: _imageKey,
      toKey: _cartIconKey,
      imageAsset: chosenImage,
      onArrive: () {
        if (!mounted) return;
        HapticFeedback.lightImpact();
        store.changeQty(p, 1, size: _size, color: chosenColor);
        setState(() {
          _isFlying = false;
          _cartBounce = true;
        });
        Future.delayed(const Duration(milliseconds: 280), () {
          if (mounted) setState(() => _cartBounce = false);
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: wine,
              duration: const Duration(seconds: 3),
              content: Text(
                '${p.name} ($chosenColor, $_size) added to cart',
              ),
              action: SnackBarAction(
                label: 'VIEW CART',
                textColor: lightGold,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CartScreen()),
                ),
              ),
            ),
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final related = products.where((e) => e.id != p.id).take(4).toList();
    final sizes = p.category == 'Sarees'
        ? const ['Free Size']
        : const ['S', 'M', 'L', 'XL'];
    if (!sizes.contains(_size)) _size = sizes.first;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text(p.category, style: serif(20, color: lightGold)),
        actions: [
          ListenableBuilder(
            listenable: store,
            builder: (_, _) => AnimatedScale(
              scale: _cartBounce ? 1.32 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: IconButton(
                key: _cartIconKey,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CartScreen()),
                ),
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
                    color: lightGold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final inCart = store.hasCartVariant(
            p,
            size: _size,
            color: _activeColor(p),
          );
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8F0),
              border: Border(
                top: BorderSide(color: gold.withValues(alpha: 0.5)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: wine,
                        side: const BorderSide(color: wine, width: 1.4),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: () {
                        if (inCart) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CartScreen(),
                            ),
                          );
                        } else {
                          _onAddToCart(p);
                        }
                      },
                      icon: Icon(
                        inCart
                            ? Icons.shopping_cart_checkout_rounded
                            : Icons.shopping_bag_outlined,
                        size: 19,
                      ),
                      label: Text(
                        inCart ? 'Go to Cart' : 'Add to Cart',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Shine(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: wine,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () {
                          if (!inCart) {
                            store.changeQty(
                              p,
                              1,
                              size: _size,
                              color: _activeColor(p),
                            );
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CheckoutScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Buy Now • ₹${p.price}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            key: _imageKey,
            height: MediaQuery.sizeOf(context).height * .46,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: widget.tag,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: productImage(
                        _activeImage(p),
                        key: ValueKey(_activeImage(p)),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                  ),
                ),
                Positioned(top: 12, right: 12, child: Heart(p)),
                Positioned(
                  bottom: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, color: gold, size: 16),
                        SizedBox(width: 4),
                        Text(
                          '4.6',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Reveal(delay: 80, child: Text(p.name, style: serif(24))),
          const SizedBox(height: 6),
          Reveal(
            delay: 140,
            child: Row(
              children: [
                Text(
                  '₹${p.price}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: wine,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '₹${p.mrp}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Colors.grey,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5262F),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${p.off}% OFF',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (p.variants.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Color: ${_activeColor(p)}', style: serif(17)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                for (var i = 0; i < p.variants.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => _variantIndex = i),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _variantIndex == i
                              ? gold
                              : Colors.transparent,
                          width: 2.2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: p.variants[i].color,
                        child: _variantIndex == i
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text('Select Size', style: serif(17)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in sizes)
                ChoiceChip(
                  label: Text(s),
                  selected: _size == s,
                  selectedColor: gold.withValues(alpha: 0.45),
                  onSelected: (_) => setState(() => _size = s),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8F0),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: gold.withValues(alpha: 0.5)),
            ),
            child: const Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.local_shipping_outlined, color: wine, size: 20),
                    SizedBox(width: 10),
                    Text('Free delivery on orders above ₹999'),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.replay_rounded, color: wine, size: 20),
                    SizedBox(width: 10),
                    Text('Easy 7-day return & exchange'),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.payments_outlined, color: wine, size: 20),
                    SizedBox(width: 10),
                    Text('Cash on Delivery available'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('You May Also Like', style: serif(19)),
          const SizedBox(height: 10),
          SizedBox(
            height: 220,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: related.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => SizedBox(
                width: 132,
                child: ProductCard(
                  related[i],
                  tag: 'rel-${p.id}-${related[i].id}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
