import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark 
                ? [AppTheme.darkBg, const Color(0xFF161b2b), AppTheme.darkBg]
                : [AppTheme.lightBg, Colors.white, AppTheme.lightBg],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.3),
                          blurRadius: 30,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  )
                  .animate()
                  .scale(duration: 800.ms, curve: Curves.easeOutBack)
                  .fadeIn(duration: 800.ms),
                ),
                const SizedBox(height: 32),
                
                // Welcome Text
                Text(
                  'Welcome to',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : Colors.black54,
                    letterSpacing: 1.2,
                  ),
                )
                .animate()
                .fadeIn(duration: 500.ms, delay: 300.ms)
                .slideY(begin: 0.2, end: 0, duration: 500.ms, delay: 300.ms),
                
                const SizedBox(height: 8),
                
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [AppTheme.primary, AppTheme.secondary, AppTheme.accent],
                  ).createShader(bounds),
                  child: const Text(
                    'Syllago AI',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 500.ms)
                .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 500.ms),
                
                const SizedBox(height: 16),
                
                Text(
                  'Your Complete AI Learning Companion',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: isDark ? Colors.white60 : Colors.black54,
                    height: 1.5,
                  ),
                )
                .animate()
                .fadeIn(duration: 600.ms, delay: 700.ms),
                
                const SizedBox(height: 48),
                
                // Feature Grid
                _buildFeatureRow(
                  context,
                  icon: Icons.school_rounded,
                  color: AppTheme.secondary,
                  title: 'AI Tutor',
                  desc: 'Generate interactive lessons and quizzes dynamically.',
                  delay: 900,
                ),
                const SizedBox(height: 16),
                _buildFeatureRow(
                  context,
                  icon: Icons.code_rounded,
                  color: AppTheme.emerald,
                  title: 'Coding Hub',
                  desc: 'Write, explain, and debug code with AI assistance.',
                  delay: 1100,
                ),
                const SizedBox(height: 16),
                _buildFeatureRow(
                  context,
                  icon: Icons.auto_awesome_rounded,
                  color: AppTheme.accent,
                  title: 'Image Generator',
                  desc: 'Create stunning images instantly using advanced AI.',
                  delay: 1300,
                ),
                
                const SizedBox(height: 64),
                
                // Get Started Button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () => context.go('/login'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Get Started',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: 800.ms, delay: 1600.ms)
                .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1), duration: 800.ms, delay: 1600.ms),
                
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(BuildContext context, {required IconData icon, required Color color, required String title, required String desc, required int delay}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      bgOpacity: 0.08,
      borderOpacity: 0.1,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms, delay: delay.ms).slideX(begin: 0.1, end: 0, duration: 600.ms, delay: delay.ms);
  }
}
