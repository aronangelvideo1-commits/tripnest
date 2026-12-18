/// Central configuration. Values can be overridden at build time:
/// flutter run --dart-define=FIREBASE_API_KEY=xxx --dart-define=DATABASE_URL=https://...
class AppConfig {
  AppConfig._();

  /// Firebase Console > Project settings > General > Web API Key.
  static const String firebaseApiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: "AIzaSyAtVnDLEPOpBSSa4W8yMjGygv1GK-2N2FI",
  );

  /// Firebase Console > Realtime Database > Data tab (URL shown at the top, no trailing slash).
  static const String databaseUrl = String.fromEnvironment(
    'DATABASE_URL',
    defaultValue:
        'https://tripnest-e35f1-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  static const Duration requestTimeout = Duration(seconds: 15);
  static const String currency = 'LKR';

  static bool get isConfigured =>
      !firebaseApiKey.startsWith('YOUR_') &&
      !databaseUrl.contains('YOUR-PROJECT');
}
