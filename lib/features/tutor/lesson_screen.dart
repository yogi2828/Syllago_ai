import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// --- Models ---
class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawOpts = json['options'] ?? [];
    return QuizQuestion(
      question: json['question'] ?? 'Question',
      options: rawOpts.map((o) => o.toString()).toList(),
      correctIndex: int.tryParse(json['correctIndex'].toString()) ?? 0,
    );
  }
}

// --- State ---
class LessonState {
  final String category;
  final List<String> chapters;
  final int selectedChapterIndex;
  
  final String chapterContent;
  final List<QuizQuestion> quiz;
  
  final bool isLoadingChapters;
  final bool isLoadingContent;
  final bool isLoadingQuiz;

  final int currentQuizIndex;
  final int score;
  final bool quizSubmitted;
  final int? selectedAnswer;

  const LessonState({
    this.category = '',
    this.chapters = const [],
    this.selectedChapterIndex = 0,
    this.chapterContent = '',
    this.quiz = const [],
    this.isLoadingChapters = true,
    this.isLoadingContent = false,
    this.isLoadingQuiz = false,
    this.currentQuizIndex = 0,
    this.score = 0,
    this.quizSubmitted = false,
    this.selectedAnswer,
  });

  LessonState copyWith({
    String? category,
    List<String>? chapters,
    int? selectedChapterIndex,
    String? chapterContent,
    List<QuizQuestion>? quiz,
    bool? isLoadingChapters,
    bool? isLoadingContent,
    bool? isLoadingQuiz,
    int? currentQuizIndex,
    int? score,
    bool? quizSubmitted,
    int? selectedAnswer,
    bool clearSelectedAnswer = false,
  }) {
    return LessonState(
      category: category ?? this.category,
      chapters: chapters ?? this.chapters,
      selectedChapterIndex: selectedChapterIndex ?? this.selectedChapterIndex,
      chapterContent: chapterContent ?? this.chapterContent,
      quiz: quiz ?? this.quiz,
      isLoadingChapters: isLoadingChapters ?? this.isLoadingChapters,
      isLoadingContent: isLoadingContent ?? this.isLoadingContent,
      isLoadingQuiz: isLoadingQuiz ?? this.isLoadingQuiz,
      currentQuizIndex: currentQuizIndex ?? this.currentQuizIndex,
      score: score ?? this.score,
      quizSubmitted: quizSubmitted ?? this.quizSubmitted,
      selectedAnswer:
          clearSelectedAnswer ? null : (selectedAnswer ?? this.selectedAnswer),
    );
  }
}

class LessonNotifier extends Notifier<LessonState> {
  @override
  LessonState build() => const LessonState();

  // Step 1: Generate 5-Chapter course outline in real-time
  Future<void> generateOutline(String category, AiService aiService) async {
    state = LessonState(category: category, isLoadingChapters: true);

    try {
      if (!aiService.hasApiKey) {
        throw Exception('Gemini API key is not configured. Add GEMINI_API_KEY to .env and restart.');
      }
      final prompt = 'Generate a structured 5-chapter course curriculum index for the subject "$category". '
          'Respond ONLY with a JSON array of strings representing the chapter titles. '
          'Do not use any markdown formatting or wrapper tags.';
      
      final response = await aiService.model.generateContent([Content.text(prompt)]);
      final text = response.text;
      if (text == null) throw Exception('AI returned empty outline');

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
      final list = parsed.map((item) => item.toString()).toList();

      state = state.copyWith(
        chapters: list,
        isLoadingChapters: false,
        selectedChapterIndex: 0,
      );

      // Automatically load the first chapter's content
      if (list.isNotEmpty) {
        await loadChapterContent(0, aiService);
      }
    } catch (e) {
      state = state.copyWith(
        chapters: ['Error generating outline: $e'],
        isLoadingChapters: false,
      );
    }
  }

