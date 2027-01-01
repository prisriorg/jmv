import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    this.images = const [],
    this.variants = const [],
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    j['id'] as String,
    j['name'] as String,
    j['category'] as String,
    j['image'] as String,
    (j['price'] as num).toInt(),
    (j['mrp'] as num).toInt(),
    images: ((j['images'] as List<dynamic>?) ?? const [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList(),
    variants: ((j['variants'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(ProductVariant.fromJson)
        .toList(),
  );

  final String id, name, category, image;
  final int price, mrp;
  final List<String> images;
  final List<ProductVariant> variants;

  /// All unique gallery images for this product (main + extra + variants).
  List<String> get galleryImages {
    final seen = <String>{};
    final out = <String>[];
    for (final url in [image, ...images, ...variants.map((v) => v.image)]) {
      if (url.isNotEmpty && seen.add(url)) out.add(url);
    }
    return out;
  }

  int get off => ((mrp - price) * 100 / mrp).round();
}

List<Product> products = [];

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

List<String> categories = [];
List<CategoryItem> categoryItems = [];

class CartLine {
  const CartLine({
    required this.productId,
    required this.size,
    required this.color,
    required this.qty,
  });

  factory CartLine.fromJson(Map<String, dynamic> j) => CartLine(
    productId: j['product_id'] as String? ?? '',
    size: j['size'] as String? ?? 'Free Size',
    color: j['color'] as String? ?? 'Standard',
    qty: (j['qty'] as num?)?.toInt() ?? 1,
  );

  final String productId;
  final String size;
  final String color;
  final int qty;

  String get key => '$productId|$size|$color';

  CartLine copyWith({int? qty}) => CartLine(
    productId: productId,
    size: size,
    color: color,
    qty: qty ?? this.qty,
  );

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'size': size,
    'color': color,
    'qty': qty,
  };
}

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
    this.color = 'Standard',
  });

  final Product product;
  final int qty;
  final String size;
  final String color;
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
    this.gstAmount = 0,
    required this.total,
    required this.paymentMethod,
    required this.addressSummary,
    this.status = 'Confirmed',
    this.stepIndex = 0,
  });

  final String id, dateLabel, paymentMethod, addressSummary, status;
  final List<OrderItem> items;
  final int itemCount, subtotal, discount, deliveryFee, gstAmount, total, stepIndex;

  OrderRecord copyWith({String? status, int? stepIndex}) => OrderRecord(
    id: id,
    dateLabel: dateLabel,
    items: items,
    itemCount: itemCount,
    subtotal: subtotal,
    discount: discount,
    deliveryFee: deliveryFee,
    gstAmount: gstAmount,
    total: total,
    paymentMethod: paymentMethod,
    addressSummary: addressSummary,
    status: status ?? this.status,
    stepIndex: stepIndex ?? this.stepIndex,
  );
}

class StoreSettings {
  const StoreSettings({
    this.deliveryType = 'fixed',
    this.deliveryValue = 79,
    this.freeDeliveryAbove = 999,
    this.gstEnabled = false,
    this.gstType = 'percent',
    this.gstValue = 5,
  });

  factory StoreSettings.fromJson(Map<String, dynamic> j) => StoreSettings(
    deliveryType: j['delivery_type'] as String? ?? 'fixed',
    deliveryValue: (j['delivery_value'] as num?)?.toInt() ?? 79,
    freeDeliveryAbove: (j['free_delivery_above'] as num?)?.toInt() ?? 999,
    gstEnabled: j['gst_enabled'] as bool? ?? false,
    gstType: j['gst_type'] as String? ?? 'percent',
    gstValue: (j['gst_value'] as num?)?.toInt() ?? 5,
  );

  final String deliveryType;
  final int deliveryValue;
  final int freeDeliveryAbove;
  final bool gstEnabled;
  final String gstType;
  final int gstValue;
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
  static const _kOnboarding = 'jmv_seen_onboarding';
  static const _kPhone = 'jmv_logged_in_phone';
  static const _kToken = 'jmv_auth_token';
  static const _kWishlist = 'jmv_wishlist';
  static const _kCart = 'jmv_cart_lines';

  final Set<String> wishlist = {};
  final Map<String, CartLine> cartLines = {};
  final List<Address> addresses = [];
  final List<OrderRecord> orders = [];
  final List<AppNotification> notifications = [];
  Map<String, ({int pct, int minOrder})> _coupons = {};
  StoreSettings settings = const StoreSettings();

  String? appliedCoupon;
  String? loggedInPhone;
  String? authToken;
  bool hasSeenOnboarding = false;

  bool get isLoggedIn => loggedInPhone != null;
  bool isSynced = false;
  bool isLoading = true;
  String? syncError;

