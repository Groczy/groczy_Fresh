// ignore_for_file: avoid_types_as_parameter_names

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/product_service.dart';
import '../services/wallet_service.dart';

// ── SharedPreferences ─────────────────────────────────────────────────────────
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Override in main');
});

// ── Auth ──────────────────────────────────────────────────────────────────────
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(authServiceProvider).getUserProfileStream(uid);
});

// ── Products ──────────────────────────────────────────────────────────────────
final productServiceProvider = Provider<ProductService>((ref) => ProductService());
final orderServiceProvider = Provider<OrderService>((ref) => OrderService());

// ── Wallet ────────────────────────────────────────────────────────────────────
final walletServiceProvider = Provider<WalletService>((ref) => WalletService());

final walletTransactionsProvider =
    StreamProvider<List<WalletTransaction>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(const <WalletTransaction>[]);
  return ref.watch(walletServiceProvider).transactions(uid);
});

final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref.watch(productServiceProvider).getCategories();
});

final allProductsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.watch(productServiceProvider).getAllProducts();
});

final featuredProductsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.watch(productServiceProvider).getFeaturedProducts();
});

final topDealsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.watch(productServiceProvider).getTopDeals();
});

final bannersProvider = StreamProvider<List<BannerModel>>((ref) {
  return ref.watch(productServiceProvider).getBanners();
});

// ── Promo Banner Provider ─────────────────────────────────────────────────────
final _defaultPromoBanner = <String, dynamic>{
  'badge': 'LIMITED TIME',
  'title': '🔥 Top Deals',
  'subtitle': 'Up to 50% off on selected items',
  'emoji': '🛍️',
  'categoryId': '',
  'categoryName': '',
};

final promoBannerProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('config')
      .doc('promo_banner')
      .snapshots()
      .map((s) {
        if (!s.exists) return [_defaultPromoBanner];
        final data = s.data();
        if (data == null || data.isEmpty) return [_defaultPromoBanner];
        final banners = data['banners'];
        if (banners is List && banners.isNotEmpty) {
          return banners
              .whereType<Map>()
              .map((b) => Map<String, dynamic>.from(b))
              .toList();
        }
        return [Map<String, dynamic>.from(data)];
      });
});

// ── Ad Banners Provider ────────────────────────────────────────────────────────
final adBannersProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('ad_banners')
      .snapshots()
      .map((s) {
        final docs = s.docs
            .where((d) => d.data()['isActive'] != false)
            .map((d) => {'id': d.id, ...d.data()})
            .toList();
        docs.sort((a, b) => ((a['sortOrder'] as num?) ?? 0)
            .compareTo((b['sortOrder'] as num?) ?? 0));
        return docs;
      });
});

// ── Free Product Offer Provider ────────────────────────────────────────────────
final freeProductOfferProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('config')
      .doc('offers')
      .snapshots()
      .map((s) {
        if (!s.exists) return [];
        final tiers = s.data()?['tiers'] as List<dynamic>? ?? [];
        return tiers
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((t) => t['enabled'] == true)
            .toList()
          ..sort((a, b) => ((a['min_order_amount'] as num?) ?? 0)
              .compareTo((b['min_order_amount'] as num?) ?? 0));
      });
});

final categoryProductsProvider =
    StreamProvider.family<List<ProductModel>, String>((ref, categoryId) {
  return ref.watch(productServiceProvider).getProductsByCategory(categoryId);
});

final wishlistProvider = StreamProvider.family<List<String>, String>((ref, userId) {
  return ref.watch(productServiceProvider).getWishlist(userId);
});

final productDetailProvider =
    FutureProvider.family<ProductModel?, String>((ref, productId) {
  return ref.watch(productServiceProvider).getProductById(productId);
});

// ── Location Provider ──────────────────────────────────────────────────────────────────
// Managed as a simple StateProvider — updated by the navbar widget
final locationProvider = StateProvider<String>((ref) => '');

