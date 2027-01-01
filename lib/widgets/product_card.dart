import 'package:flutter/material.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../screens/product_screen.dart';
import 'product_image.dart';

void addToBag(BuildContext context, Product p) {
  store.changeQty(p, 1);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: wine,
        duration: const Duration(seconds: 1),
        content: Text('${p.name} added to cart'),
      ),
    );
}

class Heart extends StatelessWidget {
  const Heart(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (_, __) {
        final on = store.wishlist.contains(product.id);
        return Bouncy(
          onTap: () => store.toggleWish(product),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white70,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (c, a) => ScaleTransition(
                scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                child: c,
              ),
              child: Icon(
                on ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(on),
                size: 19,
                color: on ? crimson : wine,
              ),
            ),
          ),
        );
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key, required this.tag});

  final Product product;

  /// Unique per screen, so the Hero animation never clashes between tabs.
  final String tag;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Bouncy(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => ProductPage(p, tag: tag))),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8F0),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A6B0A1E),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: tag,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: productImage(p.image, fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(top: 6, right: 6, child: Heart(p)),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text(
              p.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF3A1A1A),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  Text(
                    '₹${p.price}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '₹${p.mrp}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE5262F),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                '${p.off}% OFF',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
