import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/models.dart';
import 'product_card.dart';

/// Flow layout that picks the column count from the available width, so the
/// same product list works on a phone (2 columns) and a desktop (6 columns)
/// without fixed card widths or overflow.
class ProductGrid extends StatelessWidget {
  final List<ProductModel> products;
  final double minCardWidth;
  final double maxCardWidth;
  final double spacing;

  /// When set, only the first `maxRows` rows are shown (rest are trimmed), so
  /// short sections such as "Featured picks" stay compact with no scrolling.
  final int? maxRows;

  const ProductGrid({
    super.key,
    required this.products,
    this.minCardWidth = 132,
    this.maxCardWidth = 240,
    this.spacing = 16,
    this.maxRows,
  });

  int _columnsFor(double available) {
    if (available < 480) return 2;
    if (available < 760) return 3;
    if (available < 1024) return 4;
    if (available < 1240) return 5;
    return 6;
  }

  @override
  Widget build(BuildContext context) {
    // Sold-out products are never shown. ProductService already filters
    // them out; this is a second safety net so no list can slip one through.
    final visible = ProductModel.hideSoldOut(products);
    if (visible.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        var columns = _columnsFor(available);
        var cardWidth = (available - spacing * (columns - 1)) / columns;

        // Never go below the minimum readable card width on very narrow screens.
        while (cardWidth < minCardWidth && columns > 1) {
          columns--;
          cardWidth = (available - spacing * (columns - 1)) / columns;
        }
        // And never stretch cards wider than the maximum.
        cardWidth = math.min(cardWidth, maxCardWidth);

        final list = maxRows == null
            ? visible
            : visible.take(columns * maxRows!).toList();

        final items = list
            .map((p) => SizedBox(width: cardWidth, child: ProductCard(product: p)))
            .toList();

        return columns == 1
            ? Column(children: items)
            : Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: items,
              );
      },
    );
  }
}
