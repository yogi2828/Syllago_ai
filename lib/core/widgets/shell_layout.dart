import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/services/notification_service.dart';
import 'package:syllago_ai/core/theme/theme_controller.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/features/auth/auth_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class ShellLayout extends ConsumerWidget {
  final Widget child;

  const ShellLayout({super.key, required this.child});

  int _getCurrentIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/chat')) return 1;
    if (location.startsWith('/tutor')) return 2;
    if (location.startsWith('/tools')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0; // Default is Home (/)
  }

  void _onItemTapped(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/chat');
        break;
      case 2:
        context.go('/tutor');
        break;
      case 3:
        context.go('/tools');
        break;
      case 4:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = _getCurrentIndex(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: false, // Prevents bottom navigation bar from overlapping input fields
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [AppTheme.primary, AppTheme.secondary, AppTheme.accent],
          ).createShader(bounds),
          child: const Text(
            'Syllago AI',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () {
              ref.read(themeControllerProvider.notifier).toggleTheme();
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              final unread = ref.watch(notificationProvider).unreadCount;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    tooltip: 'Open-API Notifications',
                    onPressed: () => _showNotificationsSheet(context, isDark),
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppTheme.rose,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      drawer: _buildDrawer(context, ref, isDark),
      body: SafeArea(
        bottom: false,
        child: child,
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
        child: GlassCard(
          padding: EdgeInsets.zero,
          radius: 24,
          bgOpacity: 0.12,
          borderOpacity: 0.15,
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(context, 0, Icons.home_rounded, 'Home', currentIndex, isDark),
                _buildNavItem(context, 1, Icons.android_rounded, 'AI Chat', currentIndex, isDark),
                _buildNavItem(context, 2, Icons.school_rounded, 'AI Tutor', currentIndex, isDark),
                _buildNavItem(context, 3, Icons.handyman_rounded, 'Tools', currentIndex, isDark),
                _buildNavItem(context, 4, Icons.person_rounded, 'Profile', currentIndex, isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, int index, IconData icon, String label, int currentIndex, bool isDark) {
    final isSelected = index == currentIndex;
    final activeColor = index == 0 
        ? AppTheme.primary 
        : index == 1 
            ? AppTheme.secondary 
            : index == 2 
                ? AppTheme.accent 
                : index == 3 
                    ? AppTheme.emerald 
                    : AppTheme.primary;

    return Expanded(
      child: InkWell(
        onTap: () => _onItemTapped(context, index),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? activeColor.withValues(alpha: 0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: isSelected ? activeColor : (isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
                size: isSelected ? 26 : 24,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? activeColor : (isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref, bool isDark) {
    final user = Firebase.apps.isNotEmpty ? FirebaseAuth.instance.currentUser : null;
    return Drawer(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primary, isDark ? AppTheme.darkBg : AppTheme.lightBg],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppTheme.secondary,
                  child: Icon(Icons.person_rounded, size: 35, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  user?.displayName?.isNotEmpty == true ? user!.displayName! : 'Syllago AI User',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  user?.email ?? 'student@syllago.ai',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          _buildDrawerItem(context, Icons.dashboard_rounded, 'Dashboard', () => context.go('/'), isDark),
          _buildDrawerItem(context, Icons.translate_rounded, 'Translator', () => context.go('/translator'), isDark),
          _buildDrawerItem(context, Icons.code_rounded, 'Coding Hub', () => context.go('/coding'), isDark),
          _buildDrawerItem(context, Icons.description_rounded, 'Resume Builder', () => context.go('/resume'), isDark),
          _buildDrawerItem(context, Icons.style_rounded, 'Flashcards', () => context.go('/flashcards'), isDark),
          _buildDrawerItem(context, Icons.timer_rounded, 'Study Planner', () => context.go('/planner'), isDark),
          _buildDrawerItem(context, Icons.record_voice_over_rounded, 'Interview Prep', () => context.go('/interview'), isDark),
          Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
          _buildDrawerItem(context, Icons.bookmark_rounded, 'Interview Bookmarks', () => context.go('/interview'), isDark),
          _buildDrawerItem(context, Icons.image_search_rounded, 'Image AI', () => context.go('/image-ai'), isDark),
          _buildDrawerItem(context, Icons.history_rounded, 'Chat History', () => context.go('/chat'), isDark),
          Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
          _buildDrawerItem(context, Icons.settings_rounded, 'Settings', () => context.go('/profile'), isDark),
          _buildDrawerItem(context, Icons.feedback_rounded, 'Feedback', () => _showFeedbackDialog(context, isDark), isDark),
          _buildDrawerItem(context, Icons.info_rounded, 'About Syllago AI', () {
            showAboutDialog(
              context: context,
              applicationName: 'Syllago AI',
              applicationVersion: '1.0.0',
              applicationLegalese: 'All-in-one AI learning, coding, and productivity companion.',
            );
          }, isDark),
          Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
          _buildDrawerItem(context, Icons.logout_rounded, 'Logout', () async {
            await ref.read(authControllerProvider.notifier).signOut();
            if (context.mounted) {
              context.go('/login');
            }
          }, isDark, color: Colors.redAccent),
        ],
      ),
    );
  }

  void _showNotificationsSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NotificationsSheet(parentContext: context, isDark: isDark),
    );
  }

  void _showFeedbackDialog(BuildContext context, bool isDark) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        title: const Text('Send Feedback'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Share a suggestion or report an issue...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Thanks for your feedback!')),
              );
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Widget _buildDrawerItem(BuildContext context, IconData icon, String title, VoidCallback onTap, bool isDark, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? (isDark ? Colors.white70 : Colors.black54)),
      title: Text(title, style: TextStyle(color: color ?? (isDark ? Colors.white.withValues(alpha: 0.9) : Colors.black87))),
      onTap: () {
        Navigator.pop(context); // Close the drawer
        onTap();
      },
    );
  }
}

class _NotificationsSheet extends ConsumerWidget {
  final BuildContext parentContext;
  final bool isDark;

  const _NotificationsSheet({required this.parentContext, required this.isDark});

  void _editTopicDialog(BuildContext context, WidgetRef ref, String currentTopic) {
    final controller = TextEditingController(text: currentTopic);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        title: const Text('Open-Source ntfy.sh Topic'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Subscribe to any public ntfy.sh topic (open-source push without accounts or API keys):',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Topic name',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ref.read(notificationProvider.notifier).setNtfyTopic(controller.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              await ref.read(notificationProvider.notifier).refreshOpenNotifications();
            },
            child: const Text('Save & Sync'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationProvider);
    final notifier = ref.read(notificationProvider.notifier);

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.notifications_active_rounded, color: AppTheme.secondary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Open-API Notifications',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Refresh (ntfy.sh + HN + AI)',
                onPressed: state.isRefreshing ? null : () => notifier.refreshOpenNotifications(),
                icon: state.isRefreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.secondary),
                      )
                    : const Icon(Icons.refresh_rounded, color: AppTheme.secondary),
              ),
              if (state.unreadCount > 0)
                IconButton(
                  tooltip: 'Mark all read',
                  onPressed: notifier.markAllRead,
                  icon: const Icon(Icons.done_all_rounded, color: AppTheme.emerald),
                ),
              if (state.items.isNotEmpty)
                IconButton(
                  tooltip: 'Clear all',
                  onPressed: notifier.clearAll,
                  icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.podcasts_rounded, size: 16, color: AppTheme.primary),
                label: Text('ntfy.sh/${state.ntfyTopic}', style: const TextStyle(fontSize: 11)),
                onPressed: () => _editTopicDialog(context, ref, state.ntfyTopic),
              ),
              ActionChip(
                avatar: const Icon(Icons.send_rounded, size: 16, color: AppTheme.emerald),
                label: const Text('Send ntfy Test', style: TextStyle(fontSize: 11)),
                onPressed: () async {
                  final ok = await notifier.sendNtfyNotification(
                    title: 'Syllago AI Study Reminder',
                    message: 'Time for a 25-minute Pomodoro study session!',
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Sent via open-source ntfy.sh/${state.ntfyTopic}!'
                              : 'Could not reach ntfy.sh right now.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          if (state.statusMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              state.statusMessage!,
              style: const TextStyle(fontSize: 11, color: AppTheme.secondary),
            ),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: state.items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.notifications_none_rounded, size: 48, color: Colors.grey),
                        const SizedBox(height: 10),
                        const Text('No notifications yet.', style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: state.isRefreshing ? null : () => notifier.refreshOpenNotifications(),
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: const Text('Sync Open Feeds + AI Tip'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: state.items.length,
                    itemBuilder: (context, index) {
                      final item = state.items[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          onTap: () {
                            notifier.markRead(item.id);
                            if (item.route != null && item.route!.isNotEmpty) {
                              Navigator.pop(context);
                              parentContext.go(item.route!);
                            }
                          },
                          padding: const EdgeInsets.all(12),
                          bgOpacity: item.isRead ? 0.04 : 0.1,
                          borderOpacity: item.isRead ? 0.08 : 0.25,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (!item.isRead)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.only(right: 6),
                                      decoration: const BoxDecoration(
                                        color: AppTheme.rose,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primary.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.source,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.secondary,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${item.timestamp.hour.toString().padLeft(2, '0')}:${item.timestamp.minute.toString().padLeft(2, '0')}',
                                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.body,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
