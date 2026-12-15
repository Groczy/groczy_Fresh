import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─── User Model ───────────────────────────────────────────────────────────────
class UserModel {
  final String uid;
  final String name;
  final String phone;
  final String? email;
  final String? photoUrl;
  String? get profileImage => photoUrl;
  final List<AddressModel> addresses;
  final String? defaultAddressId;
  final double walletBalance;
  final int loyaltyPoints;
  final DateTime createdAt;
  final bool isActive;
  final String? fcmToken;
  final String referralCode;
  final int totalOrders;
  final int totalReferrals;

  UserModel({
    required this.uid,
    required this.name,
    required this.phone,
    this.email,
    this.photoUrl,
    this.addresses = const [],
    this.defaultAddressId,
    this.walletBalance = 0.0,
    this.loyaltyPoints = 0,
    required this.createdAt,
    this.isActive = true,
    this.fcmToken,
    required this.referralCode,
    this.totalOrders = 0,
    this.totalReferrals = 0,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      email: data['email'],
      photoUrl: data['photoUrl'],
      walletBalance: (data['walletBalance'] ?? 0).toDouble(),
      loyaltyPoints: (data['loyaltyPoints'] ?? 0).toInt(),
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      isActive: data['isActive'] ?? true,
      fcmToken: data['fcmToken'],
      referralCode: data['referralCode'] ?? '',
      totalOrders: (data['totalOrders'] ?? 0).toInt(),
      totalReferrals: (data['totalReferrals'] ?? 0).toInt(),
      defaultAddressId: data['defaultAddressId'],
      addresses: (data['addresses'] as List<dynamic>? ?? [])
          .map((a) => AddressModel.fromMap(a as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'email': email,
    'photoUrl': photoUrl,
    'walletBalance': walletBalance,
    'loyaltyPoints': loyaltyPoints,
    'createdAt': Timestamp.fromDate(createdAt),
    'isActive': isActive,
    'fcmToken': fcmToken,
    'referralCode': referralCode,
    'totalOrders': totalOrders,
    'totalReferrals': totalReferrals,
    'defaultAddressId': defaultAddressId,
  };
}

// ─── Address Model ────────────────────────────────────────────────────────────
class AddressModel {
  final String id;
  final String label; // Home, Work, Other
  final String fullAddress;
  final String? landmark;
  final String city;
  final String state;
  final String pincode;
  final String name;
  final String contact;
  final double latitude;
  final double longitude;
  final bool isDefault;
  String get addressLine1 => fullAddress;

  AddressModel({
    required this.id,
    required this.label,
    required this.fullAddress,
    this.landmark,
    required this.city,
    required this.state,
    required this.pincode,
    this.name = '',
    this.contact = '',
    required this.latitude,
    required this.longitude,
    this.isDefault = false,
  });

  factory AddressModel.fromMap(Map<String, dynamic> data) => AddressModel(
    id: data['id'] ?? '',
    label: data['label'] ?? 'Home',
    fullAddress: data['fullAddress'] ?? '',
    landmark: data['landmark'],
    city: data['city'] ?? '',
    state: data['state'] ?? '',
    pincode: data['pincode'] ?? '',
    name: data['name'] ?? '',
    contact: data['contact'] ?? '',
    latitude: (data['latitude'] ?? 0).toDouble(),
    longitude: (data['longitude'] ?? 0).toDouble(),
    isDefault: data['isDefault'] ?? false,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'label': label,
    'fullAddress': fullAddress,
    'landmark': landmark,
    'city': city,
    'state': state,
    'pincode': pincode,
    'name': name,
    'contact': contact,
    'latitude': latitude,
    'longitude': longitude,
    'isDefault': isDefault,
  };

  /// Returns a copy with the given fields replaced.
  ///
  /// Used when the "default" address changes: exactly one address may carry
  /// [isDefault], so the flag is rewritten across the whole list.
  AddressModel copyWith({
    String? id,
    String? label,
    String? fullAddress,
    String? landmark,
    String? city,
    String? state,
    String? pincode,
    String? name,
    String? contact,
    double? latitude,
    double? longitude,
    bool? isDefault,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      fullAddress: fullAddress ?? this.fullAddress,
      landmark: landmark ?? this.landmark,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      name: name ?? this.name,
      contact: contact ?? this.contact,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

// ─── Category Model ───────────────────────────────────────────────────────────
class CategoryModel {
  final String id;
  final String name;
  final String imageUrl;
  final String iconUrl;
  final int sortOrder;
  final bool isActive;
  final Color? color;
  final int productCount;

  CategoryModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.iconUrl,
    required this.sortOrder,
    this.isActive = true,
    this.color,
    this.productCount = 0,
  });

  factory CategoryModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CategoryModel(
      id: doc.id,
      name: data['name'] ?? '',
      imageUrl: data['banner_image'] ?? data['imageUrl'] ?? '',
      iconUrl: data['icon'] ?? data['iconUrl'] ?? '',
      sortOrder: data['display_order'] ?? data['sortOrder'] ?? 0,
      isActive: data['is_active'] ?? data['isActive'] ?? true,
      productCount: data['productCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'imageUrl': imageUrl,
    'iconUrl': iconUrl,
    'sortOrder': sortOrder,
    'isActive': isActive,
    'productCount': productCount,
  };
}

// ─── Notification Model ───────────────────────────────────────────────────────
class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String type; // general, offer, alert
  final String? imageUrl;
  final String? offerCode;
  final String? productId;
  final DateTime createdAt;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.imageUrl,
    this.offerCode,
    this.productId,
    required this.createdAt,
    this.isRead = false,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      type: data['type'] ?? 'general',
      imageUrl: data['imageUrl'],
      offerCode: data['offerCode'],
      productId: data['productId'] ?? data['link'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}

// ─── Product Model ────────────────────────────────────────────────────────────
class ProductModel {
  final String id;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName;
  final List<String> imageUrls;
  final double price;
  final double? mrp;
  final double? discountPercent;
  final String unit; // kg, g, piece, litre, ml, dozen
  final double unitValue; // 500 (for 500g), 1 (for 1kg)
  final List<ProductVariant> variants;
  final bool isAvailable;
  final bool isFeatured;
  final bool isOrganic;
  final double rating;
  final int reviewCount;
  final int soldCount;
  final int stockQuantity;
  final String? brand;
  final List<String> tags;
  final NutritionInfo? nutrition;
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.imageUrls,
    required this.price,
    this.mrp,
    this.discountPercent,
    required this.unit,
    required this.unitValue,
    this.variants = const [],
    this.isAvailable = true,
    this.isFeatured = false,
    this.isOrganic = false,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.soldCount = 0,
    this.stockQuantity = 0,
    this.brand,
    this.tags = const [],
    this.nutrition,
    required this.createdAt,
  });

  double get effectiveDiscount {
    if (mrp != null && mrp! > price) {
      return ((mrp! - price) / mrp! * 100);
    }
    return discountPercent ?? 0;
  }

  bool get hasDiscount => effectiveDiscount > 0;

  /// Sold out = marked unavailable or no stock left. Sold-out products are
  /// hidden from every customer-facing list (Home, Category, Search,
  /// Wishlist) — see [hideSoldOut] and ProductService.
  bool get isSoldOut => !isAvailable || stockQuantity <= 0;

  /// Drops sold-out products from [items], preserving order. This is the
  /// single filter used by ProductService streams and by ProductGrid, so a
  /// sold-out product can never reach a product card.
  static List<ProductModel> hideSoldOut(Iterable<ProductModel> items) =>
      items.where((p) => !p.isSoldOut).toList();

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    // Support both snake_case (Firestore) and camelCase field names
    final imageUrls = List<String>.from(
      data['images'] ?? data['imageUrls'] ?? [],
    );
    final price = (data['price'] ?? 0).toDouble();
    final discountPrice = (data['discount_price'] ?? data['discountPercent'])?.toDouble();
    // Firestore: price = MRP, discount_price = selling price
    final sellingPrice = discountPrice != null && discountPrice > 0 ? discountPrice : price;
    final mrpPrice = discountPrice != null && discountPrice > 0 ? price : null;
    final discountPercent = mrpPrice != null && mrpPrice > sellingPrice
        ? ((mrpPrice - sellingPrice) / mrpPrice * 100)
        : null;
    return ProductModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      categoryId: data['category_id'] ?? data['categoryId'] ?? '',
      categoryName: data['categoryName'] ?? '',
      imageUrls: imageUrls,
      price: sellingPrice,
      mrp: mrpPrice,
      discountPercent: discountPercent,
      unit: data['unit'] ?? 'kg',
      unitValue: double.tryParse(data['unitValue']?.toString() ?? '1') ?? 1.0,
      isAvailable: data['is_available'] ?? data['isAvailable'] ?? true,
      isFeatured: data['is_featured'] ?? data['isFeatured'] ?? false,
      isOrganic: data['isOrganic'] ?? false,
      rating: (data['rating'] ?? 0).toDouble(),
      reviewCount: data['total_reviews'] ?? data['reviewCount'] ?? 0,
      soldCount: (data['sold_count'] ??
              data['soldCount'] ??
              data['total_sold'] ??
              data['sales_count'] ??
              data['total_sales'] ??
              data['units_sold'] ??
              0)
          .toInt(),
      stockQuantity: data['stock_quantity'] ?? data['stockQuantity'] ?? data['stock'] ?? 0,
      brand: data['brand'],
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: data['created_at'] != null
          ? (data['created_at'] as Timestamp).toDate()
          : data['createdAt'] != null
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
      variants: (data['variants'] as List<dynamic>? ?? [])
          .map((v) => ProductVariant.fromMap(v))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'imageUrls': imageUrls,
    'price': price,
    'mrp': mrp,
    'discountPercent': discountPercent,
    'unit': unit,
    'unitValue': unitValue,
    'isAvailable': isAvailable,
    'isFeatured': isFeatured,
    'isOrganic': isOrganic,
    'rating': rating,
    'reviewCount': reviewCount,
    'soldCount': soldCount,
    'stockQuantity': stockQuantity,
    'brand': brand,
    'tags': tags,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class ProductVariant {
  final String id;
  final String name; // 500g, 1kg, 2kg
  final double price;
  final double? mrp;
  final int stock;

  ProductVariant({
    required this.id,
    required this.name,
    required this.price,
    this.mrp,
    required this.stock,
  });

  factory ProductVariant.fromMap(Map<String, dynamic> data) => ProductVariant(
    id: data['id'] ?? '',
    name: data['name'] ?? '',
    price: (data['price'] ?? 0).toDouble(),
    mrp: data['mrp']?.toDouble(),
    stock: data['stock'] ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'price': price,
    'mrp': mrp,
    'stock': stock,
  };
}

class NutritionInfo {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;

  NutritionInfo({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  factory NutritionInfo.fromMap(Map<String, dynamic> data) => NutritionInfo(
    calories: (data['calories'] ?? 0).toDouble(),
    protein: (data['protein'] ?? 0).toDouble(),
    carbs: (data['carbs'] ?? 0).toDouble(),
    fat: (data['fat'] ?? 0).toDouble(),
    fiber: (data['fiber'] ?? 0).toDouble(),
  );
}

// ─── Cart Model ───────────────────────────────────────────────────────────────
class CartItem {
  final String productId;
  final String productName;
  final String imageUrl;
  final double price;
  final double? mrp;
  final String unit;
  final double unitValue;
  int quantity;
  final String? variantId;
  final String? variantName;
  final bool isFreeItem;

  CartItem({
    required this.productId,
    required this.productName,
    required this.imageUrl,
    required this.price,
    this.mrp,
    required this.unit,
    required this.unitValue,
    required this.quantity,
    this.variantId,
    this.variantName,
    this.isFreeItem = false,
  });

  double get totalPrice => price * quantity;
  double get totalMrp => (mrp ?? price) * quantity;
  double get savings => totalMrp - totalPrice;
  String get productImage => imageUrl;
  String get selectedVariant => variantName ?? '${unitValue.toInt()}$unit';

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'productName': productName,
    'imageUrl': imageUrl,
    'price': price,
    'mrp': mrp,
    'unit': unit,
    'unitValue': unitValue,
    'quantity': quantity,
    'variantId': variantId,
    'variantName': variantName,
    'isFreeItem': isFreeItem,
  };

  factory CartItem.fromMap(Map<String, dynamic> data) => CartItem(
    productId: data['productId'] ?? '',
    productName: data['productName'] ?? '',
    imageUrl: data['imageUrl'] ?? '',
    price: (data['price'] ?? 0).toDouble(),
    mrp: data['mrp']?.toDouble(),
    unit: data['unit'] ?? '',
    unitValue: (data['unitValue'] ?? 1).toDouble(),
    quantity: data['quantity'] ?? 1,
    variantId: data['variantId'],
    variantName: data['variantName'],
    isFreeItem: data['isFreeItem'] ?? false,
  );
}

// ─── Order Model ──────────────────────────────────────────────────────────────
enum OrderStatus {
  pending,
  placed,
  confirmed,
  packing,
  packed,
  outForDelivery,
  delivered,
  cancelled,
  refunded
}

class OrderModel {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final List<CartItem> items;
  final AddressModel deliveryAddress;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double walletUsed;
  final double grandTotal;
  final OrderStatus status;
  final String paymentMethod; // cod, online, wallet
  final String? paymentId;
  final bool isPaid;
  final String? deliveryPartnerId;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;
  final DateTime createdAt;
  final DateTime? estimatedDelivery;
  final DateTime? deliveredAt;
  final String? cancellationReason;
  final String? cancelledBy;
  final String? couponCode;
  final List<OrderStatusUpdate> statusHistory;
  final String? specialInstructions;
  final double? deliveryPartnerLat;
  final double? deliveryPartnerLng;
  final String? deliveryOtp;
  final int? partnerRating;
  final String? partnerRatingComment;

  double get totalAmount => grandTotal;

  OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.items,
    required this.deliveryAddress,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.walletUsed,
    required this.grandTotal,
    required this.status,
    required this.paymentMethod,
    this.paymentId,
    this.isPaid = false,
    this.deliveryPartnerId,
    this.deliveryPartnerName,
    this.deliveryPartnerPhone,
    required this.createdAt,
    this.estimatedDelivery,
    this.deliveredAt,
    this.cancellationReason,
    this.cancelledBy,
    this.couponCode,
    this.statusHistory = const [],
    this.specialInstructions,
    this.deliveryPartnerLat,
    this.deliveryPartnerLng,
    this.deliveryOtp,
    this.partnerRating,
    this.partnerRatingComment,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userPhone: data['userPhone'] ?? '',
      items: (data['items'] as List<dynamic>? ?? [])
          .map((i) => CartItem.fromMap(i))
          .toList(),
      deliveryAddress: AddressModel.fromMap(data['deliveryAddress'] ?? {}),
      subtotal: (data['subtotal'] ?? 0).toDouble(),
      deliveryFee: (data['deliveryFee'] ?? 0).toDouble(),
      discount: (data['discount'] ?? 0).toDouble(),
      walletUsed: (data['walletUsed'] ?? 0).toDouble(),
      grandTotal: (data['grandTotal'] ?? 0).toDouble(),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => OrderStatus.pending,
      ),
      paymentMethod: data['paymentMethod'] ?? 'cod',
      paymentId: data['paymentId'],
      isPaid: data['isPaid'] ?? false,
      deliveryPartnerId: data['deliveryPartnerId'],
      deliveryPartnerName: data['deliveryPartnerName'],
      deliveryPartnerPhone: data['deliveryPartnerPhone'],
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      estimatedDelivery: data['estimatedDelivery'] != null
          ? (data['estimatedDelivery'] as Timestamp).toDate()
          : null,
      deliveredAt: data['deliveredAt'] != null
          ? (data['deliveredAt'] as Timestamp).toDate()
          : null,
      cancellationReason: data['cancellationReason'],
      cancelledBy: data['cancelledBy'],
      couponCode: data['couponCode'],
      specialInstructions: data['specialInstructions'],
      deliveryPartnerLat: data['deliveryPartnerLat']?.toDouble(),
      deliveryPartnerLng: data['deliveryPartnerLng']?.toDouble(),
      deliveryOtp: data['deliveryOtp'] as String?,
      partnerRating: data['partnerRating'] as int?,
      partnerRatingComment: data['partnerRatingComment'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'userName': userName,
    'userPhone': userPhone,
    'items': items.map((i) => i.toMap()).toList(),
    'deliveryAddress': deliveryAddress.toMap(),
    'subtotal': subtotal,
    'deliveryFee': deliveryFee,
    'discount': discount,
    'walletUsed': walletUsed,
    'grandTotal': grandTotal,
    'status': status.name,
    'paymentMethod': paymentMethod,
    'paymentId': paymentId,
    'isPaid': isPaid,
    'deliveryPartnerId': deliveryPartnerId,
    'deliveryPartnerName': deliveryPartnerName,
    'deliveryPartnerPhone': deliveryPartnerPhone,
    'createdAt': Timestamp.fromDate(createdAt),
    'estimatedDelivery': estimatedDelivery != null
        ? Timestamp.fromDate(estimatedDelivery!)
        : null,
    'couponCode': couponCode,
    'specialInstructions': specialInstructions,
  };
}

class OrderStatusUpdate {
  final OrderStatus status;
  final DateTime timestamp;
  final String? message;

  OrderStatusUpdate({
    required this.status,
    required this.timestamp,
    this.message,
  });

  factory OrderStatusUpdate.fromMap(Map<String, dynamic> data) =>
      OrderStatusUpdate(
        status: OrderStatus.values.firstWhere(
          (e) => e.name == data['status'],
          orElse: () => OrderStatus.pending,
        ),
        timestamp: data['timestamp'] != null ? (data['timestamp'] as Timestamp).toDate() : DateTime.now(),
        message: data['message'],
      );
}

// ─── Delivery Partner Model ───────────────────────────────────────────────────
class DeliveryPartnerModel {
  final String id;
  final String name;
  final String phone;
  final String? photoUrl;
  final String vehicleType; // bike, cycle, scooter
  final String vehicleNumber;
  final bool isOnline;
  final bool isAvailable;
  final double currentLat;
  final double currentLng;
  final double rating;
  final int totalDeliveries;
  final double totalEarnings;
  final String? currentOrderId;
  final DateTime createdAt;
  final bool isVerified;
  final String? fcmToken;

  DeliveryPartnerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.photoUrl,
    required this.vehicleType,
    required this.vehicleNumber,
    this.isOnline = false,
    this.isAvailable = true,
    required this.currentLat,
    required this.currentLng,
    this.rating = 0.0,
    this.totalDeliveries = 0,
    this.totalEarnings = 0.0,
    this.currentOrderId,
    required this.createdAt,
    this.isVerified = false,
    this.fcmToken,
  });

  factory DeliveryPartnerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DeliveryPartnerModel(
      id: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      photoUrl: data['photoUrl'],
      vehicleType: data['vehicleType'] ?? 'bike',
      vehicleNumber: data['vehicleNumber'] ?? '',
      isOnline: data['isOnline'] ?? false,
      isAvailable: data['isAvailable'] ?? true,
      currentLat: (data['currentLat'] ?? 0).toDouble(),
      currentLng: (data['currentLng'] ?? 0).toDouble(),
      rating: (data['rating'] ?? 0).toDouble(),
      totalDeliveries: data['totalDeliveries'] ?? 0,
      totalEarnings: (data['totalEarnings'] ?? 0).toDouble(),
      currentOrderId: data['currentOrderId'],
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      isVerified: data['isVerified'] ?? false,
      fcmToken: data['fcmToken'],
    );
  }
}

// ─── Coupon Model ─────────────────────────────────────────────────────────────
class CouponModel {
  final String id;
  final String code;
  final String description;
  final String type; // flat, percent
  final double value;
  final double? maxDiscount;
  final double minOrderAmount;
  final int usageLimit;
  final int usedCount;
  final DateTime validFrom;
  final DateTime validUntil;
  final bool isActive;
  final List<String>? applicableCategories;

