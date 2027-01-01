import 'package:flutter_test/flutter_test.dart';
import 'package:jai_maa_vaishno_garments_app/data/store.dart';

void main() {
  test('discount and cart total', () {
    const sample = Product(
      '1',
      'Maroon Zari Silk Saree',
      'Sarees',
      'assets/images/p1.png',
      1499,
      2499,
    );
    products = [sample];
    expect(sample.off, 40);
    store.changeQty(sample, 2);
    expect(store.total, 2998);
    store.changeQty(sample, -2);
    expect(store.cartCount, 0);
  });
}
