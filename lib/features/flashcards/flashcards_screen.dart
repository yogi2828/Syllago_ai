import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// --- Data ---
class Flashcard {
  final String question;
  final String answer;

  const Flashcard({required this.question, required this.answer});
}

// --- State ---
class FlashcardState {
  final String topic;
  final List<Flashcard> cards;
  final int currentIndex;
  final bool isFlipped;
  final int knownCount;
  final int reviewCount;
  final bool isLoading;
  final bool isExplaining;
  final String? aiExplanation;
  final String? error;

  const FlashcardState({
    this.topic = 'Flutter',
    this.cards = const [],
    this.currentIndex = 0,
    this.isFlipped = false,
    this.knownCount = 0,
    this.reviewCount = 0,
    this.isLoading = false,
    this.isExplaining = false,
    this.aiExplanation,
    this.error,
  });

  FlashcardState copyWith({
    String? topic,
    List<Flashcard>? cards,
    int? currentIndex,
    bool? isFlipped,
    int? knownCount,
    int? reviewCount,
    bool? isLoading,
    bool? isExplaining,
    String? aiExplanation,
    bool clearExplanation = false,
    String? error,
  }) {
    return FlashcardState(
      topic: topic ?? this.topic,
      cards: cards ?? this.cards,
      currentIndex: currentIndex ?? this.currentIndex,
      isFlipped: isFlipped ?? this.isFlipped,
      knownCount: knownCount ?? this.knownCount,
      reviewCount: reviewCount ?? this.reviewCount,
      isLoading: isLoading ?? this.isLoading,
      isExplaining: isExplaining ?? this.isExplaining,
      aiExplanation: clearExplanation ? null : (aiExplanation ?? this.aiExplanation),
      error: error,
    );
  }

  bool get isComplete => !isLoading && cards.isNotEmpty && currentIndex >= cards.length;
}

class FlashcardNotifier extends Notifier<FlashcardState> {
  @override
  FlashcardState build() {
    // Initial fetch for the default topic
    Future.microtask(() => generateFlashcards('Flutter'));
    return const FlashcardState(topic: 'Flutter', isLoading: true);
  }

  Future<void> generateFlashcards(String topic) async {
    if (topic.trim().isEmpty) return;
    
    state = state.copyWith(
      topic: topic,
      isLoading: true,
      cards: const [],
      currentIndex: 0,
      knownCount: 0,
      reviewCount: 0,
      isFlipped: false,
      clearExplanation: true,
      error: null,
    );

    try {
      final aiService = ref.read(aiServiceProvider);
      if (!aiService.hasApiKey) {
        throw Exception('Gemini API key is not configured. Add GEMINI_API_KEY to .env and restart.');
      }
      final model = aiService.model;
      
      final prompt = 'Generate 8 technical study flashcards for the topic "$topic". '
          'Respond ONLY with a JSON array containing objects with keys "question" and "answer". '
          'Do not wrap it in markdown or formatting of any kind, just return raw JSON.';
          
      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text;
      
      if (text == null || text.trim().isEmpty) {
        throw Exception('AI returned empty response');
      }

      String cleanJson = text.trim();
      List<dynamic> parsed;
      try {
        final start = cleanJson.indexOf('[');
        final end = cleanJson.lastIndexOf(']');
        if (start != -1 && end != -1 && end > start) {
          cleanJson = cleanJson.substring(start, end + 1);
        }
        parsed = jsonDecode(cleanJson);
      } catch (e) {
        if (cleanJson.startsWith('```')) {
          final lines = cleanJson.split('\n');
          if (lines.first.startsWith('```')) lines.removeAt(0);
          if (lines.isNotEmpty && lines.last.startsWith('```')) lines.removeLast();
          cleanJson = lines.join('\n').trim();
        }
        parsed = jsonDecode(cleanJson);
      }
      final generatedCards = parsed.map((item) {
        return Flashcard(
          question: item['question']?.toString() ?? 'No Question',
          answer: item['answer']?.toString() ?? 'No Answer',
        );
      }).toList();

      if (generatedCards.isEmpty) {
        throw Exception('No flashcards were generated. Tap Retry to try again.');
      }

      state = state.copyWith(
        cards: generatedCards,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to generate flashcards: $e',
      );
    }
  }

