import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tools = [
      {'title': 'Coding Hub', 'desc': 'Debug, explain, optimize, and generate code.', 'icon': Icons.code_rounded, 'color': AppTheme.primary, 'route': '/coding'},
      {'title': 'Resume Builder', 'desc': 'ATS-friendly templates & AI writer.', 'icon': Icons.description_rounded, 'color': AppTheme.secondary, 'route': '/resume'},
      {'title': 'AI Translator', 'desc': 'Translate text across 25+ languages.', 'icon': Icons.translate_rounded, 'color': AppTheme.accent, 'route': '/translator'},
      {'title': 'Flashcards', 'desc': 'Study with AI-curated flip cards.', 'icon': Icons.style_rounded, 'color': AppTheme.emerald, 'route': '/flashcards'},
      {'title': 'Interview Prep', 'desc': 'HR, technical questions & AI answers.', 'icon': Icons.record_voice_over_rounded, 'color': AppTheme.amber, 'route': '/interview'},
      {'title': 'Study Planner', 'desc': 'Pomodoro timer & daily schedule.', 'icon': Icons.timer_rounded, 'color': AppTheme.rose, 'route': '/planner'},
      {'title': 'Image AI', 'desc': 'Generate AI art, OCR & visual Q&A.', 'icon': Icons.image_search_rounded, 'color': AppTheme.primary, 'route': '/image-ai'},
      {'title': 'Study Chat', 'desc': 'Summarize pasted notes, images & chat.', 'icon': Icons.chat_bubble_outline_rounded, 'color': AppTheme.secondary, 'route': '/chat'},
    ];

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Developer & Study Tools',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              'Boost your learning and programming workflow with advanced AI-powered utilities.',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tools.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
              ),
              itemBuilder: (context, index) {
                final tool = tools[index];
                return GlassCard(
                  onTap: () => context.go(tool['route'] as String),
                  padding: const EdgeInsets.all(12),
                  bgOpacity: 0.08,
                  borderOpacity: 0.1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: (tool['color'] as Color).withValues(alpha: 0.15),
                        child: Icon(tool['icon'] as IconData, color: tool['color'] as Color, size: 20),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tool['title'] as String,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          tool['desc'] as String,
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black54),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
