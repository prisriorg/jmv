import 'package:flutter/material.dart';

import 'api_service.dart';

Color _parseHex(String hex) {
  final clean = hex.replaceFirst('#', '');
  final value = int.tryParse(clean, radix: 16) ?? 0x6B0A1E;
  return Color(clean.length == 6 ? 0xFF000000 | value : value);
}

class ProductVariant {
  const ProductVariant(this.name, this.color, this.image);

  factory ProductVariant.fromJson(Map<String, dynamic> j) => ProductVariant(
    j['name'] as String? ?? '',
    _parseHex(j['color_hex'] as String? ?? '#6B0A1E'),
    j['image'] as String? ?? 'assets/images/p1.png',
  );

  final String name;
  final Color color;
  final String image;
}

class Product {
  const Product(
    this.id,
    this.name,
    this.category,
    this.image,
    this.price,
    this.mrp, {
    this.variants = const [],
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    j['id'] as String,
    j['name'] as String,
    j['category'] as String,
    j['image'] as String,
    (j['price'] as num).toInt(),
    (j['mrp'] as num).toInt(),
    variants: ((j['variants'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ProductVariant.fromJson)
        .toList(),
  );

  final String id, name, category, image;
  final int price, mrp;
  final List<ProductVariant> variants;

  int get off => ((mrp - price) * 100 / mrp).round();
}

const _sareeVariants = [
  ProductVariant('Maroon', Color(0xFF6B0A1E), 'assets/images/p1.png'),
  ProductVariant('Crimson', Color(0xFFB30D36), 'assets/images/cat_saree.jpg'),
  ProductVariant('Emerald', Color(0xFF0E6245), 'assets/images/p3.png'),
];

const _kurtiVariants = [
  ProductVariant('Teal', Color(0xFF0F6D78), 'assets/images/p4_teal_kurti.jpg'),
  ProductVariant('Wine', Color(0xFF6B0A1E), 'assets/images/cat_kurti.jpg'),
  ProductVariant('Plum', Color(0xFF5D1D4E), 'assets/images/p2.png'),
];

const _suitVariants = [
  ProductVariant('Champagne', Color(0xFFE7B8A8), 'assets/images/p5_organza_suit.jpg'),
  ProductVariant('Burgundy', Color(0xFF6F0C24), 'assets/images/cat_suit.jpg'),
  ProductVariant('Royal Purple', Color(0xFF5C1E5A), 'assets/images/p2.png'),
];

const _lehengaVariants = [
  ProductVariant('Dusty Rose', Color(0xFFB85C6F), 'assets/images/cat_lehenga.jpg'),
  ProductVariant('Emerald', Color(0xFF0E6245), 'assets/images/p7_emerald_lehenga.jpg'),
  ProductVariant('Crimson', Color(0xFF8C0E2A), 'assets/images/p1.png'),
];

const _menVariants = [
  ProductVariant('Royal Maroon', Color(0xFF6B0A1E), 'assets/images/cat_men.jpg'),
  ProductVariant('Navy Blue', Color(0xFF1A2B52), 'assets/images/p6_navy_sherwani.jpg'),
];

// Demo catalog (30 products with color variants across all categories).
List<Product> products = [
  // Sarees (6)
  Product('1', 'Maroon Zari Silk Saree', 'Sarees', 'assets/images/p1.png', 1499, 2499, variants: _sareeVariants),
  Product('2', 'Crimson Gold Bridal Saree', 'Sarees', 'assets/images/cat_saree.jpg', 2199, 3699, variants: _sareeVariants),
  Product('3', 'Emerald Banarasi Saree', 'Sarees', 'assets/images/p3.png', 1299, 1999, variants: _sareeVariants),
  Product('4', 'Royal Kanjivaram Silk Saree', 'Sarees', 'assets/images/cat_saree.jpg', 2799, 4499, variants: _sareeVariants),
  Product('5', 'Festive Velvet Border Saree', 'Sarees', 'assets/images/p1.png', 1699, 2799, variants: _sareeVariants),
  Product('6', 'Handloom Zari Tissue Saree', 'Sarees', 'assets/images/p3.png', 1899, 3199, variants: _sareeVariants),

  // Kurtis (6)
  Product('7', 'Teal Georgette Anarkali Kurti', 'Kurtis', 'assets/images/p4_teal_kurti.jpg', 1199, 1999, variants: _kurtiVariants),
  Product('8', 'Wine Embroidered Kurti', 'Kurtis', 'assets/images/cat_kurti.jpg', 899, 1599, variants: _kurtiVariants),
  Product('9', 'Festive Zari Work Kurti', 'Kurtis', 'assets/images/p2.png', 949, 1699, variants: _kurtiVariants),
  Product('10', 'Flared Mirror Work Kurti', 'Kurtis', 'assets/images/p4_teal_kurti.jpg', 1299, 2199, variants: _kurtiVariants),
  Product('11', 'Daily Cotton Chikankari Kurti', 'Kurtis', 'assets/images/cat_kurti.jpg', 699, 1299, variants: _kurtiVariants),
  Product('12', 'Partywear Sequined Kurti', 'Kurtis', 'assets/images/p2.png', 1099, 1899, variants: _kurtiVariants),

  // Suits (6)
  Product('13', 'Champagne Organza Suit Set', 'Suits', 'assets/images/p5_organza_suit.jpg', 1899, 3199, variants: _suitVariants),
  Product('14', 'Royal Burgundy Salwar Suit', 'Suits', 'assets/images/cat_suit.jpg', 1699, 2799, variants: _suitVariants),
  Product('15', 'Royal Purple Suit Set', 'Suits', 'assets/images/p2.png', 1799, 2999, variants: _suitVariants),
  Product('16', 'Floral Dupatta Patiala Suit', 'Suits', 'assets/images/p5_organza_suit.jpg', 1499, 2599, variants: _suitVariants),
  Product('17', 'Velvet Zari Palazzo Suit', 'Suits', 'assets/images/cat_suit.jpg', 2299, 3799, variants: _suitVariants),
  Product('18', 'Festive Straight Cut Suit', 'Suits', 'assets/images/p2.png', 1599, 2699, variants: _suitVariants),

  // Lehengas (6)
  Product('19', 'Dusty Rose Bridal Lehenga', 'Lehengas', 'assets/images/cat_lehenga.jpg', 3999, 6999, variants: _lehengaVariants),
  Product('20', 'Bridal Crimson Silk Lehenga', 'Lehengas', 'assets/images/p1.png', 3499, 5999, variants: _lehengaVariants),
  Product('21', 'Emerald Velvet Bridal Lehenga', 'Lehengas', 'assets/images/p7_emerald_lehenga.jpg', 4299, 7499, variants: _lehengaVariants),
  Product('22', 'Heavy Zardozi Wedding Lehenga', 'Lehengas', 'assets/images/cat_lehenga.jpg', 5499, 8999, variants: _lehengaVariants),
  Product('23', 'Reception Sequin Lehenga', 'Lehengas', 'assets/images/p7_emerald_lehenga.jpg', 3799, 6499, variants: _lehengaVariants),
  Product('24', 'Sangeet Designer Lehenga', 'Lehengas', 'assets/images/p1.png', 2999, 5199, variants: _lehengaVariants),

  // Men's Wear (6)
  Product('25', 'Royal Maroon Silk Kurta', "Men's Wear", 'assets/images/cat_men.jpg', 1499, 2499, variants: _menVariants),
  Product('26', 'Classic Navy Kurta Pajama', "Men's Wear", 'assets/images/p6_navy_sherwani.jpg', 1399, 2299, variants: _menVariants),
  Product('27', 'Wedding Embroidered Sherwani', "Men's Wear", 'assets/images/p6_navy_sherwani.jpg', 2999, 4999, variants: _menVariants),
  Product('28', 'Festive Brocade Nehru Jacket', "Men's Wear", 'assets/images/cat_men.jpg', 1799, 2999, variants: _menVariants),
  Product('29', 'Pathani Silk Kurta Set', "Men's Wear", 'assets/images/cat_men.jpg', 1299, 2199, variants: _menVariants),
  Product('30', 'Groom Velvet Sherwani Set', "Men's Wear", 'assets/images/p6_navy_sherwani.jpg', 4499, 7499, variants: _menVariants),
];

class CategoryItem {
  const CategoryItem({
    required this.name,
    required this.image,
    this.sortOrder = 0,
    this.productCount = 0,
  });

  factory CategoryItem.fromJson(Map<String, dynamic> j) => CategoryItem(
    name: j['name'] as String? ?? '',
    image: j['image'] as String? ?? '',
    sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
    productCount: (j['product_count'] as num?)?.toInt() ?? 0,
  );

  final String name;
  final String image;
  final int sortOrder;
  final int productCount;
}

List<String> categories = [
  'Sarees',
  'Kurtis',
  'Suits',
  'Lehengas',
  "Men's Wear",
];

List<CategoryItem> categoryItems = const [
  CategoryItem(name: 'Sarees', image: 'assets/images/cat_saree.jpg', sortOrder: 0),
  CategoryItem(name: 'Kurtis', image: 'assets/images/cat_kurti.jpg', sortOrder: 1),
  CategoryItem(name: 'Suits', image: 'assets/images/cat_suit.jpg', sortOrder: 2),
  CategoryItem(name: 'Lehengas', image: 'assets/images/cat_lehenga.jpg', sortOrder: 3),
  CategoryItem(name: "Men's Wear", image: 'assets/images/cat_men.jpg', sortOrder: 4),
];

class Address {
  const Address({
    required this.id,
    required this.name,
    required this.phone,
    required this.line,
    required this.city,
    required this.pincode,
    this.isDefault = false,
  });

  final String id, name, phone, line, city, pincode;
  final bool isDefault;

  Address copyWith({bool? isDefault}) => Address(
    id: id,
    name: name,
    phone: phone,
    line: line,
    city: city,
    pincode: pincode,
    isDefault: isDefault ?? this.isDefault,
  );
}

class OrderItem {
  const OrderItem({
    required this.product,
    required this.qty,
    required this.size,
  });

  final Product product;
  final int qty;
  final String size;
}

class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.dateLabel,
    required this.items,
    required this.itemCount,
    required this.subtotal,
    required this.discount,
    required this.deliveryFee,
    required this.total,
    required this.paymentMethod,
    required this.addressSummary,
    this.status = 'Confirmed',
    this.stepIndex = 0,
  });

