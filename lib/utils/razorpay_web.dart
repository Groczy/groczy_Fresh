import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:web/web.dart' as web;

/// Opens the Razorpay checkout and resolves with the payment id, or null if
/// the customer dismisses the modal.
Future<String?> openRazorpayCheckout({
  required String key,
  required double amount,
  required String name,
  String? email,
  String? phone,
  String description = 'Grocery Order',
}) async {
  final completer = Completer<String?>();

  // Razorpay calls these globals from its own script, so they must live on
  // `window` rather than in a closure.
  (web.window as JSObject).setProperty(
    'rzpPaymentSuccess'.toJS,
    ((JSString paymentId) {
      if (!completer.isCompleted) completer.complete(paymentId.toDart);
    }).toJS,
  );
  (web.window as JSObject).setProperty(
    'rzpPaymentDismiss'.toJS,
    (() {
      if (!completer.isCompleted) completer.complete(null);
    }).toJS,
  );

  String clean(String? value) => (value ?? '').replaceAll('"', '');
  final optionsJson = '''{
    "key": "${clean(key)}",
    "amount": ${(amount * 100).round()},
    "currency": "INR",
    "name": "Groczy",
    "description": "${clean(description)}",
    "prefill": {
      "name": "${clean(name)}",
      "email": "${clean(email)}",
      "contact": "${clean(phone)}"
    },
    "theme": { "color": "#2E7D32" }
  }''';

  (web.window as JSObject).callMethod(
    'eval'.toJS,
    '''
      (function() {
        var options = $optionsJson;
        options.handler = function(response) {
          window.rzpPaymentSuccess(response.razorpay_payment_id);
        };
        options.modal = { ondismiss: function() { window.rzpPaymentDismiss(); } };
        var rzp = new Razorpay(options);
        rzp.open();
      })();
    '''.toJS,
  );

  try {
    return await completer.future.timeout(const Duration(minutes: 5));
  } on TimeoutException {
    return null;
  }
}
