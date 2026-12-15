import 'geolocation_stub.dart'
    if (dart.library.js_interop) 'geolocation_web.dart' as impl;

/// Reads the browser's current position.
///
/// Returns `null` when the location is unavailable, the user denies the
/// permission, or the request times out. The web implementation is only
/// compiled for web builds — on every other platform (including the Dart VM
/// used by `flutter test`) the stub is used instead.
Future<Map<String, double>?> requestCurrentPosition() {
  return impl.requestCurrentPosition();
}
