const functions = require('firebase-functions');
const admin = require('firebase-admin');
const axios = require('axios');

admin.initializeApp();
const db = admin.firestore();

// Razorpay credentials come from function config:
//   firebase functions:config:set razorpay.key_id="rzp_..." razorpay.key_secret="..."
// (or set env vars RAZORPAY_KEY_ID / RAZORPAY_KEY_SECRET).
function creds() {
  const cfg = (functions.config && functions.config().razorpay) || {};
  const keyId = cfg.key_id || process.env.RAZORPAY_KEY_ID;
  const keySecret = cfg.key_secret || process.env.RAZORPAY_KEY_SECRET;
  if (!keyId || !keySecret) {
    throw new functions.https.HttpsError('failed-precondition', 'Razorpay credentials not configured on server');
  }
  return { keyId, keySecret };
}

// Verifies a Razorpay payment by fetching it from Razorpay's API and
// confirming it is captured for the expected amount. Optionally credits the
// wallet server-side so the client never writes balances directly.
exports.verifyRazorpayPayment = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Sign in required');
  }
  const uid = context.auth.uid;
  const { paymentId, amount, purpose } = data || {};
  if (!paymentId || typeof amount !== 'number' || amount <= 0) {
    throw new functions.https.HttpsError('invalid-argument', 'paymentId and positive amount required');
  }

  const { keyId, keySecret } = creds();
  let payment;
  try {
    const res = await axios.get(`https://api.razorpay.com/v1/payments/${paymentId}`, {
      auth: { username: keyId, password: keySecret },
    });
    payment = res.data;
  } catch (e) {
    throw new functions.https.HttpsError('not-found', 'Could not fetch payment from Razorpay');
  }

  if (!payment || payment.status !== 'captured') {
    throw new functions.https.HttpsError('failed-precondition', 'Payment not captured');
  }
  // Razorpay amounts are in smallest currency unit (paise for INR).
  if (Math.round(payment.amount) !== Math.round(amount * 100)) {
    throw new functions.https.HttpsError('failed-precondition', 'Payment amount mismatch');
  }

  if (purpose === 'wallet') {
    const userRef = db.collection('users').doc(uid);
    const txnRef = db.collection('transactions').doc();
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(userRef);
      if (!snap.exists) throw new Error('User profile not found');
      const current = ((snap.data().walletBalance || 0));
      tx.update(userRef, { walletBalance: current + amount });
      tx.set(txnRef, {
        userId: uid,
        amount: amount,
        type: 'credit',
        description: 'Wallet top-up',
        paymentId: paymentId,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
  }

  return { verified: true, paymentId };
});