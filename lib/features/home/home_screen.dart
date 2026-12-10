import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _aiSpark = 'Use `const` constructors in Flutter widgets to skip unnecessary rebuilds and keep frames smooth.';
  bool _isLoadingSpark = false;

  String _challengeTitle = 'Binary Search Algorithm';
  String _challengeDesc = 'Write an optimized Binary Search implementation in Dart and analyze its time and space complexity.';
  bool _isLoadingChallenge = false;

  Future<void> _refreshAiSpark() async {
    final aiService = ref.read(aiServiceProvider);
    if (!aiService.hasApiKey) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add GEMINI_API_KEY in .env to generate live AI tips.')),
        );
      }
      return;
    }
    setState(() => _isLoadingSpark = true);
    try {
      final res = await aiService.model.generateContent([
        Content.text(
          'Give 1 concise, practical developer/CS learning tip in 1-2 short sentences (no markdown).',
        ),
      ]).timeout(const Duration(seconds: 12));
      if (mounted && res.text != null && res.text!.trim().isNotEmpty) {
        setState(() => _aiSpark = res.text!.trim());
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingSpark = false);
    }
  }

  Future<void> _generateNewChallenge() async {
    final aiService = ref.read(aiServiceProvider);
    if (!aiService.hasApiKey) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Add GEMINI_API_KEY in .env to generate AI challenges.')),
        );
      }
      return;
    }
    setState(() => _isLoadingChallenge = true);
    try {
      final res = await aiService.model.generateContent([
        Content.text(
          'Generate 1 coding/algorithm daily challenge. Reply in two lines:\nTitle: <short title>\nTask: <1 sentence task description>',
        ),
      ]).timeout(const Duration(seconds: 12));
      final text = res.text?.trim() ?? '';
      if (mounted && text.isNotEmpty) {
        final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
        String title = _challengeTitle;
        String desc = _challengeDesc;
        for (final line in lines) {
          if (line.toLowerCase().startsWith('title:')) {
            title = line.substring(6).trim();
          } else if (line.toLowerCase().startsWith('task:')) {
            desc = line.substring(5).trim();
          }
        }
        setState(() {
          _challengeTitle = title;
          _challengeDesc = desc;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingChallenge = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeBanner(context),
            const SizedBox(height: 16),
            _buildSearchBar(context),
            const SizedBox(height: 16),
            _buildAiSparkCard(context, isDark),
            const SizedBox(height: 24),
            Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 12),
            _buildQuickActions(context),
            const SizedBox(height: 12),
            _buildQuickActionsRow2(context),
            const SizedBox(height: 24),
            Text(
              'Continue Learning',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 12),
            _buildContinueLearning(context),
            const SizedBox(height: 24),
            _buildDailyChallenge(context),
          ],
        ),
      ),
    );
  }

  Widget _buildAiSparkCard(BuildContext context, bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      bgOpacity: 0.08,
      borderOpacity: 0.14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: AppTheme.secondary, size: 18),
              const SizedBox(width: 6),
              const Text(
                'AI DAILY SPARK',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.secondary, letterSpacing: 1.1),
              ),
              const Spacer(),
              IconButton(
                icon: _isLoadingSpark
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.secondary),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18, color: AppTheme.secondary),
                tooltip: 'New AI Tip',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
                onPressed: _isLoadingSpark ? null : _refreshAiSpark,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _aiSpark,
            style: TextStyle(fontSize: 13, height: 1.45, color: isDark ? Colors.white.withValues(alpha: 0.85) : Colors.black87),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                final prompt = Uri.encodeComponent('Explain this tip with an example: $_aiSpark');
                context.go('/chat?prompt=$prompt');
              },
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14),
              label: const Text('Explore in AI Chat', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      bgOpacity: 0.1,
      borderOpacity: 0.15,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [AppTheme.secondary, AppTheme.accent],
                  ).createShader(bounds),
                  child: const Text(
                    'Syllago AI',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'One AI. Unlimited Possibilities.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Empower your coding, learning, and resume preparation in a single environment.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const CircleAvatar(
            radius: 35,
            backgroundColor: AppTheme.primary,
            child: Icon(Icons.rocket_launch_rounded, size: 40, color: Colors.white),
          ),
        ],
      ),
    );
  }

  void _handleSearch(BuildContext context, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return;
    if (q.contains('chat') || q.contains('pdf')) {
      context.go('/chat');
    } else if (q.contains('code') || q.contains('coding') || q.contains('debug')) {
      context.go('/coding');
    } else if (q.contains('translat')) {
      context.go('/translator');
    } else if (q.contains('resume')) {
      context.go('/resume');
    } else if (q.contains('flashcard')) {
      context.go('/flashcards');
    } else if (q.contains('plan') || q.contains('pomodoro')) {
      context.go('/planner');
    } else if (q.contains('interview')) {
      context.go('/interview');
    } else if (q.contains('image') || q.contains('vision') || q.contains('ocr')) {
      context.go('/image-ai');
    } else {
      context.go('/tutor/lesson?category=${Uri.encodeComponent(query.trim())}');
    }
  }

  Widget _buildSearchBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: AppTheme.glassDecoration(context: context, radius: 16, bgOpacity: 0.08),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        textInputAction: TextInputAction.search,
        onSubmitted: (value) => _handleSearch(context, value),
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        decoration: InputDecoration(
          icon: Icon(Icons.search_rounded, color: AppTheme.textSecondaryDark),
          border: InputBorder.none,
          hintText: 'Search courses, tools, or topics...',
          hintStyle: TextStyle(color: AppTheme.textSecondaryDark, fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      {'title': 'AI Chat', 'icon': Icons.chat_bubble_rounded, 'color': AppTheme.primary, 'route': '/chat'},
      {'title': 'AI Tutor', 'icon': Icons.school_rounded, 'color': AppTheme.secondary, 'route': '/tutor'},
      {'title': 'Coding Hub', 'icon': Icons.code_rounded, 'color': AppTheme.accent, 'route': '/coding'},
      {'title': 'Translator', 'icon': Icons.translate_rounded, 'color': AppTheme.emerald, 'route': '/translator'},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return InkWell(
          onTap: () => context.go(action['route'] as String),
          borderRadius: BorderRadius.circular(16),
          child: GlassCard(
            padding: const EdgeInsets.all(8),
            bgOpacity: 0.08,
            borderOpacity: 0.1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: (action['color'] as Color).withValues(alpha: 0.15),
                  child: Icon(action['icon'] as IconData, color: action['color'] as Color, size: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  action['title'] as String,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActionsRow2(BuildContext context) {
    final actions = [
      {'title': 'Resume', 'icon': Icons.description_rounded, 'color': AppTheme.amber, 'route': '/resume'},
      {'title': 'Flashcards', 'icon': Icons.style_rounded, 'color': AppTheme.rose, 'route': '/flashcards'},
      {'title': 'Interview', 'icon': Icons.record_voice_over_rounded, 'color': AppTheme.primary, 'route': '/interview'},
      {'title': 'Image AI', 'icon': Icons.image_search_rounded, 'color': AppTheme.secondary, 'route': '/image-ai'},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemCount: actions.length,
      itemBuilder: (context, index) {
        final action = actions[index];
        return InkWell(
          onTap: () => context.go(action['route'] as String),
          borderRadius: BorderRadius.circular(16),
          child: GlassCard(
            padding: const EdgeInsets.all(8),
            bgOpacity: 0.08,
            borderOpacity: 0.1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: (action['color'] as Color).withValues(alpha: 0.15),
                  child: Icon(action['icon'] as IconData, color: action['color'] as Color, size: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  action['title'] as String,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContinueLearning(BuildContext context) {
    return GlassCard(
      onTap: () => context.go('/tutor'),
      bgOpacity: 0.08,
      borderOpacity: 0.12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Flutter',
                  style: TextStyle(color: AppTheme.secondary, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const Text(
                '45% Complete',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondaryDark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Unit 3: Custom Painters & Animations',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0.45,
              backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.white12 : Colors.black12,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.secondary),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyChallenge(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      bgOpacity: 0.1,
      borderOpacity: 0.15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.military_tech_rounded, color: AppTheme.accent),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'DAILY CHALLENGE',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.accent, letterSpacing: 1.2),
                ),
              ),
              TextButton.icon(
                onPressed: _isLoadingChallenge ? null : _generateNewChallenge,
                icon: _isLoadingChallenge
                    ? const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 14, color: AppTheme.accent),
                label: const Text('New AI', style: TextStyle(fontSize: 11, color: AppTheme.accent)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _challengeTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 6),
          Text(
            _challengeDesc,
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              final prompt = Uri.encodeComponent('$_challengeTitle: $_challengeDesc');
              context.go('/chat?prompt=$prompt');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Start Challenge'),
          ),
        ],
      ),
    );
  }
}
