import 'package:flutter/material.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/product_card.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key, this.onBrowse});

  final VoidCallback? onBrowse;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('Wishlist', style: serif(22, color: lightGold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final items = products
              .where((p) => store.wishlist.contains(p.id))
              .toList();
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 64,
                      color: wine.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 12),
                    Text('Your wishlist is empty', style: serif(20)),
                    if (onBrowse != null) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: wine),
                        onPressed: onBrowse,
                        child: const Text('Browse Products'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.66,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: items.length,
            itemBuilder: (_, i) => Reveal(
              delay: i * 80,
              child: ProductCard(items[i], tag: 'wish-${items[i].id}'),
            ),
          );
        },
      ),
    );
  }
}
