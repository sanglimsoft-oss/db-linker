class AppConstants {
  AppConstants._();

  static const String appName = 'DB Linker';
  static const String hiveBoxName = 'connections';

  // Query & pagination
  static const int queryDefaultLimit = 50;
  static const int chatMaxMessages = 200;
  static const int shellMaxEntries = 500;
  static const int shellMaxHistory = 200;

  // Table formatting
  static const int tableColumnMaxWidth = 40;
  static const double dataCellMaxWidth = 280;

  // Cache TTL
  static const Duration specCacheTtl = Duration(minutes: 10);
  static const Duration shellCacheTtl = Duration(minutes: 5);

  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 60);
  static const Duration embeddingReceiveTimeout = Duration(seconds: 30);

  // UI
  static const double borderRadiusSmall = 8;
  static const double borderRadiusMedium = 12;
  static const double borderRadiusLarge = 16;
}
