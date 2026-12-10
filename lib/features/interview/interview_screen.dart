import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// --- Data ---
class InterviewQuestion {
  final String question;
  final String difficulty;
  final String category;
  final String? answer;
  final bool isBookmarked;

  const InterviewQuestion({
    required this.question,
    required this.difficulty,
    required this.category,
    this.answer,
    this.isBookmarked = false,
  });

  InterviewQuestion copyWith({String? answer, bool? isBookmarked}) {
    return InterviewQuestion(
      question: question,
      difficulty: difficulty,
      category: category,
      answer: answer ?? this.answer,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}

// --- State ---
class InterviewState {
  final String selectedCategory;
  final String selectedDifficulty;
  final List<InterviewQuestion> questions;
  final int? expandedIndex;
  final bool isGeneratingAnswer;

  const InterviewState({
    this.selectedCategory = 'Technical',
    this.selectedDifficulty = 'All',
    this.questions = const [],
    this.expandedIndex,
    this.isGeneratingAnswer = false,
  });

  InterviewState copyWith({
    String? selectedCategory,
    String? selectedDifficulty,
    List<InterviewQuestion>? questions,
    int? expandedIndex,
    bool clearExpanded = false,
    bool? isGeneratingAnswer,
  }) {
    return InterviewState(
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedDifficulty: selectedDifficulty ?? this.selectedDifficulty,
      questions: questions ?? this.questions,
      expandedIndex: clearExpanded ? null : (expandedIndex ?? this.expandedIndex),
      isGeneratingAnswer: isGeneratingAnswer ?? this.isGeneratingAnswer,
    );
  }
}

class InterviewNotifier extends Notifier<InterviewState> {
  @override
  InterviewState build() {
    return InterviewState(questions: _getQuestions('Technical'));
  }

  void setCategory(String category) {
    state = InterviewState(
      selectedCategory: category,
      selectedDifficulty: state.selectedDifficulty,
      questions: _getQuestions(category),
    );
  }

  void setDifficulty(String difficulty) {
    state = state.copyWith(selectedDifficulty: difficulty);
  }

  void toggleExpanded(int index) {
    if (state.expandedIndex == index) {
      state = state.copyWith(clearExpanded: true);
    } else {
      state = state.copyWith(expandedIndex: index);
    }
  }

  void toggleBookmark(int index) {
    final updated = List<InterviewQuestion>.from(state.questions);
    updated[index] = updated[index].copyWith(isBookmarked: !updated[index].isBookmarked);
    state = state.copyWith(questions: updated);
  }

  Future<void> generateAnswer(int index, AiService aiService) async {
    state = state.copyWith(isGeneratingAnswer: true, expandedIndex: index);
    try {
      if (!aiService.hasApiKey) {
        final updated = List<InterviewQuestion>.from(state.questions);
        updated[index] = updated[index].copyWith(
          answer: 'Gemini API key is not configured. Add `GEMINI_API_KEY` to `.env` and restart.',
        );
        state = state.copyWith(questions: updated, isGeneratingAnswer: false);
        return;
      }
      final q = state.questions[index];
      final prompt =
          'Provide a comprehensive interview answer for this ${q.category} question '
          '(${q.difficulty} difficulty): "${q.question}". '
          'Format with markdown, include key points, and provide a sample response.';

      final chat = aiService.model.startChat();
      final response = await chat.sendMessage(Content.text(prompt));
      final result = response.text ?? 'Error: No response generated.';

      final updated = List<InterviewQuestion>.from(state.questions);
      updated[index] = updated[index].copyWith(answer: result);
      state = state.copyWith(questions: updated, isGeneratingAnswer: false);
    } catch (e) {
      final updated = List<InterviewQuestion>.from(state.questions);
      updated[index] = updated[index].copyWith(answer: 'Error generating answer: $e');
      state = state.copyWith(questions: updated, isGeneratingAnswer: false);
    }
  }

  List<InterviewQuestion> _getQuestions(String category) {
    final sets = <String, List<InterviewQuestion>>{
      'Technical': const [
        InterviewQuestion(question: 'Explain the difference between an abstract class and an interface.', difficulty: 'Medium', category: 'Technical'),
        InterviewQuestion(question: 'What is the time complexity of quicksort and when does it degrade?', difficulty: 'Hard', category: 'Technical'),
        InterviewQuestion(question: 'Explain RESTful API principles and HTTP methods.', difficulty: 'Easy', category: 'Technical'),
        InterviewQuestion(question: 'What is the difference between SQL and NoSQL databases?', difficulty: 'Medium', category: 'Technical'),
        InterviewQuestion(question: 'How does garbage collection work in Java/Dart?', difficulty: 'Hard', category: 'Technical'),
        InterviewQuestion(question: 'Explain the concept of polymorphism with an example.', difficulty: 'Easy', category: 'Technical'),
        InterviewQuestion(question: 'What is a deadlock? How can it be prevented?', difficulty: 'Hard', category: 'Technical'),
        InterviewQuestion(question: 'Describe the MVC architecture pattern.', difficulty: 'Medium', category: 'Technical'),
      ],
      'HR': const [
        InterviewQuestion(question: 'Tell me about yourself.', difficulty: 'Easy', category: 'HR'),
        InterviewQuestion(question: 'Why do you want to work for this company?', difficulty: 'Easy', category: 'HR'),
        InterviewQuestion(question: 'Where do you see yourself in 5 years?', difficulty: 'Medium', category: 'HR'),
        InterviewQuestion(question: 'What is your greatest weakness?', difficulty: 'Medium', category: 'HR'),
        InterviewQuestion(question: 'How do you handle pressure and tight deadlines?', difficulty: 'Medium', category: 'HR'),
        InterviewQuestion(question: 'Describe a conflict you had with a colleague and how you resolved it.', difficulty: 'Hard', category: 'HR'),
      ],
      'Behavioral': const [
        InterviewQuestion(question: 'Tell me about a time you led a project.', difficulty: 'Medium', category: 'Behavioral'),
        InterviewQuestion(question: 'Describe a situation where you had to learn something quickly.', difficulty: 'Easy', category: 'Behavioral'),
        InterviewQuestion(question: 'Give an example of when you failed and what you learned.', difficulty: 'Hard', category: 'Behavioral'),
        InterviewQuestion(question: 'How do you prioritize tasks when everything is urgent?', difficulty: 'Medium', category: 'Behavioral'),
        InterviewQuestion(question: 'Tell me about a time you disagreed with your team\'s decision.', difficulty: 'Hard', category: 'Behavioral'),
      ],
      'System Design': const [
        InterviewQuestion(question: 'Design a URL shortener like bit.ly.', difficulty: 'Medium', category: 'System Design'),
        InterviewQuestion(question: 'How would you design a chat application like WhatsApp?', difficulty: 'Hard', category: 'System Design'),
        InterviewQuestion(question: 'Design a notification system for a mobile app.', difficulty: 'Medium', category: 'System Design'),
        InterviewQuestion(question: 'How would you design an online code editor?', difficulty: 'Hard', category: 'System Design'),
        InterviewQuestion(question: 'Design a file storage system like Google Drive.', difficulty: 'Hard', category: 'System Design'),
      ],
    };

    return sets[category] ?? sets['Technical']!;
  }
}

final interviewProvider = NotifierProvider<InterviewNotifier, InterviewState>(() {
  return InterviewNotifier();
});

const List<String> _categories = ['Technical', 'HR', 'Behavioral', 'System Design'];
const List<String> _difficulties = ['All', 'Easy', 'Medium', 'Hard'];

// --- Screen ---
class InterviewScreen extends ConsumerWidget {
  const InterviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(interviewProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredQuestions = state.selectedDifficulty == 'All'
        ? state.questions
        : state.questions.where((q) => q.difficulty == state.selectedDifficulty).toList();

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Interview Prep',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 6),
            Text(
              'Practice with AI-powered interview questions and model answers.',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
            ),
            const SizedBox(height: 16),

            // Category Tabs
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = state.selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (_) => ref.read(interviewProvider.notifier).setCategory(cat),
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
            const SizedBox(height: 10),

            // Difficulty Filter
            SizedBox(
              height: 32,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _difficulties.length,
                itemBuilder: (context, index) {
                  final diff = _difficulties[index];
                  final isSelected = state.selectedDifficulty == diff;
                  final color = diff == 'Easy'
                      ? AppTheme.emerald
                      : diff == 'Medium'
                          ? AppTheme.amber
                          : diff == 'Hard'
                              ? AppTheme.rose
                              : Colors.white54;

                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => ref.read(interviewProvider.notifier).setDifficulty(diff),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected ? color.withValues(alpha: 0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSelected ? color : (isDark ? Colors.white24 : Colors.black26)),
                        ),
                        child: Text(
                          diff,
                          style: TextStyle(
                            color: isSelected ? color : (isDark ? Colors.white54 : Colors.black54),
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Questions List
            ...List.generate(filteredQuestions.length, (index) {
              final originalIndex = state.questions.indexOf(filteredQuestions[index]);
              return _buildQuestionCard(context, ref, state, filteredQuestions[index], originalIndex, isDark);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCard(
      BuildContext context, WidgetRef ref, InterviewState state, InterviewQuestion q, int index, bool isDark) {
    final isExpanded = state.expandedIndex == index;
    final diffColor = q.difficulty == 'Easy'
        ? AppTheme.emerald
        : q.difficulty == 'Medium'
            ? AppTheme.amber
            : AppTheme.rose;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        bgOpacity: 0.06,
        borderOpacity: 0.1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question Header
            InkWell(
              onTap: () => ref.read(interviewProvider.notifier).toggleExpanded(index),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: diffColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                q.difficulty,
                                style: TextStyle(color: diffColor, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              q.category,
                              style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black54, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          q.question,
                          style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14, fontWeight: FontWeight.w600, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        icon: Icon(
                          q.isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          color: q.isBookmarked ? AppTheme.amber : (isDark ? Colors.white30 : Colors.black38),
                          size: 20,
                        ),
                        onPressed: () => ref.read(interviewProvider.notifier).toggleBookmark(index),
                      ),
                      Icon(
                        isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                        color: isDark ? Colors.white38 : Colors.black38,
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Expanded Answer
            if (isExpanded) ...[
              Divider(color: isDark ? Colors.white12 : Colors.black12, height: 20),
              if (q.answer != null)
                MarkdownBody(
                  data: q.answer!,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                    p: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87, height: 1.6),
                    code: TextStyle(
                      color: AppTheme.secondary,
                      backgroundColor: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.05),
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    codeblockPadding: const EdgeInsets.all(10),
                    codeblockDecoration: BoxDecoration(
                      color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                )
              else if (state.isGeneratingAnswer)
                Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.secondary.withValues(alpha: 0.8)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('Generating model answer...', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12)),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final aiService = ref.read(aiServiceProvider);
                      ref.read(interviewProvider.notifier).generateAnswer(index, aiService);
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: const Text('Generate AI Answer', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accent.withValues(alpha: 0.15),
                      foregroundColor: AppTheme.accent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.3)),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