  void flip() => state = state.copyWith(isFlipped: !state.isFlipped);

  void markKnown() {
    if (state.isComplete) return;
    state = state.copyWith(
      knownCount: state.knownCount + 1,
      currentIndex: state.currentIndex + 1,
      isFlipped: false,
      clearExplanation: true,
    );
  }

  void markReview() {
    if (state.isComplete) return;
    state = state.copyWith(
      reviewCount: state.reviewCount + 1,
      currentIndex: state.currentIndex + 1,
      isFlipped: false,
      clearExplanation: true,
    );
  }

  Future<void> explainCurrentCard() async {
    if (state.isComplete || state.cards.isEmpty || state.isExplaining) return;
    final card = state.cards[state.currentIndex];
    final aiService = ref.read(aiServiceProvider);
    if (!aiService.hasApiKey) {
      state = state.copyWith(
        aiExplanation: 'Add GEMINI_API_KEY in .env for AI explanations.',
      );
      return;
    }
    state = state.copyWith(isExplaining: true, clearExplanation: true);
    try {
      final res = await aiService.model.generateContent([
        Content.text(
          'Briefly explain this ${state.topic} flashcard in 2-3 clear sentences with a quick example:\nQ: ${card.question}\nA: ${card.answer}',
        ),
      ]).timeout(const Duration(seconds: 15));
      state = state.copyWith(
        isExplaining: false,
        aiExplanation: res.text?.trim() ?? 'No explanation returned.',
      );
    } catch (e) {
      state = state.copyWith(
        isExplaining: false,
        aiExplanation: 'Could not load AI explanation: $e',
      );
    }
  }

  void restart() {
    generateFlashcards(state.topic);
  }
}

final flashcardProvider = NotifierProvider<FlashcardNotifier, FlashcardState>(() {
  return FlashcardNotifier();
});

const List<String> _presetTopics = ['DSA', 'Flutter', 'DBMS', 'OS', 'Machine Learning'];

