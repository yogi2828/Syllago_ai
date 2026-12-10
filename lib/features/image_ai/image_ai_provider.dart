import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'package:syllago_ai/core/config/env_config.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:syllago_ai/core/theme/theme_controller.dart';

// --- Presets ---
class ImageAspectPreset {
  final String label;
  final int width;
  final int height;

  const ImageAspectPreset(this.label, this.width, this.height);

  double get ratio => width / height;
}

const List<ImageAspectPreset> imageAspectPresets = [
  ImageAspectPreset('1:1', 768, 768),
  ImageAspectPreset('16:9', 896, 512),
  ImageAspectPreset('9:16', 512, 896),
  ImageAspectPreset('HD', 1024, 1024),
];

const List<({String label, String prompt})> inspirationPrompts = [
  (
    label: 'Cyberpunk Tokyo',
    prompt: 'Cyberpunk Tokyo street at night in glowing neon rain, cinematic lighting, ultra detailed',
  ),
  (
    label: '3D Astronaut',
    prompt: 'Cute 3D astronaut floating among pastel planets and stars, Pixar render style, soft rim light',
  ),
  (
    label: 'Minimalist Logo',
    prompt: 'Minimalist geometric owl emblem logo on clean dark background, modern vector aesthetic',
  ),
  (
    label: 'Cozy Study Desk',
    prompt: 'Cozy sunlit study desk with laptop, warm coffee mug, plants and glowing bookshelf, lo-fi aesthetic',
  ),
];

const List<({String name, IconData icon})> styleOptions = [
  (name: 'None', icon: Icons.blur_off_rounded),
  (name: 'Photorealistic', icon: Icons.camera_rounded),
  (name: 'Anime', icon: Icons.auto_awesome_rounded),
  (name: 'Cyberpunk', icon: Icons.electric_bolt_rounded),
  (name: '3D Render', icon: Icons.view_in_ar_rounded),
  (name: 'Digital Art', icon: Icons.brush_rounded),
  (name: 'Oil Painting', icon: Icons.palette_rounded),
];

const List<({String label, String prompt, IconData icon})> visionPresets = [
  (
    label: 'Extract Text',
    prompt: 'Extract all visible text cleanly preserving structure and formatting in markdown.',
    icon: Icons.text_fields_rounded,
  ),
  (
    label: 'Explain Diagram',
    prompt: 'Explain this diagram or chart step-by-step in clear, easy-to-follow markdown bullets.',
    icon: Icons.account_tree_rounded,
  ),
  (
    label: 'Solve Problem',
    prompt: 'Read the question or problem in this image and provide a clear step-by-step solution.',
    icon: Icons.calculate_rounded,
  ),
  (
    label: 'Summarize',
    prompt: 'Summarize the key concepts and important notes from this image concisely.',
    icon: Icons.summarize_rounded,
  ),
];

// --- Vision Analysis State ---
class ImageAnalysisState {
  final Uint8List? imageBytes;
  final bool isLoading;
  final String? resultText;

  const ImageAnalysisState({
    this.imageBytes,
    this.isLoading = false,
    this.resultText,
  });

  ImageAnalysisState copyWith({
    Uint8List? imageBytes,
    bool? isLoading,
    String? resultText,
  }) {
    return ImageAnalysisState(
      imageBytes: imageBytes ?? this.imageBytes,
      isLoading: isLoading ?? this.isLoading,
      resultText: resultText ?? this.resultText,
    );
  }
}

class ImageAnalysisNotifier extends Notifier<ImageAnalysisState> {
  final ImagePicker _picker = ImagePicker();

  @override
  ImageAnalysisState build() => const ImageAnalysisState();

