import 'package:flutter_test/flutter_test.dart';
import 'package:jai_maa_vaishno_garments_app/data/store.dart';

void main() {
  test('discount and cart total', () {
    expect(products.length, 30);
    expect(products.first.off, 40);
    store.changeQty(products.first, 2);
    expect(store.total, 2998);
    store.changeQty(products.first, -2);
    expect(store.cartCount, 0);
  });
}