// --- Screen ---
class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  final _customTopicController = TextEditingController();

  @override
  void dispose() {
    _customTopicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(flashcardProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Dynamic AI Flashcards',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 6),
            Text(
              'Type any custom topic or pick a preset to dynamically generate study flashcards.',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
            ),
            const SizedBox(height: 16),

            // Custom Input Box
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              bgOpacity: isDark ? 0.06 : 0.03,
              borderOpacity: isDark ? 0.15 : 0.2,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customTopicController,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        hintText: 'Enter custom topic (e.g. Quantum Physics)',
                        hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.black38),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (val) {
                        if (val.trim().isNotEmpty) {
                          ref.read(flashcardProvider.notifier).generateFlashcards(val);
                          _customTopicController.clear();
                        }
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.auto_awesome_rounded, color: AppTheme.primary),
                    onPressed: () {
                      if (_customTopicController.text.trim().isNotEmpty) {
                        ref.read(flashcardProvider.notifier).generateFlashcards(_customTopicController.text);
                        _customTopicController.clear();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Preset Topic Selector
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _presetTopics.length,
                itemBuilder: (context, index) {
                  final topic = _presetTopics[index];
                  final isSelected = state.topic == topic;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(topic),
                      selected: isSelected,
                      onSelected: (_) => ref.read(flashcardProvider.notifier).generateFlashcards(topic),
                      selectedColor: AppTheme.primary,
                      backgroundColor: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      side: BorderSide(
                        color: isSelected ? AppTheme.primary : (isDark ? Colors.white24 : Colors.black26),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Progress (Only show if cards are loaded)
            if (state.cards.isNotEmpty && !state.isLoading) ...[
              Row(
                children: [
                  _buildStatChip('📚 ${state.currentIndex}/${state.cards.length}', 'Progress', isDark ? Colors.white54 : Colors.black54),
                  const SizedBox(width: 8),
                  _buildStatChip('✅ ${state.knownCount}', 'Known', AppTheme.emerald),
                  const SizedBox(width: 8),
                  _buildStatChip('🔄 ${state.reviewCount}', 'Review', AppTheme.amber),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // Content Area
            if (state.isLoading)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(48.0),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(color: AppTheme.primary),
                      const SizedBox(height: 16),
                      Text('AI is creating flashcards for "${state.topic}"...', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
                    ],
                  ),
                ),
              )
            else if (state.error != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 48),
                      const SizedBox(height: 12),
                      Text(state.error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => ref.read(flashcardProvider.notifier).generateFlashcards(state.topic),
                        child: const Text('Retry'),
                      )
                    ],
                  ),
                ),
              )
            else if (state.isComplete)
              _buildCompletionCard(ref, state, isDark)
            else if (state.cards.isNotEmpty)
              _buildFlashcard(ref, state, isDark)
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(48.0),
                  child: Text('Enter a topic to generate cards.', style: TextStyle(color: isDark ? Colors.white30 : Colors.black38)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildFlashcard(WidgetRef ref, FlashcardState state, bool isDark) {
    final card = state.cards[state.currentIndex];

    return Column(
      children: [
        // Card
        GestureDetector(
          onTap: () => ref.read(flashcardProvider.notifier).flip(),
          child: AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            crossFadeState: state.isFlipped
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: _buildCardFace(
              key: const ValueKey(false),
              content: card.question,
              label: 'QUESTION',
              color: AppTheme.primary,
              icon: Icons.help_outline_rounded,
              isDark: isDark,
            ),
            secondChild: _buildCardFace(
              key: const ValueKey(true),
              content: card.answer,
              label: 'ANSWER',
              color: AppTheme.emerald,
              icon: Icons.check_circle_outline_rounded,
              isDark: isDark,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap card to flip',
          style: TextStyle(fontSize: 12, color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black54),
        ),
        const SizedBox(height: 20),

        // Action Buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => ref.read(flashcardProvider.notifier).markReview(),
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: const Text('Review Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.amber.withValues(alpha: 0.15),
                  foregroundColor: AppTheme.amber,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: AppTheme.amber.withValues(alpha: 0.3)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => ref.read(flashcardProvider.notifier).markKnown(),
                icon: const Icon(Icons.check_rounded, size: 20),
                label: const Text('I Know This'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.emerald.withValues(alpha: 0.15),
                  foregroundColor: AppTheme.emerald,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: AppTheme.emerald.withValues(alpha: 0.3)),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: state.isExplaining
                ? null
                : () => ref.read(flashcardProvider.notifier).explainCurrentCard(),
            icon: state.isExplaining
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18, color: AppTheme.accent),
            label: Text(
              state.isExplaining ? 'Explaining...' : 'AI Explain This Card',
              style: const TextStyle(color: AppTheme.accent),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.4)),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        if (state.aiExplanation != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(14),
            bgOpacity: isDark ? 0.06 : 0.04,
            borderOpacity: 0.15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb_rounded, size: 16, color: AppTheme.accent),
                    SizedBox(width: 6),
                    Text(
                      'AI Deep Explanation',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.accent),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  state.aiExplanation!,
                  style: TextStyle(fontSize: 13, height: 1.5, color: isDark ? Colors.white70 : Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCardFace({
    required Key key,
    required String content,
    required String label,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return GlassCard(
      key: key,
      padding: const EdgeInsets.all(24),
      bgOpacity: isDark ? 0.08 : 0.05,
      borderOpacity: isDark ? 0.15 : 0.2,
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
              ],
            ),
            const Spacer(),
            Text(
              content,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16, height: 1.6),
              textAlign: TextAlign.center,
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionCard(WidgetRef ref, FlashcardState state, bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      bgOpacity: isDark ? 0.1 : 0.05,
      borderOpacity: isDark ? 0.15 : 0.2,
      child: Column(
        children: [
          const Icon(Icons.celebration_rounded, color: AppTheme.amber, size: 56),
          const SizedBox(height: 16),
          Text(
            'All Cards Reviewed!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
          ),
          const SizedBox(height: 12),
          Text(
            '✅ Known: ${state.knownCount}  |  🔄 Review: ${state.reviewCount}',
            style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 14),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => ref.read(flashcardProvider.notifier).restart(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Start Over'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}