  Future<void> pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        state = state.copyWith(imageBytes: bytes, resultText: null);
      }
    } catch (e) {
      state = state.copyWith(resultText: 'Error picking image: $e');
    }
  }

  void setImageBytes(Uint8List bytes) {
    state = ImageAnalysisState(imageBytes: bytes);
  }

  void clearImage() {
    state = const ImageAnalysisState();
  }

  Future<void> analyzeImage(AiService aiService, String prompt) async {
    if (state.imageBytes == null) return;
    if (!aiService.hasApiKey) {
      state = state.copyWith(
        isLoading: false,
        resultText: 'Gemini API key is not configured. Add `GEMINI_API_KEY` to `.env` and restart.',
      );
      return;
    }

    state = state.copyWith(isLoading: true, resultText: null);
    try {
      final model = aiService.visionModel;
      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', state.imageBytes!),
        ])
      ];
      final response = await model.generateContent(content);
      state = state.copyWith(
        isLoading: false,
        resultText: response.text ?? 'No result returned from AI.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        resultText: 'Error analyzing image: $e',
      );
    }
  }
}

final imageAnalysisProvider = NotifierProvider<ImageAnalysisNotifier, ImageAnalysisState>(() {
  return ImageAnalysisNotifier();
});

// --- Generation State ---
class GeneratedImageItem {
  final Uint8List bytes;
  final String prompt;
  final String style;
  final String aspectRatio;
  final String? imageUrl;
  final String? providerLabel;
  final DateTime createdAt;

  const GeneratedImageItem({
    required this.bytes,
    required this.prompt,
    required this.style,
    required this.aspectRatio,
    this.imageUrl,
    this.providerLabel,
    required this.createdAt,
  });
}

class ImageGenState {
  final bool isLoading;
  final Uint8List? imageBytes;
  final String? imageUrl;
  final String? providerLabel;
  final String? lastPrompt;
  final String selectedStyle;
  final String selectedAspect;
  final int cooldownSeconds;
  final List<GeneratedImageItem> history;
  final String? error;

  const ImageGenState({
    this.isLoading = false,
    this.imageBytes,
    this.imageUrl,
    this.providerLabel,
    this.lastPrompt,
    this.selectedStyle = 'None',
    this.selectedAspect = '1:1',
    this.cooldownSeconds = 0,
    this.history = const [],
    this.error,
  });

  ImageGenState copyWith({
    bool? isLoading,
    Uint8List? imageBytes,
    bool clearImage = false,
    String? imageUrl,
    bool clearImageUrl = false,
    String? providerLabel,
    bool clearProviderLabel = false,
    String? lastPrompt,
    String? selectedStyle,
    String? selectedAspect,
    int? cooldownSeconds,
    List<GeneratedImageItem>? history,
    String? error,
    bool clearError = false,
  }) {
    return ImageGenState(
      isLoading: isLoading ?? this.isLoading,
      imageBytes: clearImage ? null : (imageBytes ?? this.imageBytes),
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      providerLabel: clearProviderLabel ? null : (providerLabel ?? this.providerLabel),
      lastPrompt: lastPrompt ?? this.lastPrompt,
      selectedStyle: selectedStyle ?? this.selectedStyle,
      selectedAspect: selectedAspect ?? this.selectedAspect,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      history: history ?? this.history,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ImageGenNotifier extends Notifier<ImageGenState> {
  static const String prefHfKey = 'custom_hf_key';
  static const String prefPollinationsKey = 'custom_pollinations_key';
  Timer? _cooldownTimer;

  @override
  ImageGenState build() {
    ref.onDispose(() => _cooldownTimer?.cancel());
    return const ImageGenState();
  }

  void setStyle(String style) {
    state = state.copyWith(selectedStyle: style);
  }

  void setAspectRatio(String aspect) {
    state = state.copyWith(selectedAspect: aspect);
  }

  void selectHistoryItem(GeneratedImageItem item) {
    state = state.copyWith(
      imageBytes: item.bytes,
      imageUrl: item.imageUrl,
      clearImageUrl: item.imageUrl == null,
      providerLabel: item.providerLabel,
      clearProviderLabel: item.providerLabel == null,
      lastPrompt: item.prompt,
      selectedStyle: item.style,
      selectedAspect: item.aspectRatio,
      clearError: true,
    );
  }

  void clearHistory() {
    state = state.copyWith(history: const []);
  }

  static int parseCooldownSeconds(String message) {
    final match = RegExp(r'Retry after\s+(\d+)\s*s', caseSensitive: false).firstMatch(message);
    if (match == null) return 0;
    final parsed = int.tryParse(match.group(1) ?? '') ?? 0;
    return parsed.clamp(0, 300);
  }

  void startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      state = state.copyWith(cooldownSeconds: 0);
      return;
    }
    state = state.copyWith(cooldownSeconds: seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = state.cooldownSeconds - 1;
      if (remaining <= 0) {
        timer.cancel();
        state = state.copyWith(cooldownSeconds: 0);
      } else {
        state = state.copyWith(cooldownSeconds: remaining);
      }
    });
  }