  final String id, dateLabel, paymentMethod, addressSummary, status;
  final List<OrderItem> items;
  final int itemCount, subtotal, discount, deliveryFee, total, stepIndex;

  OrderRecord copyWith({String? status, int? stepIndex}) => OrderRecord(
    id: id,
    dateLabel: dateLabel,
    items: items,
    itemCount: itemCount,
    subtotal: subtotal,
    discount: discount,
    deliveryFee: deliveryFee,
    total: total,
    paymentMethod: paymentMethod,
    addressSummary: addressSummary,
    status: status ?? this.status,
    stepIndex: stepIndex ?? this.stepIndex,
  );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    this.isRead = false,
  });

  final String id, title, body, time;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    title: title,
    body: body,
    time: time,
    isRead: isRead ?? this.isRead,
  );
}

class Store extends ChangeNotifier {
  final Set<String> wishlist = {};
  final Map<String, int> cart = {};
  final Map<String, String> cartSizes = {};
  final Map<String, String> cartColors = {};
  String? appliedCoupon;
  String? loggedInPhone;

  bool get isLoggedIn => loggedInPhone != null;
  bool isSynced = false;
  bool isLoading = false;

  /// Fetches live categories, catalog (R2 WebP URLs), addresses, orders,
  /// notifications, and active coupons from the Rust backend.
  Future<void> syncFromBackend() async {
    isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getList('/products'),
        ApiService.getList('/addresses'),
        ApiService.getList('/orders'),
        ApiService.getList('/notifications'),
        ApiService.getList('/coupons'),
        ApiService.getList('/categories/details').catchError(
          (_) => <Map<String, dynamic>>[],
        ),
      ]);

      final liveProducts = results[0].map(Product.fromJson).toList();
      if (liveProducts.isNotEmpty) {
        products = liveProducts;
      }

      final liveCats = results[5]
          .map(CategoryItem.fromJson)
          .where((c) => c.name.isNotEmpty)
          .toList();
      if (liveCats.isNotEmpty) {
        categoryItems = liveCats;
        categories = liveCats.map((c) => c.name).toList();
      }

      final liveCoupons = <String, int>{};
      for (final c in results[4]) {
        if (c['is_active'] == true) {
          liveCoupons[(c['code'] as String).toUpperCase()] =
              (c['discount_pct'] as num).toInt();
        }
      }
      if (liveCoupons.isNotEmpty) {
        _coupons = liveCoupons;
      }

      addresses
        ..clear()
        ..addAll(
          results[1].map(
            (j) => Address(
              id: j['id'] as String,
              name: j['name'] as String,
              phone: j['phone'] as String,
              line: j['line'] as String,
              city: j['city'] as String,
              pincode: j['pincode'] as String,
              isDefault: j['is_default'] as bool? ?? false,
            ),
          ),
        );

      orders
        ..clear()
        ..addAll(
          results[2].map((j) {
            final items = ((j['items'] as List<dynamic>?) ?? const [])
                .cast<Map<String, dynamic>>()
                .map(
                  (it) => OrderItem(
                    product: Product(
                      it['product_id'] as String,
                      it['name'] as String,
                      '',
                      it['image'] as String,
                      (it['price'] as num).toInt(),
                      (it['price'] as num).toInt(),
                    ),
                    qty: (it['qty'] as num).toInt(),
                    size: it['size'] as String? ?? 'Free Size',
                  ),
                )
                .toList();
            return OrderRecord(
              id: j['id'] as String,
              dateLabel: j['date_label'] as String? ?? 'Today',
              items: items,
              itemCount: (j['item_count'] as num).toInt(),
              subtotal: (j['subtotal'] as num).toInt(),
              discount: (j['discount'] as num).toInt(),
              deliveryFee: (j['delivery_fee'] as num).toInt(),
              total: (j['total'] as num).toInt(),
              paymentMethod: j['payment_method'] as String? ?? '',
              addressSummary: j['address_summary'] as String? ?? '',
              status: j['status'] as String? ?? 'Confirmed',
              stepIndex: (j['step_index'] as num?)?.toInt() ?? 0,
            );
          }),
        );

      notifications
        ..clear()
        ..addAll(
          results[3].map(
            (j) => AppNotification(
              id: j['id'] as String,
              title: j['title'] as String,
              body: j['body'] as String,
              time: j['time'] as String,
              isRead: j['is_read'] as bool? ?? false,
            ),
          ),
        );

      isSynced = true;
    } catch (_) {
      // Keep bundled fallback data silently when offline.
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void loginWithPhone(String digits) {
    loggedInPhone = '+91 $digits';
    notifyListeners();
  }

  void logout() {
    loggedInPhone = null;
    notifyListeners();
  }

  /// Play Store compliance: clears user account and local profile state.
  void deleteAccount() {
    loggedInPhone = null;
    wishlist.clear();
    cart.clear();
    cartSizes.clear();
    cartColors.clear();
    appliedCoupon = null;
    notifyListeners();
  }

  final List<Address> addresses = [];

  final List<OrderRecord> orders = [];

  final List<AppNotification> notifications = [
    const AppNotification(
      id: 'n1',
      title: 'Flat 50% OFF Live',
      body: 'Use code JMV10 at checkout for an extra 10% off your order.',
      time: '2h ago',
    ),
    const AppNotification(
      id: 'n2',
      title: 'New Festive Arrivals',
      body: 'Explore the latest Royal Silk & Zari saree collection.',
      time: '1d ago',
    ),
  ];

  Map<String, int> _coupons = {'JMV10': 10};

  int get cartCount => cart.values.fold(0, (a, b) => a + b);

  int get subtotal =>
      products.fold(0, (sum, p) => sum + p.price * (cart[p.id] ?? 0));

  int get discountAmount {
    final pct = appliedCoupon != null ? (_coupons[appliedCoupon] ?? 0) : 0;
    return pct > 0 ? (subtotal * pct / 100).round() : 0;
  }

  int get deliveryFee => subtotal == 0 || subtotal >= 999 ? 0 : 79;

  int get total => (subtotal - discountAmount + deliveryFee).clamp(0, 9999999);

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  Address? get defaultAddress {
    if (addresses.isEmpty) return null;
    return addresses.firstWhere(
      (a) => a.isDefault,
      orElse: () => addresses.first,
    );
  }

  void toggleWish(Product p) {
    if (!wishlist.remove(p.id)) wishlist.add(p.id);
    notifyListeners();
  }

  String sizeOf(Product p) =>
      cartSizes[p.id] ?? (p.category == 'Sarees' ? 'Free Size' : 'M');

  String colorOf(Product p) =>
      cartColors[p.id] ??
      (p.variants.isNotEmpty ? p.variants.first.name : 'Standard');

  void changeQty(Product p, int delta, {String? size, String? color}) {
    if (size != null) cartSizes[p.id] = size;
    if (color != null) cartColors[p.id] = color;
    final qty = (cart[p.id] ?? 0) + delta;
    if (qty <= 0) {
      cart.remove(p.id);
      cartSizes.remove(p.id);
      cartColors.remove(p.id);
    } else {
      cart[p.id] = qty;
      cartSizes.putIfAbsent(
        p.id,
        () => p.category == 'Sarees' ? 'Free Size' : 'M',
      );
      if (p.variants.isNotEmpty) {
        cartColors.putIfAbsent(p.id, () => p.variants.first.name);
      }
    }
    if (cart.isEmpty) appliedCoupon = null;
    notifyListeners();
  }

  void removeFromCart(Product p) {
    cart.remove(p.id);
    cartSizes.remove(p.id);
    cartColors.remove(p.id);
    if (cart.isEmpty) appliedCoupon = null;
    notifyListeners();
  }

  bool applyCoupon(String code) {
    final normalized = code.trim().toUpperCase();
    if (_coupons.containsKey(normalized)) {
      appliedCoupon = normalized;
      notifyListeners();
      return true;
    }
    return false;
  }

  void clearCoupon() {
    appliedCoupon = null;
    notifyListeners();
  }

  void addAddress(Address address) {
    if (address.isDefault || addresses.isEmpty) {
      for (var i = 0; i < addresses.length; i++) {
        addresses[i] = addresses[i].copyWith(isDefault: false);
      }
    }
    addresses.add(
      address.copyWith(isDefault: address.isDefault || addresses.isEmpty),
    );
    notifyListeners();
    ApiService.post('/addresses', {
      'name': address.name,
      'phone': address.phone,
      'line': address.line,
      'city': address.city,
      'pincode': address.pincode,
      'is_default': address.isDefault,
    }).catchError((_) => const <String, dynamic>{});
  }

  void setDefaultAddress(String id) {
    for (var i = 0; i < addresses.length; i++) {
      addresses[i] = addresses[i].copyWith(isDefault: addresses[i].id == id);
    }
    notifyListeners();
    ApiService.put('/addresses/$id/default').catchError((_) {});
  }

  void removeAddress(String id) {
    addresses.removeWhere((a) => a.id == id);
    if (addresses.isNotEmpty && !addresses.any((a) => a.isDefault)) {
      addresses[0] = addresses[0].copyWith(isDefault: true);
    }
    notifyListeners();
    ApiService.delete('/addresses/$id').catchError((_) {});
  }

  OrderRecord placeOrder({
    required String paymentMethod,
    required String addressSummary,
  }) {
    final orderedItems = products
        .where((p) => cart.containsKey(p.id))
        .map(
          (p) => OrderItem(
            product: p,
            qty: cart[p.id]!,
            size: sizeOf(p),
          ),
        )
        .toList();

    final order = OrderRecord(
      id: 'JMV${1001 + orders.length}',
      dateLabel: 'Today',
      items: orderedItems,
      itemCount: cartCount,
      subtotal: subtotal,
      discount: discountAmount,
      deliveryFee: deliveryFee,
      total: total,
      paymentMethod: paymentMethod,
      addressSummary: addressSummary,
      status: 'Confirmed',
      stepIndex: 0,
    );
    final reqItems = orderedItems
        .map(
          (it) => {
            'product_id': it.product.id,
            'qty': it.qty,
            'size': it.size,
            'color': colorOf(it.product),
          },
        )
        .toList();
    final coupon = appliedCoupon;

    orders.insert(0, order);
    notifications.insert(
      0,
      AppNotification(
        id: 'n-order-${order.id}',
        title: 'Order Confirmed (${order.id})',
        body: '${order.itemCount} item(s) • ₹${order.total} via $paymentMethod.',
        time: 'Just now',
      ),
    );
    cart.clear();
    cartSizes.clear();
    cartColors.clear();
    appliedCoupon = null;
    notifyListeners();

    ApiService.post('/orders', {
      'items': reqItems,
      'payment_method': paymentMethod,
      'address_summary': addressSummary,
      if (coupon != null) 'coupon_code': coupon,
    }).catchError((_) => const <String, dynamic>{});

    return order;
  }

  void cancelOrder(String id) {
    final idx = orders.indexWhere((o) => o.id == id);
    if (idx == -1) return;
    orders[idx] = orders[idx].copyWith(status: 'Cancelled', stepIndex: -1);
    notifications.insert(
      0,
      AppNotification(
        id: 'n-cancel-$id-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order Cancelled ($id)',
        body: 'Your order $id has been cancelled.',
        time: 'Just now',
      ),
    );
    notifyListeners();
    ApiService.post('/orders/$id/cancel', const {})
        .catchError((_) => const <String, dynamic>{});
  }

  void reorder(OrderRecord order) {
    for (final item in order.items) {
      changeQty(item.product, item.qty, size: item.size);
    }
  }

  void markAllNotificationsRead() {
    for (var i = 0; i < notifications.length; i++) {
      notifications[i] = notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
    ApiService.post('/notifications/read-all', const {})
        .catchError((_) => const <String, dynamic>{});
  }
}

final store = Store();
