import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

/// Wallet balance and top-up operations.
///
/// The balance lives on the user document (`users/{uid}.walletBalance`) so the
/// profile and wallet screens both update from the same realtime stream.
class WalletService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Recent wallet activity for [userId], newest first.
  ///
  /// Deliberately filtered only by `userId` (sorted in Dart) so the query does
  /// not require a composite index that may not exist in an existing project.
  Stream<List<WalletTransaction>> transactions(String userId) {
    return _db
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map(WalletTransaction.fromFirestore).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    });
  }

  /// Credits [amount] to the wallet and records the transaction.
  ///
  /// The balance update and the ledger entry are written atomically, so the
  /// two can never disagree.
  Future<String> topUp({
    required String uid,
    required double amount,
    required String paymentId,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }

    final userRef = _db.collection('users').doc(uid);
    final txnRef = _db.collection('transactions').doc();

    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(userRef);
      if (!snapshot.exists) {
        throw StateError('User profile not found');
      }
      final current =
          ((snapshot.data()?['walletBalance'] ?? 0) as num).toDouble();
      tx.update(userRef, {'walletBalance': current + amount});
      tx.set(txnRef, {
        'userId': uid,
        'amount': amount,
        'type': WalletTransactionType.credit.name,
        'description': 'Wallet top-up',
        'paymentId': paymentId,
        'createdAt': Timestamp.now(),
      });
    });

    return txnRef.id;
  }
}