  // Step 2: Generate detailed content for selected chapter (real-time Javatpoint style)
  Future<void> loadChapterContent(int index, AiService aiService) async {
    state = state.copyWith(
      selectedChapterIndex: index,
      isLoadingContent: true,
      isLoadingQuiz: true,
      chapterContent: '',
      quiz: const [],
      currentQuizIndex: 0,
      score: 0,
      quizSubmitted: false,
      clearSelectedAnswer: true,
    );

    final chapterTitle = state.chapters[index];
    final category = state.category;

    // Load content
    try {
      final contentPrompt = 'Write a comprehensive, professional tutorial for the chapter "$chapterTitle" '
          'of the course "$category". Focus on depth, practical code examples where relevant, '
          'key concepts, and summaries (style of Javatpoint/GeeksforGeeks). Format with markdown and code blocks.';

      final response = await aiService.model.generateContent([Content.text(contentPrompt)]);
      state = state.copyWith(
        chapterContent: response.text ?? 'No content generated.',
        isLoadingContent: false,
      );
    } catch (e) {
      state = state.copyWith(
        chapterContent: 'Failed to load chapter tutorial: $e',
        isLoadingContent: false,
      );
    }

    // Load Quiz for this specific chapter
    try {
      final quizPrompt = 'Create a 3-question multiple choice quiz for the chapter "$chapterTitle" of "$category". '
          'Respond ONLY with a JSON array where each object contains "question", "options" (array of 4 options), and "correctIndex" (0 to 3). '
          'Do not write any markdown code block formatting, just return raw JSON.';
      
      final quizResponse = await aiService.model.generateContent([Content.text(quizPrompt)]);
      final qText = quizResponse.text;
      if (qText != null) {
        String cleanJson = qText.trim();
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
        final list = parsed.map((item) => QuizQuestion.fromJson(item)).toList();
        state = state.copyWith(quiz: list, isLoadingQuiz: false);
      }
    } catch (_) {
      state = state.copyWith(isLoadingQuiz: false);
    }
  }

  void selectAnswer(int index) {
    state = state.copyWith(selectedAnswer: index);
  }

  void submitAnswer() {
    final q = state.quiz[state.currentQuizIndex];
    final correct = state.selectedAnswer == q.correctIndex;
    final newScore = correct ? state.score + 1 : state.score;
    state = state.copyWith(score: newScore, quizSubmitted: true);
  }

  void nextQuestion() {
    if (state.currentQuizIndex < state.quiz.length - 1) {
      state = state.copyWith(
        currentQuizIndex: state.currentQuizIndex + 1,
        quizSubmitted: false,
        clearSelectedAnswer: true,
      );
    }
  }
}

final lessonProvider = NotifierProvider<LessonNotifier, LessonState>(() {
  return LessonNotifier();
});

// --- Screen ---
class LessonScreen extends ConsumerStatefulWidget {
  final String category;