  CouponModel({
    required this.id,
    required this.code,
    required this.description,
    required this.type,
    required this.value,
    this.maxDiscount,
    required this.minOrderAmount,
    required this.usageLimit,
    required this.usedCount,
    required this.validFrom,
    required this.validUntil,
    this.isActive = true,
    this.applicableCategories,
  });

  bool get isValid =>
      isActive &&
      usedCount < usageLimit &&
      DateTime.now().isAfter(validFrom) &&
      DateTime.now().isBefore(validUntil);

  double calculateDiscount(double orderAmount) {
    if (!isValid || orderAmount < minOrderAmount) return 0;
    if (type == 'flat') return value;
    final discount = orderAmount * value / 100;
    return maxDiscount != null ? discount.clamp(0, maxDiscount!) : discount;
  }

  static DateTime _toDate(dynamic v, DateTime fallback) {
    if (v == null) return fallback;
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.tryParse(v) ?? fallback;
    return fallback;
  }

  factory CouponModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final usageLimit = (data['usageLimit'] ?? data['maxUsage'] ?? 999999) as int;
    return CouponModel(
      id: doc.id,
      code: (data['code'] ?? '').toString().trim(),
      description: data['description'] ?? '',
      type: (data['type'] ?? 'flat').toString().toLowerCase(),
      value: (data['value'] ?? 0).toDouble(),
      maxDiscount: data['maxDiscount']?.toDouble(),
      minOrderAmount: (data['minOrderValue'] ?? data['minOrderAmount'] ?? 0).toDouble(),
      usageLimit: usageLimit,
      usedCount: (data['usedCount'] ?? 0) as int,
      validFrom: _toDate(data['validFrom'], DateTime(2000)),
      validUntil: _toDate(data['expiryDate'] ?? data['validUntil'], DateTime(2099)),
      isActive: data['isActive'] ?? true,
    );
  }
}

