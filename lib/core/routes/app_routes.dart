import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:syllago_ai/core/widgets/shell_layout.dart';
import 'package:syllago_ai/features/home/home_screen.dart';
import 'package:syllago_ai/features/chat/chat_screen.dart';
import 'package:syllago_ai/features/tutor/tutor_screen.dart';
import 'package:syllago_ai/features/tutor/lesson_screen.dart';
import 'package:syllago_ai/features/tools/tools_screen.dart';
import 'package:syllago_ai/features/profile/profile_screen.dart';
import 'package:syllago_ai/features/translator/translator_screen.dart';
import 'package:syllago_ai/features/coding/coding_screen.dart';
import 'package:syllago_ai/features/resume/resume_screen.dart';
import 'package:syllago_ai/features/flashcards/flashcards_screen.dart';
import 'package:syllago_ai/features/planner/planner_screen.dart';
import 'package:syllago_ai/features/interview/interview_screen.dart';
import 'package:syllago_ai/features/image_ai/image_ai_screen.dart';
import 'package:syllago_ai/features/auth/login_screen.dart';
import 'package:syllago_ai/features/splash/splash_screen.dart';
import 'package:syllago_ai/features/landing/landing_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

class AppRouter {
  static final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final user = Firebase.apps.isNotEmpty
          ? FirebaseAuth.instance.currentUser
          : null;
      final location = state.uri.path;
      final isSplash = location == '/splash';
      final isLanding = location == '/landing';
      final isLoggingIn = location == '/login';

      // Let splash screen handle itself (it checks auth and redirects after delay)
      if (isSplash) return null;

      // If user is not logged in, they can only be on landing or login
      if (user == null) {
        if (!isLanding && !isLoggingIn) {
          return '/landing';
        }
        return null;
      }
      
      // If user IS logged in, they shouldn't see landing or login pages
      if (isLoggingIn || isLanding) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/landing',
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return ShellLayout(child: child);
        },
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/chat',
            builder: (context, state) {
              final prompt = state.uri.queryParameters['prompt'];
              return ChatScreen(initialPrompt: prompt);
            },
          ),
          GoRoute(
            path: '/tutor',
            builder: (context, state) => const TutorScreen(),
          ),
          GoRoute(
            path: '/tutor/lesson',
            builder: (context, state) {
              final category = state.uri.queryParameters['category'] ?? 'Programming';
              return LessonScreen(category: category);
            },
          ),
          GoRoute(
            path: '/tools',
            builder: (context, state) => const ToolsScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/translator',
            builder: (context, state) => const TranslatorScreen(),
          ),
          GoRoute(
            path: '/coding',
            builder: (context, state) => const CodingScreen(),
          ),
          GoRoute(
            path: '/resume',
            builder: (context, state) => const ResumeScreen(),
          ),
          GoRoute(
            path: '/flashcards',
            builder: (context, state) => const FlashcardsScreen(),
          ),
          GoRoute(
            path: '/planner',
            builder: (context, state) => const PlannerScreen(),
          ),
          GoRoute(
            path: '/interview',
            builder: (context, state) => const InterviewScreen(),
          ),
          GoRoute(
            path: '/image-ai',
            builder: (context, state) => const ImageAiScreen(),
          ),
        ],
      ),
    ],
  );
}
