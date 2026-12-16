import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Categories ──────────────────────────────────────────────────────────────
  Stream<List<CategoryModel>> getCategories() {
    return _db
        .collection('categories')
        .where('is_active', isEqualTo: true)
        .orderBy('display_order')
        .snapshots()
        .map((s) => s.docs.map(CategoryModel.fromFirestore).toList());
  }

  // ── Products ────────────────────────────────────────────────────────────────
  // Sold-out products (unavailable or stock <= 0) are never sent to the UI:
  // every stream/future below runs the list through
  // [ProductModel.hideSoldOut]. Stock is filtered client-side because the
  // stock field name varies (`stock_quantity` / `stockQuantity` / `stock`).
  Stream<List<ProductModel>> getAllProducts() {
    return _db
        .collection('products')
        .orderBy('name')
        .snapshots()
        .map((s) => ProductModel.hideSoldOut(
            s.docs.map(ProductModel.fromFirestore)));
  }

  Stream<List<ProductModel>> getProductsByCategory(String categoryId) {
    return _db
        .collection('products')
        .where('category_id', isEqualTo: categoryId)
        .where('is_available', isEqualTo: true)
        .orderBy('name')
        .snapshots()
        .map((s) => ProductModel.hideSoldOut(
            s.docs.map(ProductModel.fromFirestore)));
  }

  Stream<List<ProductModel>> getFeaturedProducts() {
    return _db
        .collection('products')
        .where('is_featured', isEqualTo: true)
        .where('is_available', isEqualTo: true)
        .snapshots()
        .map((s) => ProductModel.hideSoldOut(
            s.docs.map(ProductModel.fromFirestore)));
  }

  Stream<List<ProductModel>> getTopDeals() {
    return _db
        .collection('products')
        .where('is_available', isEqualTo: true)
        .where('is_featured', isEqualTo: false)
        .where('discount_price', isGreaterThan: 0)
        .snapshots()
        .map((s) => ProductModel.hideSoldOut(
            s.docs.map(ProductModel.fromFirestore)));
  }

  /// Full-text-ish search: every word of the query may appear anywhere in the
  /// product name, brand, category, tags or description. So typing "kinnaur"
  /// finds "Apple Kinnaur", which a prefix-only Firestore range query missed.
  Future<List<ProductModel>> searchProducts(String query) async {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return [];

    final terms = q
        .split(RegExp(r"[^a-z0-9]+"))
        .where((t) => t.isNotEmpty)
        .toList();
    if (terms.isEmpty) return [];

    // The catalog is small, so fetch once and match in memory instead of being
    // limited to prefix range queries (which cannot match word middles).
    final snap = await _db.collection('products').get();

    final scored = <MapEntry<ProductModel, int>>[];
    for (final doc in snap.docs) {
      final product = ProductModel.fromFirestore(doc);
      if (product.isSoldOut) continue;

      final name = product.name.toLowerCase();
      final brand = (product.brand ?? '').toLowerCase();
      final category = product.categoryName.toLowerCase();
      final tags = product.tags.map((t) => t.toLowerCase()).join(' ');
      final description = product.description.toLowerCase();
      final haystack = '$name $brand $category $tags $description';

      // Relevance: exact name > name starts with query > name contains it.
      var score = 0;
      if (name == q) score += 100;
      if (name.startsWith(q)) score += 40;
      if (name.contains(q)) score += 20;

      // Every typed word must match somewhere, otherwise it is not a result.
      var matchedAll = true;
      for (final term in terms) {
        if (name.contains(term)) {
          score += 8;
        } else if (brand.contains(term) || tags.contains(term)) {
          score += 4;
        } else if (category.contains(term) || description.contains(term)) {
          score += 2;
        } else {
          matchedAll = false;
          break;
        }
      }
      if (!matchedAll || !haystack.contains(terms.first)) continue;

      if (score > 0) scored.add(MapEntry(product, score));
    }

    scored.sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      return byScore != 0 ? byScore : a.key.name.compareTo(b.key.name);
    });
    return scored.map((e) => e.key).toList();
  }

  Future<ProductModel?> getProductById(String id) async {
    final doc = await _db.collection('products').doc(id).get();
    if (!doc.exists) return null;
    return ProductModel.fromFirestore(doc);
  }

  Future<List<ProductModel>> getProductsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    // Firestore whereIn supports max 30 items
    final chunks = <List<String>>[];
    for (var i = 0; i < ids.length; i += 30) {
      chunks.add(ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30));
    }
    final results = <ProductModel>[];
    for (final chunk in chunks) {
      final snap = await _db
          .collection('products')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      results.addAll(ProductModel.hideSoldOut(
          snap.docs.map(ProductModel.fromFirestore)));
    }
    return results;
  }

  Stream<List<ProductModel>> getNewArrivals() {
    return _db
        .collection('products')
        .where('is_available', isEqualTo: true)
        .orderBy('created_at', descending: true)
        .limit(10)
        .snapshots()
        .map((s) => ProductModel.hideSoldOut(
            s.docs.map(ProductModel.fromFirestore)));
  }

  // ── Banners ─────────────────────────────────────────────────────────────────
  Stream<List<BannerModel>> getBanners() {
    return _db
        .collection('banners')
        .where('isActive', isEqualTo: true)
        .orderBy('sortOrder')
        .snapshots()
        .map((s) => s.docs.map(BannerModel.fromFirestore).toList());
  }

  // ── Reviews ─────────────────────────────────────────────────────────────────
  Stream<List<ReviewModel>> getProductReviews(String productId) {
    return _db
        .collection('reviews')
        .where('productId', isEqualTo: productId)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((s) => s.docs.map(ReviewModel.fromFirestore).toList());
  }

  Future<bool> hasUserReviewed(String productId, String userId) async {
    final snap = await _db
        .collection('reviews')
        .where('productId', isEqualTo: productId)
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  Future<void> addReview({
    required String productId,
    required String userId,
    required String userName,
    String? userPhoto,
    required double rating,
    String? comment,
    List<String> images = const [],
  }) async {
    final id = const Uuid().v4();
    await _db.collection('reviews').doc(id).set({
      'productId': productId,
      'userId': userId,
      'userName': userName,
      'userPhoto': userPhoto,
      'rating': rating,
      'comment': comment,
      'images': images,
      'createdAt': FieldValue.serverTimestamp(),
      'isVerifiedPurchase': true,
    });
    // Live Firestore rules allow customers to create reviews, but only an
    // admin may update products. Product rating/total_reviews aggregation
    // must therefore run from admin/Cloud Function, not from the customer
    // app; attempting it here would fail after the review was saved.
  }

  // ── Wishlist ─────────────────────────────────────────────────────────────────
  Future<void> toggleWishlist(String userId, String productId) async {
    final ref = _db.collection('wishlists').doc(userId);
    final doc = await ref.get();
    if (doc.exists) {
      final items = List<String>.from(doc.data()?['items'] ?? []);
      if (items.contains(productId)) {
        items.remove(productId);
      } else {
        items.add(productId);
      }
      await ref.update({'items': items});
    } else {
      await ref.set({'items': [productId], 'userId': userId});
    }
  }

  Stream<List<String>> getWishlist(String userId) {
    return _db
        .collection('wishlists')
        .doc(userId)
        .snapshots()
        .map((s) => List<String>.from(s.data()?['items'] ?? []));
  }
}

class OrderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Place Order ─────────────────────────────────────────────────────────────
  Future<String> placeOrder(OrderModel order) async {
    // v6 build (v4 order fix + WhatsApp webhook, form-encoded): if an error message does NOT contain "v4",
    // the website is still serving the old cached build.
    final authUid = FirebaseAuth.instance.currentUser?.uid;
    if (authUid == null) {
      throw Exception('v4: login session nahi mila, dobara login karo');
    }
    final orderId = 'GRZ${const Uuid().v4().replaceAll('-', '').substring(0, 10).toUpperCase()}';

    // Config read must never block the order: if it fails for any reason,
    // fall back to requiring an OTP and continue.
    var requireOtp = true;
    try {
      final config = await _db.collection('config').doc('delivery').get();
      requireOtp = config.data()?['require_otp'] as bool? ?? true;
    } catch (_) {
      requireOtp = true;
    }
    final deliveryOtp = requireOtp
        ? (1000 + Random().nextInt(9000)).toString()
        : null;

    final paymentMethod =
        ['cod', 'online', 'wallet'].contains(order.paymentMethod)
            ? order.paymentMethod
            : 'cod';

    // Explicit whitelist map: ONLY the fields live Firestore rules allow
    // in isCustomerOrderCreate(), with values forced to match the rules.
    // userId comes from FirebaseAuth directly so it always equals
    // request.auth.uid. No user-document update, no coupon update.
    final orderData = <String, dynamic>{
      'id': orderId,
      'userId': authUid,
      'userName': order.userName,
      'userPhone': order.userPhone,
      'items': order.items.map((i) => i.toMap()).toList(),
      'deliveryAddress': order.deliveryAddress.toMap(),
      'subtotal': order.subtotal.toDouble(),
      'deliveryFee': order.deliveryFee.toDouble(),
      'discount': order.discount.toDouble(),
      'walletUsed':
          paymentMethod == 'wallet' ? order.walletUsed.toDouble() : 0.0,
      'grandTotal': order.grandTotal.toDouble(),
      'status': 'pending',
      'paymentMethod': paymentMethod,
      'paymentId': order.paymentId,
      'isPaid': paymentMethod != 'cod',
      'deliveryPartnerId': null,
      'deliveryPartnerName': null,
      'deliveryPartnerPhone': null,
      'createdAt': Timestamp.fromDate(order.createdAt),
      'estimatedDelivery': order.estimatedDelivery != null
          ? Timestamp.fromDate(order.estimatedDelivery!)
          : null,
      'couponCode': order.couponCode,
      'specialInstructions': order.specialInstructions,
      if (deliveryOtp != null) 'deliveryOtp': deliveryOtp,
      'statusHistory': [
        {
          'status': 'pending',
          'timestamp': Timestamp.fromDate(DateTime.now()),
          'message': 'Order placed successfully',
        }
      ],
    };

    try {
      await _db.collection('orders').doc(orderId).set(orderData);
    } catch (e) {
      throw Exception('v6 order write failed: $e');
    }

    // WhatsApp confirmation via Make webhook (free plan: no Cloud Function).
    // Fire-and-forget: if this fails, the order is still placed successfully.
    try {
      final addr = order.deliveryAddress;
      var phone = (addr.contact.isNotEmpty ? addr.contact : order.userPhone)
          .replaceAll(RegExp(r'\D'), '');
      if (phone.length == 10) phone = '91$phone';
      final itemsText = order.items
          .map((i) => '${i.productName} x${i.quantity}')
          .join(', ');
      await http
          .post(
            Uri.parse(
                'https://hook.eu1.make.com/8sbe2p9x29gbsfklt2607332qtxfv28p'),
            // Form-encoded (not JSON): JSON triggers a CORS preflight in
            // the browser which Make does not answer, so the POST never
            // arrives. Form fields reach Make as the same {{1.field}} values.
            body: {
              'orderId': orderId,
              'customerName': addr.name.isNotEmpty ? addr.name : order.userName,
              'customerPhone': phone,
              'address':
                  '${addr.fullAddress}, ${addr.city}, ${addr.state} ${addr.pincode}',
              'plan': itemsText.isEmpty ? 'Groczy Order' : itemsText,
              'amount': order.grandTotal.toString(),
              'payment': paymentMethod == 'cod' ? 'COD' : paymentMethod,
              'deliverySlot': 'Jald hi (30 min)',
              'vendorPhone': '919711901207',
            },
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Ignore: WhatsApp message failure must not fail the order.
    }
    return orderId;
  }

  // ── Get Orders ──────────────────────────────────────────────────────────────
  Stream<List<OrderModel>> getUserOrders(String userId) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(OrderModel.fromFirestore).toList());
  }

  Stream<OrderModel?> getOrderById(String orderId) {
    return _db
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((s) => s.exists ? OrderModel.fromFirestore(s) : null);
  }

  // ── Cancel Order ────────────────────────────────────────────────────────────
  Future<void> cancelOrder(String orderId, String reason) async {
    await _db.collection('orders').doc(orderId).update({
      'status': 'cancelled',
      'cancellationReason': reason,
      // Required by live rules: isOwnerCancellation() checks this value.
      'cancelledBy': 'customer',
      'statusHistory': FieldValue.arrayUnion([
        {
          'status': 'cancelled',
          'timestamp': Timestamp.fromDate(DateTime.now()),
          'message': reason,
        }
      ]),
    });
  }

  // ── Coupon ──────────────────────────────────────────────────────────────────
  Future<({CouponModel? coupon, String? error})> validateCoupon(String code, double orderAmount, String userId) async {
    // Try exact uppercase match first, then as-is
    QuerySnapshot snapshot = await _db
        .collection('coupons')
        .where('code', isEqualTo: code.toUpperCase())
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) {
      snapshot = await _db
          .collection('coupons')
          .where('code', isEqualTo: code.trim())
          .limit(1)
          .get();
    }
    if (snapshot.docs.isEmpty) return (coupon: null, error: 'Coupon not found');
    final coupon = CouponModel.fromFirestore(snapshot.docs.first);
    if (!coupon.isActive) return (coupon: null, error: 'Coupon is inactive');
    if (coupon.usedCount >= coupon.usageLimit) return (coupon: null, error: 'Coupon usage limit reached');
    if (DateTime.now().isBefore(coupon.validFrom)) return (coupon: null, error: 'Coupon not yet active');
    if (DateTime.now().isAfter(coupon.validUntil)) return (coupon: null, error: 'Coupon has expired');
    if (orderAmount < coupon.minOrderAmount) return (coupon: null, error: 'Minimum order ₹${coupon.minOrderAmount.toInt()} required');
    // Check if this user already used this coupon
    final usedBy = List<String>.from((snapshot.docs.first.data() as Map)['usedBy'] ?? []);
    if (usedBy.contains(userId)) return (coupon: null, error: 'You have already used this coupon');
    return (coupon: coupon, error: null);
  }

  Future<void> applyCoupon(String couponId) async {
    // Intentionally no client-side write: live Firestore rules allow only an
    // admin to update coupons. Record coupon usage from admin/Cloud Function.
  }

  // ── Delivery Tracking ───────────────────────────────────────────────────────
  Stream<Map<String, dynamic>?> getOrderTracking(String orderId) =>
      trackDeliveryPartner(orderId);

  Stream<Map<String, dynamic>?> trackDeliveryPartner(String orderId) {
    return _db
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((s) {
      if (!s.exists) return null;
      final data = s.data()!;
      return {
        'lat': data['deliveryPartnerLat'],
        'lng': data['deliveryPartnerLng'],
        'name': data['deliveryPartnerName'],
        'phone': data['deliveryPartnerPhone'],
        'status': data['status'],
      };
    });
  }
}
