// Conditional bridge so the Razorpay checkout (JavaScript interop) is only
// compiled on the web. The stub keeps the rest of the app VM-testable.
export 'razorpay_stub.dart' if (dart.library.js_interop) 'razorpay_web.dart';
