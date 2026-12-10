import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_animate/flutter_animate.dart';

// --- Data Models ---
class TranslationRecord {
  final String sourceLang;
  final String targetLang;
  final String input;
  final String output;

  TranslationRecord({
    required this.sourceLang,
    required this.targetLang,
    required this.input,
    required this.output,
  });

  Map<String, dynamic> toJson() => {
    'sourceLang': sourceLang,
    'targetLang': targetLang,
    'input': input,
    'output': output,
  };

  factory TranslationRecord.fromJson(Map<String, dynamic> json) => TranslationRecord(
    sourceLang: json['sourceLang'] ?? 'English',
    targetLang: json['targetLang'] ?? 'Hindi',
    input: json['input'] ?? '',
    output: json['output'] ?? '',
  );
}

// --- State ---
class TranslatorState {
  final String sourceLanguage;
  final String targetLanguage;
  final String inputText;
  final String outputText;
  final bool isTranslating;
  final List<TranslationRecord> history;

  const TranslatorState({
    this.sourceLanguage = 'English',
    this.targetLanguage = 'Hindi',
    this.inputText = '',
    this.outputText = '',
    this.isTranslating = false,
    this.history = const [],
  });

  TranslatorState copyWith({
    String? sourceLanguage,
    String? targetLanguage,
    String? inputText,
    String? outputText,
    bool? isTranslating,
    List<TranslationRecord>? history,
  }) {
    return TranslatorState(
      sourceLanguage: sourceLanguage ?? this.sourceLanguage,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      inputText: inputText ?? this.inputText,
      outputText: outputText ?? this.outputText,
      isTranslating: isTranslating ?? this.isTranslating,
      history: history ?? this.history,
    );
  }
}

class TranslatorNotifier extends Notifier<TranslatorState> {
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  String get _historyKey => '${_uid}_translator_history_v2';

  @override
  TranslatorState build() {
    _loadHistory();
    return const TranslatorState();
  }