  String _defaultSize(Product p) => p.category == 'Sarees' ? 'Free Size' : 'M';
  String _defaultColor(Product p) =>
      p.variants.isNotEmpty ? p.variants.first.name : 'Standard';

  String variantKey(Product p, {String? size, String? color}) =>
      '${p.id}|${size ?? _defaultSize(p)}|${color ?? _defaultColor(p)}';

  bool hasCartVariant(Product p, {required String size, required String color}) =>
      cartLines.containsKey(variantKey(p, size: size, color: color));

  Product? findProduct(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Restores onboarding flag, login phone, wishlist, and cart lines locally.
  Future<void> loadLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      hasSeenOnboarding = prefs.getBool(_kOnboarding) ?? false;
      final savedPhone = prefs.getString(_kPhone);
      loggedInPhone = (savedPhone != null && savedPhone.isNotEmpty)
          ? savedPhone
          : null;
      final savedToken = prefs.getString(_kToken);
      authToken = (savedToken != null && savedToken.isNotEmpty)
          ? savedToken
          : null;
      ApiService.authToken = authToken;
      wishlist
        ..clear()
        ..addAll(prefs.getStringList(_kWishlist) ?? const []);
      cartLines.clear();
      final rawCart = prefs.getString(_kCart);
      if (rawCart != null && rawCart.isNotEmpty) {
        final decoded = jsonDecode(rawCart) as List<dynamic>;
        for (final item in decoded) {
          final line = CartLine.fromJson(item as Map<String, dynamic>);
          if (line.productId.isNotEmpty && line.qty > 0) {
            cartLines[line.key] = line;
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Keep clean empty defaults if storage fails.
    }
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kOnboarding, hasSeenOnboarding);
      if (loggedInPhone != null && loggedInPhone!.isNotEmpty) {
        await prefs.setString(_kPhone, loggedInPhone!);
      } else {
        await prefs.remove(_kPhone);
      }
      if (authToken != null && authToken!.isNotEmpty) {
        await prefs.setString(_kToken, authToken!);
      } else {
        await prefs.remove(_kToken);
      }
      await prefs.setStringList(_kWishlist, wishlist.toList());
      await prefs.setString(
        _kCart,
        jsonEncode(cartLines.values.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void markOnboardingSeen() {
    hasSeenOnboarding = true;
    notifyListeners();
    _persistState();
  }

  /// Fetches live backend data independently so one failing endpoint
  /// never empties the entire app.
  Future<void> syncFromBackend() async {
    isLoading = true;
    syncError = null;
    notifyListeners();

    String? productsErr;

    await Future.wait([
      ApiService.getList('/products').then((rows) {
        products = rows.map(Product.fromJson).toList();
        final validIds = products.map((p) => p.id).toSet();
        final beforeLen = cartLines.length;
        cartLines.removeWhere((_, line) => !validIds.contains(line.productId));
        if (cartLines.length != beforeLen) {
          if (cartLines.isEmpty) appliedCoupon = null;
          _persistState();
        }
      }).catchError((_) {
        productsErr = 'Unable to load products. Please check your connection.';
      }),
      ApiService.getList('/categories/details').then((rows) {
        final liveCats = rows
            .map(CategoryItem.fromJson)
            .where((c) => c.name.isNotEmpty)
            .toList();
        if (liveCats.isNotEmpty) {
          categoryItems = liveCats;
          categories = liveCats.map((c) => c.name).toList();
        }
      }).catchError((_) {}),
      ApiService.getMap('/settings').then((j) {
        settings = StoreSettings.fromJson(j);
      }).catchError((_) {}),
      ApiService.getList('/coupons').then((rows) {
        final liveCoupons = <String, ({int pct, int minOrder})>{};
        for (final c in rows) {
          if (c['is_active'] == true) {
            liveCoupons[(c['code'] as String).toUpperCase()] = (
              pct: (c['discount_pct'] as num).toInt(),
              minOrder: (c['min_order'] as num?)?.toInt() ?? 0,
            );
          }
        }
        _coupons = liveCoupons;
      }).catchError((_) {}),
      if (isLoggedIn)
        ApiService.getList('/notifications').then((rows) {
          notifications
            ..clear()
            ..addAll(
              rows.map(
                (j) => AppNotification(
                  id: j['id'] as String,
                  title: j['title'] as String,
                  body: j['body'] as String,
                  time: j['time'] as String,
                  isRead: j['is_read'] as bool? ?? false,
                ),
              ),
            );
        }).catchError((_) {}),
      if (isLoggedIn)
        ApiService.getList('/addresses').then((rows) {
          addresses
            ..clear()
            ..addAll(
              rows.map(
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
        }).catchError((_) {}),
      if (isLoggedIn)
        ApiService.getList('/orders').then((rows) {
          orders
            ..clear()
            ..addAll(
              rows.map((j) {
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
                        color: it['color'] as String? ?? 'Standard',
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
                  gstAmount: (j['gst_amount'] as num?)?.toInt() ?? 0,
                  total: (j['total'] as num).toInt(),
                  paymentMethod: j['payment_method'] as String? ?? '',
                  addressSummary: j['address_summary'] as String? ?? '',
                  status: j['status'] as String? ?? 'Confirmed',
                  stepIndex: (j['step_index'] as num?)?.toInt() ?? 0,
                );
              }),
            );
        }).catchError((_) {}),
    ]);

    syncError = productsErr;
    isSynced = productsErr == null;
    isLoading = false;
    notifyListeners();
  }

  void loginWithPhone(String digits, {String? token}) {
    loggedInPhone = '+91 $digits';
    authToken = (token != null && token.isNotEmpty) ? token : null;
    ApiService.authToken = authToken;
    hasSeenOnboarding = true;
    notifyListeners();
    _persistState();
    syncFromBackend();
  }

  void logout() {
    final token = authToken;
    if (token != null && token.isNotEmpty) {
      ApiService.post('/auth/logout', const {}).catchError(
        (_) => const <String, dynamic>{},
      );
    }
    loggedInPhone = null;
    authToken = null;
    ApiService.authToken = null;
    orders.clear();
    addresses.clear();
    notifications.clear();
    cartLines.clear();
    wishlist.clear();
    appliedCoupon = null;
    notifyListeners();
    _persistState();
  }

  /// Play Store compliance: deletes user account data on server first, then clears local state.
  /// Throws if the server deletion request fails so the UI never fakes success.
  Future<void> deleteAccount() async {
    await ApiService.post('/account/delete', const {});
    loggedInPhone = null;
    authToken = null;
    ApiService.authToken = null;
    orders.clear();
    addresses.clear();
    notifications.clear();
    wishlist.clear();
    cartLines.clear();
    appliedCoupon = null;
    notifyListeners();
    await _persistState();
  }

  int get cartCount => cartLines.values.fold(
    0,
    (a, line) => a + (findProduct(line.productId) != null ? line.qty : 0),
  );

  int? get appliedCouponPct {
    final c = appliedCoupon != null ? _coupons[appliedCoupon] : null;
    if (c == null || subtotal < c.minOrder) return null;
    return c.pct;
  }

  int get subtotal => cartLines.values.fold(0, (sum, line) {
    final p = findProduct(line.productId);
    return sum + (p != null ? p.price * line.qty : 0);
  });

  int get discountAmount {
    final c = appliedCoupon != null ? _coupons[appliedCoupon] : null;
    if (c == null || subtotal < c.minOrder) return 0;
    return (subtotal * c.pct / 100).round();
  }

  int get freeDeliveryAbove => settings.freeDeliveryAbove;

  int get deliveryFee {
    if (subtotal == 0 ||
        (settings.freeDeliveryAbove > 0 &&
            subtotal >= settings.freeDeliveryAbove)) {
      return 0;
    }
    if (settings.deliveryType == 'percent') {
      return ((subtotal * settings.deliveryValue + 50) ~/ 100);
    }
    return settings.deliveryValue;
  }

  int get gstAmount {
    final taxable = (subtotal - discountAmount).clamp(0, 9999999);
    if (!settings.gstEnabled || taxable == 0) return 0;
    if (settings.gstType == 'percent') {
      return ((taxable * settings.gstValue + 50) ~/ 100);
    }
    return settings.gstValue;
  }

  int get total =>
      (subtotal - discountAmount + gstAmount + deliveryFee).clamp(0, 9999999);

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
    _persistState();
  }

  String imageForLine(CartLine line, Product p) {
    for (final v in p.variants) {
      if (v.name == line.color) return v.image;
    }
    return p.image;
  }

  void changeQty(Product p, int delta, {String? size, String? color}) {
    final s = size ?? _defaultSize(p);
    final c = color ?? _defaultColor(p);
    final key = variantKey(p, size: s, color: c);
    final current = cartLines[key]?.qty ?? 0;
    final next = current + delta;
    if (next <= 0) {
      cartLines.remove(key);
    } else {
      cartLines[key] = CartLine(
        productId: p.id,
        size: s,
        color: c,
        qty: next,
      );
    }
    if (cartLines.isEmpty) appliedCoupon = null;
    notifyListeners();
    _persistState();
  }

  void changeLineQty(String key, int delta) {
    final existing = cartLines[key];
    if (existing == null) return;
    final next = existing.qty + delta;
    if (next <= 0) {
      cartLines.remove(key);
    } else {
      cartLines[key] = existing.copyWith(qty: next);
    }
    if (cartLines.isEmpty) appliedCoupon = null;
    notifyListeners();
    _persistState();
  }

  void removeCartLine(String key) {
    cartLines.remove(key);
    if (cartLines.isEmpty) appliedCoupon = null;
    notifyListeners();
    _persistState();
  }

  String? applyCoupon(String code) {
    final normalized = code.trim().toUpperCase();
    final c = _coupons[normalized];
    if (c == null) return 'Invalid or inactive coupon code';
    if (subtotal < c.minOrder) {
      return 'Minimum order of ₹${c.minOrder} required for $normalized';
    }
    appliedCoupon = normalized;
    notifyListeners();
    return null;
  }

  void clearCoupon() {
    appliedCoupon = null;
    notifyListeners();
  }

  Future<Address> addAddress({
    required String name,
    required String phone,
    required String line,
    required String city,
    required String pincode,
    bool isDefault = true,
  }) async {
    final res = await ApiService.post('/addresses', {
      'name': name,
      'phone': phone,
      'line': line,
      'city': city,
      'pincode': pincode,
      'is_default': isDefault,
    });
    final saved = Address(
      id: res['id'] as String,
      name: res['name'] as String? ?? name,
      phone: res['phone'] as String? ?? phone,
      line: res['line'] as String? ?? line,
      city: res['city'] as String? ?? city,
      pincode: res['pincode'] as String? ?? pincode,
      isDefault: res['is_default'] as bool? ?? isDefault,
    );
    if (saved.isDefault || addresses.isEmpty) {
      for (var i = 0; i < addresses.length; i++) {
        addresses[i] = addresses[i].copyWith(isDefault: false);
      }
    }
    addresses.add(saved);
    notifyListeners();
    return saved;
  }

  Future<void> setDefaultAddress(String id) async {
    await ApiService.put('/addresses/$id/default');
    for (var i = 0; i < addresses.length; i++) {
      addresses[i] = addresses[i].copyWith(isDefault: addresses[i].id == id);
    }
    notifyListeners();
  }

  Future<void> removeAddress(String id) async {
    await ApiService.delete('/addresses/$id');
    addresses.removeWhere((a) => a.id == id);
    if (addresses.isNotEmpty && !addresses.any((a) => a.isDefault)) {
      addresses[0] = addresses[0].copyWith(isDefault: true);
    }
    notifyListeners();
  }

  Future<OrderRecord> placeOrder({
    required String paymentMethod,
    required String addressSummary,
  }) async {
    final reqItems = <Map<String, dynamic>>[];
    for (final line in cartLines.values) {
      final p = findProduct(line.productId);
      if (p == null) continue;
      reqItems.add({
        'product_id': p.id,
        'qty': line.qty,
        'size': line.size,
        'color': line.color,
      });
    }
    if (reqItems.isEmpty) {
      throw Exception('Your cart is empty');
    }

    final res = await ApiService.post('/orders', {
      'items': reqItems,
      'payment_method': paymentMethod,
      'address_summary': addressSummary,
      if (appliedCoupon != null) 'coupon_code': appliedCoupon,
    });

    final items = ((res['items'] as List<dynamic>?) ?? const [])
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
            color: it['color'] as String? ?? 'Standard',
          ),
        )
        .toList();

    final order = OrderRecord(
      id: res['id'] as String,
      dateLabel: res['date_label'] as String? ?? 'Today',
      items: items,
      itemCount: (res['item_count'] as num).toInt(),
      subtotal: (res['subtotal'] as num).toInt(),
      discount: (res['discount'] as num).toInt(),
      deliveryFee: (res['delivery_fee'] as num).toInt(),
      gstAmount: (res['gst_amount'] as num?)?.toInt() ?? 0,
      total: (res['total'] as num).toInt(),
      paymentMethod: res['payment_method'] as String? ?? paymentMethod,
      addressSummary: res['address_summary'] as String? ?? addressSummary,
      status: res['status'] as String? ?? 'Confirmed',
      stepIndex: (res['step_index'] as num?)?.toInt() ?? 0,
    );

    orders.insert(0, order);
    notifications.insert(
      0,
      AppNotification(
        id: 'n-order-${order.id}',
        title: 'Order Confirmed (${order.id})',
        body: '${order.itemCount} item(s) • ₹${order.total} via ${order.paymentMethod}.',
        time: 'Just now',
      ),
    );
    cartLines.clear();
    appliedCoupon = null;
    notifyListeners();
    await _persistState();

    return order;
  }

  Future<void> cancelOrder(String id) async {
    final res = await ApiService.post('/orders/$id/cancel', const {});
    final idx = orders.indexWhere((o) => o.id == id);
    if (idx != -1) {
      orders[idx] = orders[idx].copyWith(
        status: res['status'] as String? ?? 'Cancelled',
        stepIndex: (res['step_index'] as num?)?.toInt() ?? -1,
      );
    }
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
  }

  void reorder(OrderRecord order) {
    for (final item in order.items) {
      changeQty(item.product, item.qty, size: item.size, color: item.color);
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
