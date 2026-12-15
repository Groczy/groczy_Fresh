import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Web phone auth uses RecaptchaVerifier
  Future<ConfirmationResult> sendOtpWeb(String phoneNumber) async {
    return await _auth.signInWithPhoneNumber(phoneNumber);
  }

  Future<UserCredential?> confirmOtp(ConfirmationResult result, String otp) async {
    return await result.confirm(otp);
  }

  Stream<UserModel?> getUserProfileStream(String uid) {
    return _db.collection('users').doc(uid).snapshots().map(
          (s) => s.exists ? UserModel.fromFirestore(s) : null,
        );
  }

  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Future<void> createUserProfile({
    required String uid,
    required String name,
    required String phone,
    String? email,
  }) async {
    final referralCode = _generateReferralCode(name);
    await _db.collection('users').doc(uid).set({
      'name': name,
      'phone': phone,
      'email': email,
      'photoUrl': null,
      'walletBalance': 0.0,
      'loyaltyPoints': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'isActive': true,
      'referralCode': referralCode,
      'totalOrders': 0,
      'defaultAddressId': null,
    });
  }

  Future<void> updateUserProfile({
    required String uid,
    String? name,
    String? email,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (email != null) updates['email'] = email;
    if (updates.isNotEmpty) await _db.collection('users').doc(uid).update(updates);
  }

  // ── Google Auth (Web — uses signInWithPopup) ────────────────────────────────────
  Future<UserCredential?> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile');
    final userCredential = await _auth.signInWithPopup(provider);
    final user = userCredential.user!;
    final doc = await _db.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await createUserProfile(
        uid: user.uid,
        name: user.displayName ?? 'User',
        phone: user.phoneNumber ?? '',
        email: user.email,
      );
    }
    await _db.collection('users').doc(user.uid).update({
      if (user.photoURL != null) 'photoUrl': user.photoURL,
      if (user.email != null) 'email': user.email,
    });
    return userCredential;
  }

  Future<void> signOut() async => await _auth.signOut();

  String _generateReferralCode(String name) {
    final prefix = name.length >= 3
        ? name.substring(0, 3).toUpperCase()
        : name.toUpperCase();
    final suffix = const Uuid().v4().substring(0, 5).toUpperCase();
    return '$prefix$suffix';
  }

  /// Adds or updates [address] on the user's profile.
  ///
  /// The "default" address is exclusive — exactly one address may carry
  /// `isDefault`, and `defaultAddressId` always points at it. When a new
  /// default is chosen the previous one is demoted, and when the current
  /// default is edited without keeping the flag another address is promoted
  /// so the account never ends up without one.
  Future<void> saveAddress(
    String uid,
    AddressModel address, {
    bool makeDefault = false,
  }) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data() ?? <String, dynamic>{};

    final existing = (data['addresses'] as List<dynamic>? ?? [])
        .map((a) => AddressModel.fromMap(Map<String, dynamic>.from(a as Map)))
        .toList();

    final addressId =
        address.id.isNotEmpty ? address.id : const Uuid().v4();
    final previousDefaultId = data['defaultAddressId'] as String?;

    // Replace an existing entry or append a new one.
    final others =
        existing.where((a) => a.id != addressId).toList();

    String? defaultId;
    if (makeDefault) {
      defaultId = addressId;
    } else if (previousDefaultId != null &&
        previousDefaultId != addressId &&
        others.any((a) => a.id == previousDefaultId)) {
      defaultId = previousDefaultId;
    } else if (others.isNotEmpty) {
      // The previous default was this address (or was removed) — promote
      // another one so exactly one address stays selected.
      defaultId = others.first.id;
    }

    final addresses = <AddressModel>[
      ...others.map((a) => a.copyWith(isDefault: a.id == defaultId)),
      address.copyWith(id: addressId, isDefault: addressId == defaultId),
    ];

    await _db.collection('users').doc(uid).update({
      'addresses': addresses.map((a) => a.toMap()).toList(),
      'defaultAddressId': defaultId,
    });
  }

  /// Backwards-compatible wrapper around [saveAddress] for new addresses.
  Future<void> addAddress(String uid, AddressModel address) async {
    await saveAddress(uid, address, makeDefault: address.isDefault);
  }

  Future<void> deleteAddress(String uid, String addressId) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data() ?? <String, dynamic>{};

    final remaining = (data['addresses'] as List<dynamic>? ?? [])
        .map((a) => AddressModel.fromMap(Map<String, dynamic>.from(a as Map)))
        .where((a) => a.id != addressId)
        .toList();

    final previousDefaultId = data['defaultAddressId'] as String?;
    final String? newDefaultId;
    if (remaining.isEmpty) {
      newDefaultId = null;
    } else if (previousDefaultId != null &&
        previousDefaultId != addressId &&
        remaining.any((a) => a.id == previousDefaultId)) {
      newDefaultId = previousDefaultId;
    } else {
      newDefaultId = remaining.first.id;
    }

    await _db.collection('users').doc(uid).update({
      'addresses': remaining
          .map((a) => a.copyWith(isDefault: a.id == newDefaultId).toMap())
          .toList(),
      'defaultAddressId': newDefaultId,
    });
  }

  Future<void> setDefaultAddress(String uid, String addressId) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data() ?? <String, dynamic>{};

    final addresses = (data['addresses'] as List<dynamic>? ?? [])
        .map((a) => AddressModel.fromMap(Map<String, dynamic>.from(a as Map)))
        .map((a) => a.copyWith(isDefault: a.id == addressId))
        .toList();

    await _db.collection('users').doc(uid).update({
      'addresses': addresses.map((a) => a.toMap()).toList(),
      'defaultAddressId': addressId,
    });
  }
}
