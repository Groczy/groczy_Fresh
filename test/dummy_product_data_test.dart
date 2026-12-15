import 'package:flutter_test/flutter_test.dart';
import 'package:groczy_web/data/dummy_product_data.dart';
import 'package:groczy_web/models/models.dart';

ProductModel _product(
  String id,
  String name, {
  String category = 'Grocery',
  bool featured = false,
  double rating = 0,
  int reviewCount = 0,
  int soldCount = 0,
}) {
  return ProductModel(
    id: id,
    name: name,
    description: '',
    categoryId: 'cat-1',
    categoryName: category,
    imageUrls: const [],
    price: 49,
    unit: 'kg',
    unitValue: 1,
    isFeatured: featured,
    rating: rating,
    reviewCount: reviewCount,
    soldCount: soldCount,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('DummyProductData stats', () {
    test('deterministic for the same product', () {
      final p = _product('apple-1', 'Apple Kinnaur 1kg');
      expect(DummyProductData.displayRating(p),
          DummyProductData.displayRating(p));
      expect(DummyProductData.displaySoldCount(p),
          DummyProductData.displaySoldCount(p));
      expect(DummyProductData.displayReviewCount(p),
          DummyProductData.displayReviewCount(p));
    });

    test('rating, sold and review count are in a realistic range', () {
      for (var i = 0; i < 30; i++) {
        final p = _product('p-$i', 'Product $i 500g', featured: i % 5 == 0);
        final rating = DummyProductData.displayRating(p);
        expect(rating, inInclusiveRange(3.8, 4.9));
        expect(DummyProductData.displaySoldCount(p), greaterThan(0));
        expect(DummyProductData.displayReviewCount(p), greaterThan(0));
      }
    });

    test('different products get different stats', () {
      final ratings = {
        for (var i = 0; i < 20; i++)
          DummyProductData.displayRating(_product('p-$i', 'Product $i')),
      };
      expect(ratings.length, greaterThan(5));
    });

    test('real Firestore values win over dummies', () {
      final p = _product('real-1', 'Real Product',
          rating: 4.2, reviewCount: 999, soldCount: 12345);
      expect(DummyProductData.displayRating(p), 4.2);
      expect(DummyProductData.displaySoldCount(p), 12345);
      expect(DummyProductData.displayReviewCount(p), 999);
    });

    test('sold formatting looks like a store', () {
      expect(DummyProductData.formatSold(450), '450+ sold');
      expect(DummyProductData.formatSold(1200), '1.2k+ sold');
      expect(DummyProductData.formatSold(8000), '8k+ sold');
      expect(DummyProductData.formatSold(12000), '12k+ sold');
    });
  });

  group('DummyProductData reviews', () {
    test('unique within a product, with unique reviewers', () {
      final p = _product('apple-1', 'Apple Kinnaur 1kg', category: 'Fruits');
      final reviews = DummyProductData.reviewsFor(p, count: 6);
      expect(reviews.length, 6);
      expect(reviews.map((r) => r.comment).toSet(), hasLength(6));
      expect(reviews.map((r) => r.userName).toSet(), hasLength(6));
    });

    test('deterministic: same product, same reviews every time', () {
      final p = _product('milk-1', 'Full Cream Milk 1L', category: 'Dairy');
      final a = DummyProductData.reviewsFor(p).map((r) => r.comment).toList();
      final b = DummyProductData.reviewsFor(p).map((r) => r.comment).toList();
      expect(a, b);
    });

    test('different products do not share identical review sets', () {
      final apple = _product('a1', 'Apple Kinnaur 1kg', category: 'Fruits');
      final milk = _product('m1', 'Full Cream Milk 1L', category: 'Dairy');
      final appleTexts =
          DummyProductData.reviewsFor(apple).map((r) => r.comment).toSet();
      final milkTexts =
          DummyProductData.reviewsFor(milk).map((r) => r.comment).toSet();
      expect(appleTexts.intersection(milkTexts), isEmpty);
      expect(appleTexts, isNot(milkTexts));
    });

    test('mix of Hinglish and English across the catalog', () {
      const hinglishMarkers = [
        'bahut',
        'badhiya',
        'ekdum',
        'mila',
        'ghar walo',
        'pasand aaya',
        'thik hai',
      ];
      const englishMarkers = [
        'really good',
        'value for money',
        'would definitely',
        'highly recommended',
        'order this again',
      ];
      var sawHinglish = false;
      var sawEnglish = false;
      for (var i = 0; i < 12; i++) {
        final p = _product('p-$i', 'Item $i 500g');
        for (final r in DummyProductData.reviewsFor(p)) {
          final text = (r.comment ?? '').toLowerCase();
          if (hinglishMarkers.any(text.contains)) sawHinglish = true;
          if (englishMarkers.any(text.contains)) sawEnglish = true;
        }
      }
      expect(sawHinglish, isTrue);
      expect(sawEnglish, isTrue);
    });

    test('reviews never use the exact product name', () {
      // Real customers write "yeh", "iska taste" or a generic noun
      // ("yeh apples"), they don't write the full catalogue name.
      final cases = <(ProductModel, List<String>)>[
        (
          _product('a1', 'Apple Kinnaur 1kg', category: 'Fruits'),
          ['Apple Kinnaur', 'Kinnaur', '1kg'],
        ),
        (
          _product('m1', 'Full Cream Milk 500ml', category: 'Dairy'),
          ['Full Cream Milk', 'Full Cream', '500ml'],
        ),
        (
          _product('c1', 'Masala Munch Chips 150g', category: 'Snacks'),
          ['Masala Munch Chips', 'Masala Munch', '150g'],
        ),
        (
          _product('r1', 'Basmati Rice Premium 5kg', category: 'Staples'),
          ['Basmati Rice', 'Basmati', 'Premium', '5kg'],
        ),
      ];
      for (final (product, forbidden) in cases) {
        for (final r in DummyProductData.reviewsFor(product, count: 8)) {
          final text = r.comment ?? '';
          for (final phrase in forbidden) {
            expect(text, isNot(contains(phrase)),
                reason: '"$phrase" should not appear in: $text');
          }
          expect(text, isNot(contains(product.name)),
              reason: 'exact product name in: $text');
        }
      }
    });

    test('reviews use natural references instead of the name', () {
      final apple = _product('a1', 'Apple Kinnaur 1kg', category: 'Fruits');
      final milk = _product('m1', 'Full Cream Milk 500ml', category: 'Dairy');
      final corpus = [
        ...DummyProductData.reviewsFor(apple, count: 8),
        ...DummyProductData.reviewsFor(milk, count: 8),
      ].map((r) => (r.comment ?? '').toLowerCase()).join(' ');
      // Pronouns / generic nouns a real customer would use.
      expect(
        corpus.contains('ye ') ||
            corpus.contains('ye.') ||
            corpus.contains('yeh') ||
            corpus.contains('iska') ||
            corpus.contains('iski'),
        isTrue,
      );
      expect(
        corpus.contains('apples') ||
            corpus.contains('doodh') ||
            corpus.contains('this'),
        isTrue,
      );
    });

    test('ratings are mostly positive but not all five stars', () {
      final p = _product('snack-1', 'Masala Chips 150g', category: 'Snacks');
      final reviews = DummyProductData.reviewsFor(p, count: 6);
      expect(reviews.map((r) => r.rating).toSet().length,
          greaterThan(1));
      expect(
          reviews.every((r) => r.rating >= 3 && r.rating <= 5), isTrue);
    });

    test('mergeReviews dedupes by comment text, real first', () {
      final p = _product('a1', 'Apple Kinnaur 1kg', category: 'Fruits');
      final dummy = DummyProductData.reviewsFor(p, count: 4);
      final merged = DummyProductData.mergeReviews(dummy, dummy, limit: 8);
      expect(merged.length, 4);
    });
  });
}
