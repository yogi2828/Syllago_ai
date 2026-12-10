import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/theme/theme_controller.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/features/auth/auth_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showPrivacyPolicy(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text('Privacy Policy', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Syllago AI is committed to protecting your privacy. This policy outlines how we handle and protect user data.',
                      style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    _buildSectionHeader('1. Data Isolation'),
                    _buildSectionBody(
                      'All local user data, including study goals, planner checklist entries, and chat logs, are securely scoped using your unique account ID. Users logging into the same device will never have access to each other\'s local data caches.',
                      isDark,
                    ),
                    _buildSectionHeader('2. Authentication Security'),
                    _buildSectionBody(
                      'We integrate Google Identity and Firebase Authentication services to secure login sessions. Passwords are encrypted by Google and never stored on our local databases.',
                      isDark,
                    ),
                    _buildSectionHeader('3. AI Query Processing'),
                    _buildSectionBody(
                      'Any prompts, voice inputs, or images you upload to the chatbot, AI Tutor, and Translator are processed via the Google Gemini API to return real-time responses. These inputs are not used to train AI models unless explicit consent is provided.',
                      isDark,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutUs(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text('About Syllago AI', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.primary,
                      child: Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 36),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Syllago AI Super App',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Text(
                      'Version 1.0.0',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Syllago AI was developed by a team of forward-thinking engineers to democratize personalized education, coding support, and professional productivity tools. By combining dynamic AI capabilities (Gemini) into a single glassmorphic super-application, we aim to deliver unlimited possibilities directly to your pocket.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13, height: 1.6),
                    ),
                    const SizedBox(height: 24),
                    const Text('Development Team:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('• Core AI Architects: Syllago AI Labs'),
                    const Text('• UX Design Lead: Sylago Engineering'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.secondary)),
    );
  }

  Widget _buildSectionBody(String text, bool isDark) {
    return Text(text, style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 12, height: 1.5));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeControllerProvider);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 50,
              backgroundColor: AppTheme.secondary,
              child: Icon(Icons.person_rounded, size: 60, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              user?.displayName ?? 'Syllago AI User',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            Text(
              user?.email ?? 'student@syllago.ai',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black54),
            ),
            const SizedBox(height: 24),
            GlassCard(
              bgOpacity: isDark ? 0.08 : 0.04,
              borderOpacity: isDark ? 0.15 : 0.2,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _buildProfileTile(
                    Icons.brush_rounded, 
                    'Theme Preferences', 
                    themeMode == ThemeMode.dark ? 'Currently Dark Mode' : 'Currently Light Mode', 
                    AppTheme.primary, 
                    isDark,
                    onTap: () => ref.read(themeControllerProvider.notifier).toggleTheme(),
                  ),
                  Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
                  _buildProfileTile(
                    Icons.lock_rounded, 
                    'Privacy Policy', 
                    'Data storage and user isolation details', 
                    AppTheme.emerald, 
                    isDark,
                    onTap: () => _showPrivacyPolicy(context, isDark),
                  ),
                  Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
                  _buildProfileTile(
                    Icons.info_rounded, 
                    'About Us', 
                    'Meet the developers and Syllago team', 
                    AppTheme.accent, 
                    isDark,
                    onTap: () => _showAboutUs(context, isDark),
                  ),
                  Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
                  _buildProfileTile(
                    Icons.logout_rounded, 
                    'Logout', 
                    'Sign out of your Syllago account', 
                    Colors.redAccent, 
                    isDark,
                    onTap: () async {
                      await ref.read(authControllerProvider.notifier).signOut();
                      if (context.mounted) {
                        context.go('/login');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GlassCard(
              bgOpacity: isDark ? 0.04 : 0.02,
              borderOpacity: isDark ? 0.08 : 0.15,
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStat('Streak', '12 Days', AppTheme.primary, isDark),
                  _buildStat('Finished Courses', '3', AppTheme.secondary, isDark),
                  _buildStat('Trained Prompts', '45', AppTheme.accent, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTile(IconData icon, String title, String subtitle, Color iconColor, bool isDark, {VoidCallback? onTap}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: iconColor.withValues(alpha: 0.15),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 11, color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black54)),
      trailing: Icon(Icons.chevron_right_rounded, color: isDark ? Colors.white30 : Colors.black38, size: 20),
      onTap: onTap ?? () {},
    );
  }

  Widget _buildStat(String label, String value, Color color, bool isDark) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black54)),
      ],
    );
  }
}
