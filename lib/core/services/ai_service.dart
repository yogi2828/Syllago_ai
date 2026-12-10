import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syllago_ai/core/config/env_config.dart';
import 'package:syllago_ai/core/constants/app_constants.dart';

final aiServiceProvider = Provider<AiService>((ref) {
  return AiService();
});

class AiService {
  late final String _apiKey;
  late final GenerativeModel _model;
  late final GenerativeModel _visionModel;

  AiService() {
    _apiKey = EnvConfig.geminiApiKey;
    _model = GenerativeModel(
      model: AppConstants.geminiApiModel,
      apiKey: _apiKey,
    );
    _visionModel = GenerativeModel(
      model: AppConstants.geminiApiModel,
      apiKey: _apiKey,
    );
  }

  bool get hasApiKey => EnvConfig.isConfigured(_apiKey);

  GenerativeModel get model => _model;
  GenerativeModel get visionModel => _visionModel;

  ChatSession startChat() {
    return _model.startChat();
  }
}