// ─── Banner Model ─────────────────────────────────────────────────────────────
class BannerModel {
  final String id;
  final String imageUrl;
  final String? title;
  final String? subtitle;
  final String? actionType; // category, product, offer, url
  final String? actionValue;
  final int sortOrder;
  final bool isActive;

  BannerModel({
    required this.id,
    required this.imageUrl,
    this.title,
    this.subtitle,
    this.actionType,
    this.actionValue,
    required this.sortOrder,
    this.isActive = true,
  });

  factory BannerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BannerModel(
      id: doc.id,
      imageUrl: data['imageUrl'] ?? '',
      title: data['title'],
      subtitle: data['subtitle'],
      actionType: data['actionType'],
      actionValue: data['actionValue'],
      sortOrder: data['sortOrder'] ?? 0,
      isActive: data['isActive'] ?? true,
    );
  }
}

// ─── Wallet Transaction Model ────────────────────────────────────────────────
enum WalletTransactionType { credit, debit, refund, cashback, referral }

class WalletTransaction {
  final String id;
  final double amount;
  final WalletTransactionType type;
  final String description;
  final String? orderId;
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.description,
    this.orderId,
    required this.createdAt,
  });

  bool get isCredit => type == WalletTransactionType.credit ||
      type == WalletTransactionType.refund ||
      type == WalletTransactionType.cashback ||
      type == WalletTransactionType.referral;

  factory WalletTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WalletTransaction(
      id: doc.id,
      amount: (data['amount'] ?? 0).toDouble(),
      type: WalletTransactionType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => WalletTransactionType.credit,
      ),
      description: data['description'] ?? '',
      orderId: data['orderId'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'amount': amount,
    'type': type.name,
    'description': description,
    'orderId': orderId,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

// ─── Referral Model ──────────────────────────────────────────────────────────
enum ReferralStatus { pending, completed }

class ReferralModel {
  final String id;
  final String referrerId;
  final String referredUserId;
  final String referredUserName;
  final ReferralStatus status;
  final bool rewardGiven;
  final DateTime createdAt;
  final DateTime? completedAt;

  ReferralModel({
    required this.id,
    required this.referrerId,
    required this.referredUserId,
    required this.referredUserName,
    required this.status,
    required this.rewardGiven,
    required this.createdAt,
    this.completedAt,
  });

  factory ReferralModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ReferralModel(
      id: doc.id,
      referrerId: d['referrerId'] ?? '',
      referredUserId: d['referredUserId'] ?? '',
      referredUserName: d['referredUserName'] ?? 'User',
      status: ReferralStatus.values.firstWhere(
        (e) => e.name == d['status'],
        orElse: () => ReferralStatus.pending,
      ),
      rewardGiven: d['rewardGiven'] ?? false,
      createdAt: d['createdAt'] != null ? (d['createdAt'] as Timestamp).toDate() : DateTime.now(),
      completedAt: d['completedAt'] != null ? (d['completedAt'] as Timestamp).toDate() : null,
    );
  }
}

// ─── Review Model ─────────────────────────────────────────────────────────────
class ReviewModel {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final double rating;
  final String? comment;
  final List<String> images;
  final DateTime createdAt;
  final bool isVerifiedPurchase;

  ReviewModel({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    required this.rating,
    this.comment,
    this.images = const [],
    required this.createdAt,
    this.isVerifiedPurchase = false,
  });

  factory ReviewModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReviewModel(
      id: doc.id,
      productId: data['productId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      userPhoto: data['userPhoto'],
      rating: (data['rating'] ?? 0).toDouble(),
      comment: data['comment'],
      images: List<String>.from(data['images'] ?? []),
      createdAt: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      isVerifiedPurchase: data['isVerifiedPurchase'] ?? false,
    );
  }
}