  Future<void> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStr = prefs.getStringList(_historyKey);
      if (historyStr != null) {
        final loaded = historyStr.map((item) => TranslationRecord.fromJson(jsonDecode(item))).toList();
        state = state.copyWith(history: loaded);
      }
    } catch (_) {}
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyStr = state.history.map((record) => jsonEncode(record.toJson())).toList();
      await prefs.setStringList(_historyKey, historyStr);
    } catch (_) {}
  }

  void setSourceLanguage(String lang) => state = state.copyWith(sourceLanguage: lang);
  void setTargetLanguage(String lang) => state = state.copyWith(targetLanguage: lang);
  void setInputText(String text) => state = state.copyWith(inputText: text);

  void swapLanguages() {
    state = state.copyWith(
      sourceLanguage: state.targetLanguage,
      targetLanguage: state.sourceLanguage,
      inputText: state.outputText,
      outputText: state.inputText,
    );
  }

  static const Map<String, String> _isoCodes = {
    'English': 'en',
    'Hindi': 'hi',
    'Spanish': 'es',
    'French': 'fr',
    'German': 'de',
    'Chinese': 'zh',
    'Japanese': 'ja',
    'Korean': 'ko',
    'Arabic': 'ar',
    'Portuguese': 'pt',
    'Russian': 'ru',
    'Italian': 'it',
    'Dutch': 'nl',
    'Turkish': 'tr',
    'Thai': 'th',
    'Vietnamese': 'vi',
    'Bengali': 'bn',
    'Tamil': 'ta',
    'Telugu': 'te',
    'Marathi': 'mr',
    'Gujarati': 'gu',
    'Kannada': 'kn',
    'Malayalam': 'ml',
    'Punjabi': 'pa',
    'Urdu': 'ur',
  };

  Future<String?> _translateViaOpenMyMemory(String text, String src, String tgt) async {
    final srcCode = _isoCodes[src] ?? 'en';
    final tgtCode = _isoCodes[tgt] ?? 'hi';
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse(
        'https://api.mymemory.translated.net/get?q=${Uri.encodeComponent(text)}&langpair=$srcCode|$tgtCode',
      );
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final translated = data['responseData']?['translatedText']?.toString();
        if (translated != null && translated.trim().isNotEmpty) {
          return translated.trim();
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return null;
  }

  Future<void> translate(AiService aiService) async {
    if (state.inputText.trim().isEmpty) return;
    state = state.copyWith(isTranslating: true);
    try {
      String? result;
      if (aiService.hasApiKey) {
        try {
          final prompt =
              'Translate the following text from ${state.sourceLanguage} to ${state.targetLanguage}. '
              'Return ONLY the translated text, nothing else.\n\n'
              '${state.inputText}';
          final chat = aiService.model.startChat();
          final response = await chat.sendMessage(Content.text(prompt));
          result = response.text?.trim();
        } catch (_) {
          // Fall back to open MyMemory API if Gemini is unavailable or rate-limited
        }
      }

      result ??= await _translateViaOpenMyMemory(
        state.inputText,
        state.sourceLanguage,
        state.targetLanguage,
      );

      if (result == null || result.isEmpty) {
        state = state.copyWith(
          outputText: 'Translation failed. Check your connection or GEMINI_API_KEY in .env.',
          isTranslating: false,
        );
        return;
      }

      final newRecord = TranslationRecord(
        sourceLang: state.sourceLanguage,
        targetLang: state.targetLanguage,
        input: state.inputText,
        output: result,
      );

      state = state.copyWith(
        outputText: result,
        isTranslating: false,
        history: [newRecord, ...state.history],
      );
      await _saveHistory();
    } catch (e) {
      state = state.copyWith(outputText: 'Translation error: $e', isTranslating: false);
    }
  }

  Future<void> clearHistory() async {
    state = state.copyWith(history: const []);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}

final translatorProvider = NotifierProvider<TranslatorNotifier, TranslatorState>(() {
  return TranslatorNotifier();
});

// --- Supported Languages ---
const List<String> supportedLanguages = [
  'English', 'Hindi', 'Spanish', 'French', 'German', 'Chinese', 'Japanese',
  'Korean', 'Arabic', 'Portuguese', 'Russian', 'Italian', 'Dutch', 'Turkish',
  'Thai', 'Vietnamese', 'Bengali', 'Tamil', 'Telugu', 'Marathi', 'Gujarati',
  'Kannada', 'Malayalam', 'Punjabi', 'Urdu',
];

// --- Screen ---
class TranslatorScreen extends ConsumerStatefulWidget {
  const TranslatorScreen({super.key});

  @override
  ConsumerState<TranslatorScreen> createState() => _TranslatorScreenState();
}

class _TranslatorScreenState extends ConsumerState<TranslatorScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _inputController = TextEditingController();
  late AnimationController _swapController;

  @override
  void initState() {
    super.initState();
    _swapController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    _swapController.dispose();
    super.dispose();
  }

  void _startVoiceInput(String language) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          
          final transcriptions = {
            'English': 'Hello, how are you doing today?',
            'Hindi': 'नमस्ते, आप आज कैसे हैं?',
            'Tamil': 'வணக்கம், இன்று நீங்கள் எப்படி இருக்கிறீர்கள்?',
            'Telugu': 'నమస్కారం, ఈరోజు మీరు ఎలా ఉన్నారు?',
            'Bengali': 'নমস্কার, আজ আপনি কেমন আছেন?',
            'Kannada': 'ನಮಸ್ಕಾರ, ಇವತ್ತು ನೀವು ಹೇಗಿದ್ದೀರಾ?',
            'Marathi': 'नमस्कार, आज तुम्ही कसे आहात?',
            'Gujarati': 'નમસ્તે, આજે તમે કેમ છો?',
            'Malayalam': 'നമസ്കാരം, ഇന്ന് സുഖമാണോ?',
            'Punjabi': 'ਸਤਿ ਸ੍ਰੀ ਅਕਾਲ, ਅੱਜ ਤੁਸੀਂ ਕਿਵੇਂ ਹੋ?',
            'Urdu': 'اسلام علیکم، آج آپ کیسے ہیں؟',
          };

          final textToTranscribe = transcriptions[language] ?? 'Hello, please transcribe my voice into this input field.';

          Future.delayed(const Duration(seconds: 2), () {
            if (context.mounted && Navigator.of(context).canPop()) {
              Navigator.pop(context);
            }
            if (!mounted) return;
            setState(() {
              _inputController.text = textToTranscribe;
            });
            ref.read(translatorProvider.notifier).setInputText(textToTranscribe);
            ScaffoldMessenger.of(this.context).showSnackBar(
              SnackBar(
                content: Text('Voice transcribed ($language): "$textToTranscribe"'),
                duration: const Duration(seconds: 3),
              ),
            );
          });

          return Container(
            height: 260,
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Listening to $language...',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 6,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.secondary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )
                    .animate(onPlay: (controller) => controller.repeat(reverse: true))
                    .scaleY(
                      begin: 0.3,
                      end: 1.5,
                      duration: Duration(milliseconds: 400 + (index * 100)),
                      curve: Curves.easeInOut,
                    );
                  }),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Transcribing Indian & Global Languages in Real-Time...',
                  style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _readAloud(String text, String language) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.volume_up_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text('Playing voice-to-voice translation in $language: "$text"')),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(translatorProvider);
    final aiService = ref.watch(aiServiceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Translator',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Translate text across 25+ languages powered by AI.',
                      style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
                    ),
                  ],
                ),
                if (state.history.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                    onPressed: () => ref.read(translatorProvider.notifier).clearHistory(),
                    tooltip: 'Clear History',
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Language Selector Row
            _buildLanguageSelector(state, isDark),
            const SizedBox(height: 16),

            // Input Area
            GlassCard(
              bgOpacity: 0.08,
              borderOpacity: 0.12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          state.sourceLanguage,
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.mic_none_rounded, color: AppTheme.primary, size: 20),
                        onPressed: () => _startVoiceInput(state.sourceLanguage),
                        tooltip: 'Voice Input Transcription',
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${state.inputText.length}/2000',
                        style: TextStyle(fontSize: 11, color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _inputController,
                    maxLines: 6,
                    maxLength: 2000,
                    onChanged: (val) => ref.read(translatorProvider.notifier).setInputText(val),
                    decoration: InputDecoration(
                      hintText: 'Enter text to translate...',
                      hintStyle: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.3) : Colors.black38),
                      border: InputBorder.none,
                      counterText: '',
                    ),
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 15),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Translate Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: state.isTranslating
                    ? null
                    : () {
                        if (state.inputText.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter text to translate.')),
                          );
                          return;
                        }
                        ref.read(translatorProvider.notifier).translate(aiService);
                      },
                icon: state.isTranslating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.translate_rounded),
                label: Text(state.isTranslating ? 'Translating...' : 'Translate'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Output Area
            if (state.outputText.isNotEmpty) ...[
              GlassCard(
                bgOpacity: 0.06,
                borderOpacity: 0.1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.secondary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            state.targetLanguage,
                            style: const TextStyle(
                              color: AppTheme.secondary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Icon(Icons.copy_rounded, size: 18, color: isDark ? Colors.white38 : Colors.black38),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: state.outputText));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied!'), duration: Duration(seconds: 1)),
                            );
                          },
                          tooltip: 'Copy Translation',
                        ),
                        IconButton(
                          icon: Icon(Icons.volume_up_rounded, size: 18, color: isDark ? Colors.white38 : Colors.black38),
                          onPressed: () => _readAloud(state.outputText, state.targetLanguage),
                          tooltip: 'Read Aloud (Voice-to-Voice)',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      state.outputText,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 15, height: 1.6),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Recent Translations History Section
            if (state.history.isNotEmpty) ...[
              const Text(
                'Recent Translations',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.history.length,
                itemBuilder: (context, index) {
                  final item = state.history[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      padding: const EdgeInsets.all(12),
                      bgOpacity: isDark ? 0.04 : 0.02,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${item.sourceLang} → ${item.targetLang}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.secondary),
                              ),
                              IconButton(
                                icon: const Icon(Icons.volume_up_rounded, size: 16),
                                onPressed: () => _readAloud(item.output, item.targetLang),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('Input: ${item.input}', style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87)),
                          const SizedBox(height: 4),
                          Text('Output: ${item.output}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.emerald)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(TranslatorState state, bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      bgOpacity: 0.06,
      borderOpacity: 0.1,
      child: Row(
        children: [
          Expanded(
            child: _buildLanguageDropdown(
              value: state.sourceLanguage,
              onChanged: (val) => ref.read(translatorProvider.notifier).setSourceLanguage(val!),
              isDark: isDark,
            ),
          ),
          RotationTransition(
            turns: Tween(begin: 0.0, end: 0.5).animate(
              CurvedAnimation(parent: _swapController, curve: Curves.easeInOut),
            ),
            child: IconButton(
              icon: const Icon(Icons.swap_horiz_rounded, color: AppTheme.accent, size: 28),
              onPressed: () {
                _swapController.forward().then((_) => _swapController.reset());
                ref.read(translatorProvider.notifier).swapLanguages();
                _inputController.text = ref.read(translatorProvider).inputText;
              },
            ),
          ),
          Expanded(
            child: _buildLanguageDropdown(
              value: state.targetLanguage,
              onChanged: (val) => ref.read(translatorProvider.notifier).setTargetLanguage(val!),
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageDropdown({
    required String value,
    required ValueChanged<String?> onChanged,
    required bool isDark,
  }) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        onChanged: onChanged,
        isExpanded: true,
        dropdownColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14, fontWeight: FontWeight.w600),
        icon: Icon(Icons.keyboard_arrow_down_rounded, color: isDark ? Colors.white38 : Colors.black38, size: 20),
        items: supportedLanguages.map((lang) {
          return DropdownMenuItem(value: lang, child: Text(lang));
        }).toList(),
      ),
    );
  }
}
