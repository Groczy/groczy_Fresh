import 'package:flutter_test/flutter_test.dart';
import 'package:groczy_web/models/models.dart';

ProductModel _product(
  String id, {
  bool isAvailable = true,
  int stockQuantity = 10,
}) {
  return ProductModel(
    id: id,
    name: 'Product $id',
    description: '',
    categoryId: 'cat-1',
    categoryName: 'Grocery',
    imageUrls: const [],
    price: 49,
    unit: 'kg',
    unitValue: 1,
    isAvailable: isAvailable,
    stockQuantity: stockQuantity,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('ProductModel.isSoldOut', () {
    test('available with stock is not sold out', () {
      expect(_product('a').isSoldOut, isFalse);
      expect(_product('a', stockQuantity: 1).isSoldOut, isFalse);
    });

    test('zero or negative stock is sold out', () {
      expect(_product('a', stockQuantity: 0).isSoldOut, isTrue);
      expect(_product('a', stockQuantity: -3).isSoldOut, isTrue);
    });

    test('unavailable is sold out even with stock', () {
      expect(_product('a', isAvailable: false).isSoldOut, isTrue);
      expect(
          _product('a', isAvailable: false, stockQuantity: 0).isSoldOut,
          isTrue);
    });
  });

  group('ProductModel.hideSoldOut', () {
    test('keeps only in-stock, available products, preserving order', () {
      final products = [
        _product('in-1'),
        _product('out-stock', stockQuantity: 0),
        _product('out-unavailable', isAvailable: false),
        _product('in-2', stockQuantity: 3),
        _product('out-negative', stockQuantity: -1),
      ];
      final visible = ProductModel.hideSoldOut(products);
      expect(visible.map((p) => p.id).toList(), ['in-1', 'in-2']);
    });

    test('empty input and all-sold-out input give empty output', () {
      expect(ProductModel.hideSoldOut(const []), isEmpty);
      expect(
        ProductModel.hideSoldOut([
          _product('a', stockQuantity: 0),
          _product('b', isAvailable: false),
        ]),
        isEmpty,
      );
    });

    test('all in-stock input is returned unchanged', () {
      final products = [_product('a'), _product('b'), _product('c')];
      expect(ProductModel.hideSoldOut(products), products);
    });
  });
}