final searchProvider = StateProvider<String>((ref) => '');

final searchResultsProvider =
    FutureProvider.family<List<ProductModel>, String>((ref, query) async {
  if (query.isEmpty) return [];
  return ref.watch(productServiceProvider).searchProducts(query);
});

// ── Delivery Config ───────────────────────────────────────────────────────────
final deliveryConfigProvider = StreamProvider<Map<String, double>>((ref) {
  return FirebaseFirestore.instance
      .collection('config')
      .doc('delivery')
      .snapshots()
      .map((doc) {
        double toDouble(dynamic v, double fallback) {
          if (v is num) return v.toDouble();
          return double.tryParse(v.toString()) ?? fallback;
        }
        final d = doc.data() ?? {};
        return {
          'free_above': toDouble(d['free_above'], 299),
          'delivery_fee': toDouble(d['delivery_fee'], 29),
          'min_order': toDouble(d['min_order'], 99),
        };
      });
});

// ── Cart ──────────────────────────────────────────────────────────────────────
class CartNotifier extends StateNotifier<List<CartItem>> {
  static const _key = 'groczy_web_cart';
  final SharedPreferences _prefs;
  double freeDeliveryAbove;
  double deliveryFeeAmount;

  CartNotifier(this._prefs, {this.freeDeliveryAbove = 299, this.deliveryFeeAmount = 29})
      : super(_load(_prefs));

  void updateDeliveryConfig(double freeAbove, double fee) {
    freeDeliveryAbove = freeAbove;
    deliveryFeeAmount = fee;
  }

  static List<CartItem> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => CartItem.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _save() {
    Future.microtask(() =>
        _prefs.setString(_key, jsonEncode(state.map((e) => e.toMap()).toList())));
  }

  void addItem(ProductModel product, {int quantity = 1, ProductVariant? variant}) {
    final idx = state.indexWhere(
      (i) => i.productId == product.id && i.variantId == variant?.id,
    );
    if (idx >= 0) {
      final updated = [...state];
      updated[idx].quantity += quantity;
      state = updated;
    } else {
      state = [
        ...state,
        CartItem(
          productId: product.id,
          productName: product.name,
          imageUrl: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
          price: variant?.price ?? product.price,
          mrp: variant?.mrp ?? product.mrp,
          unit: product.unit,
          unitValue: product.unitValue,
          quantity: quantity,
          variantId: variant?.id,
          variantName: variant?.name,
        ),
      ];
    }
    _save();
  }

  void removeItem(String productId, {String? variantId}) {
    state = state
        .where((i) => !(i.productId == productId && i.variantId == variantId))
        .toList();
    _save();
  }

  void updateQuantity(String productId, int quantity, {String? variantId}) {
    if (quantity <= 0) {
      removeItem(productId, variantId: variantId);
      return;
    }
    state = state.map((item) {
      if (item.productId == productId && item.variantId == variantId) {
        item.quantity = quantity;
      }
      return item;
    }).toList();
    _save();
  }

  void clearCart() {
    state = [];
    _save();
  }

  int getItemQuantity(String productId, {String? variantId}) {
    return state
        .firstWhere(
          (i) => i.productId == productId && i.variantId == variantId,
          orElse: () => CartItem(
              productId: '', productName: '', imageUrl: '',
              price: 0, unit: '', unitValue: 0, quantity: 0),
        )
        .quantity;
  }

  double get subtotal => state.fold(0, (sum, i) => sum + i.totalPrice);
  double get deliveryFee => subtotal == 0 ? 0 : (subtotal >= freeDeliveryAbove ? 0 : deliveryFeeAmount);
  double get grandTotal => subtotal + deliveryFee;
  int get itemCount => state.fold(0, (sum, i) => sum + i.quantity);
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  final notifier = CartNotifier(ref.watch(sharedPreferencesProvider));
  final config = ref.read(deliveryConfigProvider).valueOrNull;
  notifier.updateDeliveryConfig(config?['free_above'] ?? 299, config?['delivery_fee'] ?? 29);
  ref.listen(deliveryConfigProvider, (_, next) {
    final c = next.valueOrNull;
    if (c != null) notifier.updateDeliveryConfig(c['free_above'] ?? 299, c['delivery_fee'] ?? 29);
  });
  return notifier;
});

final cartItemCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).fold(0, (sum, i) => sum + i.quantity);
});

// ── Orders ────────────────────────────────────────────────────────────────────
final userOrdersProvider = StreamProvider<List<OrderModel>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value([]);
  return ref.watch(orderServiceProvider).getUserOrders(uid);
});

final orderDetailProvider =
    StreamProvider.family<OrderModel?, String>((ref, orderId) {
  return ref.watch(orderServiceProvider).getOrderById(orderId);
});

// ── Coupon ────────────────────────────────────────────────────────────────────
class CouponNotifier extends StateNotifier<CouponModel?> {
  final OrderService _service;
  CouponNotifier(this._service) : super(null);
  String? errorMessage;

  Future<bool> applyCoupon(String code, double orderAmount, String userId) async {
    final result = await _service.validateCoupon(code, orderAmount, userId);
    if (result.coupon == null) {
      errorMessage = result.error ?? 'Invalid or expired coupon';
      state = null;
      return false;
    }
    errorMessage = null;
    state = result.coupon;
    return true;
  }

  void removeCoupon() {
    state = null;
    errorMessage = null;
  }
}

final couponProvider = StateNotifierProvider<CouponNotifier, CouponModel?>((ref) {
  return CouponNotifier(ref.watch(orderServiceProvider));
});

// ── Razorpay Key ──────────────────────────────────────────────────────────────
final razorpayKeyProvider = FutureProvider<String>((ref) async {
  final doc = await FirebaseFirestore.instance.collection('config').doc('payment').get();
  return doc.data()?['razorpay_key'] as String? ?? '';
});

// ── All Offers Provider ───────────────────────────────────────────────────────
final allOffersProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('config')
      .doc('offers')
      .snapshots()
      .map((s) {
        if (!s.exists) return <Map<String, dynamic>>[];
        final data = s.data();
        if (data == null) return <Map<String, dynamic>>[];
        List<dynamic> raw = [];
        if (data['tiers'] is List) {
          raw = data['tiers'] as List<dynamic>;
        } else {
          raw = data.values.whereType<Map>().toList();
        }
        return raw
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList()
          ..sort((a, b) => ((a['min_order_amount'] as num?) ?? 0)
              .compareTo((b['min_order_amount'] as num?) ?? 0));
      });
});

// ── Wishlist Products Provider ────────────────────────────────────────────────
final wishlistProductsProvider = StreamProvider<List<ProductModel>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value([]);
  final service = ref.watch(productServiceProvider);
  return service.getWishlist(uid).asyncMap(
    (ids) => ids.isEmpty ? Future.value([]) : service.getProductsByIds(ids),
  );
});

// ── Product Reviews Provider ──────────────────────────────────────────────────
final productReviewsProvider =
    StreamProvider.family<List<ReviewModel>, String>((ref, productId) {
  return ref.watch(productServiceProvider).getProductReviews(productId);
});

// ── Delivery Zone Provider (multi-zone) ────────────────────────────────────
final deliveryZoneProvider = StreamProvider<List<Map<String, double>>>((ref) {
  return FirebaseFirestore.instance
      .collection('service_zones')
      .where('is_active', isEqualTo: true)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) {
            final d = doc.data();
            final lat = (d['store_lat'] as num?)?.toDouble();
            final lng = (d['store_lng'] as num?)?.toDouble();
            final radius = (d['radius_km'] as num?)?.toDouble();
            if (lat == null || lng == null || radius == null || radius <= 0) return null;
            return {'store_lat': lat, 'store_lng': lng, 'radius_km': radius};
          })
          .whereType<Map<String, double>>()
          .toList());
});
