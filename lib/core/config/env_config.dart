import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized environment configuration loaded from `.env`.
class EnvConfig {
  static Future<void> init() async {
    await dotenv.load(fileName: '.env');
  }

  static String read(String key) {
    if (!dotenv.isInitialized) return '';
    return (dotenv.env[key] ?? '').trim();
  }

  static bool isConfigured(String value) =>
      value.isNotEmpty && !value.startsWith('your_');

  static String get geminiApiKey => read('GEMINI_API_KEY');
  static String get cloudflareApiToken => read('CLOUDFLARE_API_TOKEN');
  static String get cloudflareAccountId => read('CLOUDFLARE_ACCOUNT_ID');
  static String get huggingFaceApiKey => read('HUGGINGFACE_API_KEY');
  static String get pollinationsApiKey => read('POLLINATIONS_API_KEY');
  static String get nvidiaApiKey => read('NVIDIA_API_KEY');
}