  const LessonScreen({super.key, required this.category});

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final aiService = ref.read(aiServiceProvider);
      ref.read(lessonProvider.notifier).generateOutline(widget.category, aiService);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(lessonProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header with back arrow
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 16, top: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_rounded, color: isDark ? Colors.white : Colors.black87),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/tutor');
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.category,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textPrimaryLight),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            if (state.isLoadingChapters)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: AppTheme.primary),
                      SizedBox(height: 16),
                      Text('AI is planning your course syllabus outline...', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              )
            else ...[
              // Chapter Selector (Javatpoint style syllabus side/horizontal bar)
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: state.chapters.length,
                  itemBuilder: (context, index) {
                    final isSelected = state.selectedChapterIndex == index;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('Ch ${index + 1}: ${state.chapters[index]}'),
                        selected: isSelected,
                        onSelected: (_) {
                          final aiService = ref.read(aiServiceProvider);
                          ref.read(lessonProvider.notifier).loadChapterContent(index, aiService);
                        },
                        selectedColor: AppTheme.primary,
                        backgroundColor: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                        side: BorderSide(color: isSelected ? AppTheme.primary : (isDark ? Colors.white24 : Colors.black26)),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Tabs
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(color: AppTheme.secondary, borderRadius: BorderRadius.circular(12)),
                  labelColor: Colors.white,
                  unselectedLabelColor: isDark ? Colors.white54 : Colors.black54,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: '📖 Tutorial'),
                    Tab(text: '🧠 Chapter Quiz'),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Tab Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildLessonTab(state, isDark),
                    _buildQuizTab(state, isDark),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLessonTab(LessonState state, bool isDark) {
    if (state.isLoadingContent) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary.withValues(alpha: 0.8))),
            const SizedBox(height: 16),
            Text('Writing chapter tutorial...', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
      child: GlassCard(
        bgOpacity: 0.06,
        borderOpacity: 0.1,
        child: MarkdownBody(
          data: state.chapterContent,
          selectable: true,
          styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
            p: TextStyle(fontSize: 14, color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight, height: 1.6),
            h1: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            h2: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.secondary),
            h3: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.accent),
            code: TextStyle(
              color: AppTheme.secondary,
              backgroundColor: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.05),
              fontFamily: 'monospace',
              fontSize: 13,
            ),
            codeblockPadding: const EdgeInsets.all(12),
            codeblockDecoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuizTab(LessonState state, bool isDark) {
    if (state.isLoadingQuiz) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.accent),
            const SizedBox(height: 16),
            Text('Gemini is generating chapter quiz...', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
          ],
        ),
      );
    }

    if (state.quiz.isEmpty) {
      return Center(
        child: Text('Quiz not available for this chapter.', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
      );
    }

    final question = state.quiz[state.currentQuizIndex];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Question ${state.currentQuizIndex + 1} of ${state.quiz.length}', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 13)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.emerald.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                child: Text('Score: ${state.score}/${state.quiz.length}', style: const TextStyle(color: AppTheme.emerald, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GlassCard(
            bgOpacity: 0.08,
            borderOpacity: 0.12,
            child: Text(question.question, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87, height: 1.5)),
          ),
          const SizedBox(height: 12),
          ...List.generate(question.options.length, (index) {
            final isSelected = state.selectedAnswer == index;
            final isCorrect = index == question.correctIndex;
            Color borderColor = isDark ? Colors.white12 : Colors.black12;
            Color bgColor = Colors.transparent;

            if (state.quizSubmitted) {
              if (isCorrect) {
                borderColor = AppTheme.emerald;
                bgColor = AppTheme.emerald.withValues(alpha: 0.1);
              } else if (isSelected && !isCorrect) {
                borderColor = AppTheme.rose;
                bgColor = AppTheme.rose.withValues(alpha: 0.1);
              }
            } else if (isSelected) {
              borderColor = AppTheme.primary;
              bgColor = AppTheme.primary.withValues(alpha: 0.1);
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: state.quizSubmitted ? null : () => ref.read(lessonProvider.notifier).selectAnswer(index),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor, width: 1.5)),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isSelected ? borderColor.withValues(alpha: 0.2) : (isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            String.fromCharCode(65 + index),
                            style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? borderColor : (isDark ? Colors.white54 : Colors.black54)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(question.options[index], style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14))),
                      if (state.quizSubmitted && isCorrect) const Icon(Icons.check_circle_rounded, color: AppTheme.emerald, size: 22),
                      if (state.quizSubmitted && isSelected && !isCorrect) const Icon(Icons.cancel_rounded, color: AppTheme.rose, size: 22),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          if (!state.quizSubmitted && state.selectedAnswer != null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => ref.read(lessonProvider.notifier).submitAnswer(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Submit Answer', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          if (state.quizSubmitted && state.currentQuizIndex < state.quiz.length - 1)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => ref.read(lessonProvider.notifier).nextQuestion(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Next Question →', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          if (state.quizSubmitted && state.currentQuizIndex == state.quiz.length - 1)
            GlassCard(
              bgOpacity: 0.1,
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, color: AppTheme.amber, size: 48),
                  const SizedBox(height: 12),
                  Text('Quiz Complete! Score: ${state.score}/${state.quiz.length}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 8),
                  Text(state.score == state.quiz.length ? '🎉 Perfect Score!' : 'Keep practicing!', style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
