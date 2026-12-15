/// Non-web platforms have no browser geolocation API.
///
/// `flutter test` runs on the Dart VM, so this stub keeps the widget tree
/// compilable there instead of pulling in `package:web`.
Future<Map<String, double>?> requestCurrentPosition() async => null;
