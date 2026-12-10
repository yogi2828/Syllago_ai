/// Application-wide constants and default settings.
class AppConstants {
  static const String appName = 'Syllago AI';
  static const String appVersion = '1.0.0';

  // AI Model Configuration
  static const String geminiApiModel = 'gemini-3.1-flash-lite';

  // Local Storage Keys
  static const String themeKey = 'app_theme_mode';
  static const String firstLaunchKey = 'is_first_launch';

  // HTTP Timeouts (milliseconds)
  static const int connectionTimeout = 30000;
  static const int receiveTimeout = 30000;
}
