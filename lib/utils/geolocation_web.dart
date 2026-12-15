import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Browser geolocation, available on web builds only.
///
/// Resolves to `null` when permission is denied or the request times out.
Future<Map<String, double>?> requestCurrentPosition() async {
  final completer = Completer<Map<String, double>?>();

  web.window.navigator.geolocation.getCurrentPosition(
    (web.GeolocationPosition pos) {
      if (!completer.isCompleted) {
        completer.complete({
          'lat': pos.coords.latitude.toDouble(),
          'lng': pos.coords.longitude.toDouble(),
        });
      }
    }.toJS,
    (web.GeolocationPositionError err) {
      if (!completer.isCompleted) completer.complete(null);
    }.toJS,
  );

  return completer.future.timeout(
    const Duration(seconds: 12),
    onTimeout: () => null,
  );
}
