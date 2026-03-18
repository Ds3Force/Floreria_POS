import 'package:flutter_test/flutter_test.dart';
import 'package:floreria_pos/data/models.dart';

void main() {
  test('Product serializes correctly', () {
    const product = Product(
      id: 'P1',
      name: 'Rosas',
      category: 'Ramos',
      price: 100,
      stock: 5,
      minStock: 2,
      iconCodePoint: 123,
    );

    expect(Product.fromJson(product.toJson()).name, 'Rosas');
  });
}
