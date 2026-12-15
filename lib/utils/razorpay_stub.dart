/// Opens the Razorpay checkout and resolves with the payment id, or null if
/// the customer dismisses the modal. Always returns null on non-web platforms.
Future<String?> openRazorpayCheckout({
  required String key,
  required double amount,
  required String name,
  String? email,
  String? phone,
  String description = 'Grocery Order',
}) async {
  return null;
}