  String _resolveKey(String prefKey, String envValue) {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final saved = (prefs.getString(prefKey) ?? '').trim();
      if (saved.isNotEmpty) return saved;
    } catch (_) {}
    return envValue;
  }

  ({
    String hfKey,
    String pollinationsKey,
    String cfToken,
    String cfAccountId,
    String nvidiaKey,
  }) getConfiguredKeys() {
    return (
      hfKey: _resolveKey(prefHfKey, EnvConfig.huggingFaceApiKey),
      pollinationsKey: _resolveKey(prefPollinationsKey, EnvConfig.pollinationsApiKey),
      cfToken: EnvConfig.cloudflareApiToken,
      cfAccountId: EnvConfig.cloudflareAccountId,
      nvidiaKey: EnvConfig.nvidiaApiKey,
    );
  }

  Future<void> saveApiKeys({
    required String hfKey,
    required String pollinationsKey,
  }) async {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final cleanHf = hfKey.trim();
      final cleanPollinations = pollinationsKey.trim();
      if (cleanHf.isEmpty) {
        await prefs.remove(prefHfKey);
      } else {
        await prefs.setString(prefHfKey, cleanHf);
      }
      if (cleanPollinations.isEmpty) {
        await prefs.remove(prefPollinationsKey);
      } else {
        await prefs.setString(prefPollinationsKey, cleanPollinations);
      }
    } catch (_) {}
  }

  ImageAspectPreset get _activePreset => imageAspectPresets.firstWhere(
        (preset) => preset.label == state.selectedAspect,
        orElse: () => imageAspectPresets.first,
      );

  Future<void> generateImage(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || state.cooldownSeconds > 0) return;

    final preset = _activePreset;
    final styledPrompt = state.selectedStyle == 'None'
        ? trimmed
        : '$trimmed, ${state.selectedStyle} style, high quality';

    state = state.copyWith(
      isLoading: true,
      clearImage: true,
      clearImageUrl: true,
      clearProviderLabel: true,
      lastPrompt: trimmed,
      clearError: true,
    );

    final randomSeed = Random().nextInt(1000000);
    final keys = getConfiguredKeys();

    // 1) Primary: Cloudflare Workers AI (flux-1-schnell for 1:1, lucid-origin for ratios/HD)
    if (EnvConfig.isConfigured(keys.cfToken) && EnvConfig.isConfigured(keys.cfAccountId)) {
      final cfResult = await _tryCloudflareWorkersAi(
        prompt: styledPrompt,
        accountId: keys.cfAccountId,
        token: keys.cfToken,
        aspectLabel: preset.label,
        width: preset.width,
        height: preset.height,
        seed: randomSeed,
      );
      if (cfResult != null) {
        _saveSuccess(
          bytes: cfResult.bytes,
          prompt: trimmed,
          providerLabel: cfResult.providerLabel,
        );
        return;
      }
    }

    // 2) Secondary: Hugging Face Inference
    if (EnvConfig.isConfigured(keys.hfKey)) {
      final hfBytes = await _tryHuggingFace(
        styledPrompt,
        keys.hfKey,
        width: preset.width,
        height: preset.height,
      );
      if (hfBytes != null) {
        _saveSuccess(
          bytes: hfBytes,
          prompt: trimmed,
          providerLabel: 'Hugging Face FLUX',
        );
        return;
      }
    }

    // 3) Tertiary: Pollinations authenticated -> automatic keyless fallback
    final encodedPrompt = Uri.encodeComponent(styledPrompt);
    if (EnvConfig.isConfigured(keys.pollinationsKey)) {
      final authUrl =
          'https://gen.pollinations.ai/image/$encodedPrompt?width=${preset.width}&height=${preset.height}&seed=$randomSeed&nologo=true';
      final authResult = await _fetchPollinationsWithRetry(
        authUrl,
        bearerToken: keys.pollinationsKey,
      );
      if (authResult.bytes != null) {
        _saveSuccess(
          bytes: authResult.bytes!,
          prompt: trimmed,
          imageUrl: authUrl,
          providerLabel: 'Pollinations Pro',
        );
        return;
      }
    }

    final freeUrl =
        'https://image.pollinations.ai/prompt/$encodedPrompt?width=${preset.width}&height=${preset.height}&seed=$randomSeed&nologo=true';
    final freeResult = await _fetchPollinationsWithRetry(freeUrl);
    if (freeResult.bytes != null) {
      _saveSuccess(
        bytes: freeResult.bytes!,
        prompt: trimmed,
        imageUrl: freeUrl,
        providerLabel: 'Pollinations Free',
      );
      return;
    }

    // 4) Optional NVIDIA NIM fallback
    if (EnvConfig.isConfigured(keys.nvidiaKey)) {
      final nvBytes = await _tryNvidiaNim(styledPrompt, keys.nvidiaKey);
      if (nvBytes != null) {
        _saveSuccess(
          bytes: nvBytes,
          prompt: trimmed,
          providerLabel: 'NVIDIA NIM',
        );
        return;
      }
    }

    final errorMessage = freeResult.error ?? 'Could not generate image. Please try again.';
    final cooldown = parseCooldownSeconds(errorMessage);
    if (cooldown > 0) {
      startCooldown(cooldown);
    }

    state = state.copyWith(
      isLoading: false,
      error: errorMessage,
    );
  }

  void _saveSuccess({
    required Uint8List bytes,
    required String prompt,
    String? imageUrl,
    String? providerLabel,
  }) {
    final item = GeneratedImageItem(
      bytes: bytes,
      prompt: prompt,
      style: state.selectedStyle,
      aspectRatio: state.selectedAspect,
      imageUrl: imageUrl,
      providerLabel: providerLabel,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      isLoading: false,
      imageBytes: bytes,
      imageUrl: imageUrl,
      clearImageUrl: imageUrl == null,
      providerLabel: providerLabel,
      clearProviderLabel: providerLabel == null,
      history: [item, ...state.history].take(8).toList(),
    );
  }

  Future<({Uint8List bytes, String providerLabel})?> _tryCloudflareWorkersAi({
    required String prompt,
    required String accountId,
    required String token,
    required String aspectLabel,
    required int width,
    required int height,
    required int seed,
  }) async {
    final attempts = aspectLabel == '1:1'
        ? [
            (
              model: '@cf/black-forest-labs/flux-1-schnell',
              label: 'Cloudflare FLUX.1',
              body: <String, dynamic>{'prompt': prompt, 'steps': 4},
            ),
            (
              model: '@cf/leonardo/lucid-origin',
              label: 'Cloudflare Lucid',
              body: <String, dynamic>{'prompt': prompt, 'width': width, 'height': height, 'seed': seed},
            ),
          ]
        : [
            (
              model: '@cf/leonardo/lucid-origin',
              label: 'Cloudflare Lucid',
              body: <String, dynamic>{'prompt': prompt, 'width': width, 'height': height, 'seed': seed},
            ),
            (
              model: '@cf/black-forest-labs/flux-1-schnell',
              label: 'Cloudflare FLUX.1',
              body: <String, dynamic>{'prompt': prompt, 'steps': 4},
            ),
          ];

    for (final attempt in attempts) {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      try {
        final uri = Uri.parse(
          'https://api.cloudflare.com/client/v4/accounts/$accountId/ai/run/${attempt.model}',
        );
        final request = await client.postUrl(uri);
        request.headers.set('Authorization', 'Bearer $token');
        request.headers.set('Content-Type', 'application/json');
        request.write(jsonEncode(attempt.body));
        final response = await request.close().timeout(const Duration(seconds: 40));
        final raw = await response.fold<List<int>>(<int>[], (p, c) => p..addAll(c));

        if (response.statusCode == 200 && raw.isNotEmpty) {
          final contentType = response.headers.contentType?.mimeType ?? '';
          if (contentType.startsWith('image/')) {
            return (bytes: Uint8List.fromList(raw), providerLabel: attempt.label);
          }
          try {
            final parsed = jsonDecode(utf8.decode(raw, allowMalformed: true));
            final b64 = parsed['result']?['image']?.toString();
            if (b64 != null && b64.isNotEmpty) {
              return (bytes: base64Decode(b64), providerLabel: attempt.label);
            }
          } catch (_) {}
        }
      } catch (_) {
      } finally {
        client.close();
      }
    }
    return null;
  }

  Future<Uint8List?> _tryHuggingFace(
    String prompt,
    String token, {
    required int width,
    required int height,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.postUrl(
        Uri.parse('https://router.huggingface.co/hf-inference/models/black-forest-labs/FLUX.1-schnell'),
      );
      request.headers.set('Authorization', 'Bearer $token');
      request.headers.set('Content-Type', 'application/json');
      request.write(jsonEncode({
        'inputs': prompt,
        'parameters': {'width': width, 'height': height},
      }));
      final response = await request.close().timeout(const Duration(seconds: 40));
      if (response.statusCode == 200) {
        final bytes = await response.fold<List<int>>(<int>[], (p, c) => p..addAll(c));
        return Uint8List.fromList(bytes);
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return null;
  }

  Future<({Uint8List? bytes, String? error})> _fetchPollinationsWithRetry(
    String url, {
    String? bearerToken,
  }) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      try {
        final request = await client.getUrl(Uri.parse(url));
        if (bearerToken != null) {
          request.headers.set('Authorization', 'Bearer $bearerToken');
        }
        final response = await request.close().timeout(const Duration(seconds: 35));
        final raw = await response.fold<List<int>>(<int>[], (p, c) => p..addAll(c));

        if (response.statusCode == 200 && raw.isNotEmpty) {
          final contentType = response.headers.contentType?.mimeType ?? '';
          if (contentType.startsWith('image/') ||
              !utf8.decode(raw.take(20).toList(), allowMalformed: true).trimLeft().startsWith('{')) {
            return (bytes: Uint8List.fromList(raw), error: null);
          }
        }

        final bodyText = utf8.decode(raw, allowMalformed: true);
        if (response.statusCode == 503 && attempt == 0) {
          await Future.delayed(const Duration(seconds: 2));
          continue;
        }
        String message = 'Image service returned HTTP ${response.statusCode}.';
        try {
          final jsonErr = jsonDecode(bodyText);
          final errMsg = jsonErr['error']?['message']?.toString();
          if (errMsg != null && errMsg.isNotEmpty) {
            message = errMsg;
          }
        } catch (_) {}
        return (bytes: null, error: message);
      } catch (e) {
        if (attempt == 0) {
          await Future.delayed(const Duration(seconds: 1));
          continue;
        }
        return (bytes: null, error: 'Network error while generating image: $e');
      } finally {
        client.close();
      }
    }
    return (bytes: null, error: 'Image generation timed out. Please retry.');
  }

  Future<Uint8List?> _tryNvidiaNim(String prompt, String token) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.postUrl(
        Uri.parse('https://integrate.api.nvidia.com/v1/images/generations'),
      );
      request.headers.set('Authorization', 'Bearer $token');
      request.headers.set('Content-Type', 'application/json');
      request.write(jsonEncode({
        'prompt': prompt,
        'n': 1,
        'size': '1024x1024',
      }));
      final response = await request.close().timeout(const Duration(seconds: 35));
      if (response.statusCode == 200) {
        final raw = await response.fold<List<int>>(<int>[], (p, c) => p..addAll(c));
        final parsed = jsonDecode(utf8.decode(raw, allowMalformed: true));
        final b64 = parsed['data']?[0]?['b64_json']?.toString();
        if (b64 != null && b64.isNotEmpty) {
          return base64Decode(b64);
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return null;
  }

  void clearImage() {
    state = state.copyWith(
      clearImage: true,
      clearImageUrl: true,
      clearProviderLabel: true,
      clearError: true,
    );
  }
}

final imageGenProvider = NotifierProvider<ImageGenNotifier, ImageGenState>(() {
  return ImageGenNotifier();
});
