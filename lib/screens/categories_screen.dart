import 'package:flutter/material.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../widgets/product_card.dart';
import '../widgets/skeleton.dart';

enum _SortOption { popular, priceLow, priceHigh, discount }

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({
    super.key,
    required this.selected,
    required this.onSelect,
    this.minPrice,
    this.maxPrice,
    this.onClearPrice,
  });

  final String? selected;
  final ValueChanged<String?> onSelect;
  final int? minPrice;
  final int? maxPrice;
  final VoidCallback? onClearPrice;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  _SortOption _sort = _SortOption.popular;

  List<Product> _filtered() {
    final items = products
        .where(
          (p) =>
              (widget.selected == null || p.category == widget.selected) &&
              (widget.minPrice == null || p.price >= widget.minPrice!) &&
              (widget.maxPrice == null || p.price <= widget.maxPrice!),
        )
        .toList();
    switch (_sort) {
      case _SortOption.priceLow:
        items.sort((a, b) => a.price.compareTo(b.price));
      case _SortOption.priceHigh:
        items.sort((a, b) => b.price.compareTo(a.price));
      case _SortOption.discount:
        items.sort((a, b) => b.off.compareTo(a.off));
      case _SortOption.popular:
        break;
    }
    return items;
  }

  void _openSortSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Sort By', style: serif(20)),
            ),
            for (final (opt, label) in const [
              (_SortOption.popular, 'Popular'),
              (_SortOption.priceLow, 'Price: Low to High'),
              (_SortOption.priceHigh, 'Price: High to Low'),
              (_SortOption.discount, 'Highest Discount'),
            ])
              ListTile(
                title: Text(label),
                trailing: _sort == opt
                    ? const Icon(Icons.check_circle, color: wine)
                    : null,
                onTap: () {
                  setState(() => _sort = opt);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        title: Text('Categories', style: serif(22, color: lightGold)),
        actions: [
          IconButton(
            onPressed: _openSortSheet,
            icon: const Icon(Icons.sort_rounded, color: lightGold),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final items = _filtered();
          return Column(
            children: [
              SizedBox(
                height: 60,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(10),
                  children: [
                    if (widget.minPrice != null || widget.maxPrice != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InputChip(
                          label: Text(
                            widget.maxPrice != null
                                ? 'Under ₹${widget.maxPrice}'
                                : '₹${widget.minPrice}+',
                          ),
                          selected: true,
                          selectedColor: wine.withValues(alpha: 0.16),
                          onDeleted: widget.onClearPrice,
                        ),
                      ),
                    for (final c in <String?>[null, ...categories])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c ?? 'All'),
                          selected: c == widget.selected,
                          selectedColor: gold.withValues(alpha: 0.4),
                          onSelected: (_) => widget.onSelect(c),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: store.isLoading && items.isEmpty
                    ? const CategoryGridSkeleton()
                    : items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                store.syncError != null
                                    ? Icons.wifi_off_rounded
                                    : Icons.inventory_2_outlined,
                                size: 48,
                                color: wine.withValues(alpha: 0.45),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                store.syncError ?? 'No products found',
                                textAlign: TextAlign.center,
                              ),
                              if (store.syncError != null) ...[
                                const SizedBox(height: 14),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: wine,
                                  ),
                                  onPressed: store.syncFromBackend,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Retry'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: wine,
                        onRefresh: store.syncFromBackend,
                        child: GridView.builder(
                          padding: const EdgeInsets.all(14),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 0.66,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: items.length,
                          itemBuilder: (_, i) => Reveal(
                            delay: i * 80,
                            child: ProductCard(
                              items[i],
                              tag: 'cat-${items[i].id}',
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
