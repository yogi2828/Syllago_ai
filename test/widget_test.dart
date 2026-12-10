import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syllago_ai/core/config/env_config.dart';
import 'package:syllago_ai/core/services/notification_service.dart';
import 'package:syllago_ai/core/theme/theme_controller.dart';
import 'package:syllago_ai/features/chat/chat_screen.dart';
import 'package:syllago_ai/features/image_ai/image_ai_screen.dart';
import 'package:syllago_ai/features/interview/interview_screen.dart';
import 'package:syllago_ai/features/planner/planner_screen.dart';
import 'package:syllago_ai/features/tutor/lesson_screen.dart';
import 'package:syllago_ai/main.dart';

void main() {
  testWidgets('SyllagoApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const SyllagoApp(),
      ),
    );

    expect(find.text('Syllago AI'), findsWidgets);

    // Advance past the 2500ms SplashScreen timer so no pending timers remain.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Get Started'), findsOneWidget);
  });

  test('LessonState preserves selectedAnswer when submitting quiz', () {
    const initial = LessonState(selectedAnswer: 2, score: 0, quizSubmitted: false);
    final submitted = initial.copyWith(score: 1, quizSubmitted: true);
    expect(submitted.selectedAnswer, 2);

    final cleared = submitted.copyWith(clearSelectedAnswer: true);
    expect(cleared.selectedAnswer, isNull);
  });

  test('InterviewState preserves expandedIndex across updates', () {
    const initial = InterviewState(expandedIndex: 1, isGeneratingAnswer: true);
    final finished = initial.copyWith(isGeneratingAnswer: false);
    expect(finished.expandedIndex, 1);

    final collapsed = finished.copyWith(clearExpanded: true);
    expect(collapsed.expandedIndex, isNull);
  });

  test('PlannerState clearMonthPlan clears active monthly plan', () {
    final plan = MonthPlan(
      topic: 'Flutter',
      targetHours: 2,
      dailyMilestones: {1: 'Widgets'},
      completedDays: const [1],
    );
    final state = PlannerState(monthPlan: plan);
    expect(state.monthPlan, isNotNull);

    final cleared = state.copyWith(clearMonthPlan: true);
    expect(cleared.monthPlan, isNull);
  });

  test('NotificationNotifier adds, marks read, and clears notifications', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(notificationProvider.notifier);
    final initialCount = container.read(notificationProvider).items.length;

    notifier.addLocalNotification(
      title: 'Test Reminder',
      body: 'Keep studying!',
    );
    expect(container.read(notificationProvider).items.length, initialCount + 1);
    expect(container.read(notificationProvider).unreadCount, initialCount + 1);

    notifier.markAllRead();
    expect(container.read(notificationProvider).unreadCount, 0);

    notifier.clearAll();
    expect(container.read(notificationProvider).items, isEmpty);
  });

  test('ImageGenNotifier manages styles, aspect ratios, history, cooldown, and API keys', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(imageGenProvider.notifier);
    notifier.setStyle('Cyberpunk');
    notifier.setAspectRatio('16:9');
    expect(container.read(imageGenProvider).selectedStyle, 'Cyberpunk');
    expect(container.read(imageGenProvider).selectedAspect, '16:9');

    expect(
      ImageGenNotifier.parseCooldownSeconds('Free limit reached: 1 image every 45 seconds per IP. Retry after 39s'),
      39,
    );
    expect(ImageGenNotifier.parseCooldownSeconds('Unrelated error'), 0);

    await notifier.saveApiKeys(hfKey: 'hf_test_123', pollinationsKey: 'sk_test_456');
    final keys = notifier.getConfiguredKeys();
    expect(keys.hfKey, 'hf_test_123');
    expect(keys.pollinationsKey, 'sk_test_456');

    final item = GeneratedImageItem(
      bytes: Uint8List.fromList([1, 2, 3]),
      prompt: 'Neon owl',
      style: 'Cyberpunk',
      aspectRatio: '16:9',
      imageUrl: 'https://example.com/owl.jpg',
      createdAt: DateTime(2026),
    );
    notifier.selectHistoryItem(item);
    final selectedState = container.read(imageGenProvider);
    expect(selectedState.imageBytes, item.bytes);
    expect(selectedState.lastPrompt, 'Neon owl');
    expect(selectedState.imageUrl, 'https://example.com/owl.jpg');

    notifier.clearImage();
    expect(container.read(imageGenProvider).imageBytes, isNull);
  });

  testWidgets('ImageAiScreen renders without overflow and switches between Create Art and Vision AI', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          home: ImageAiScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Image AI Studio'), findsOneWidget);
    expect(find.text('Create Art'), findsOneWidget);
    expect(find.text('Vision AI'), findsOneWidget);
    expect(find.text('Generate Artwork'), findsOneWidget);

    await tester.tap(find.text('Vision AI'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Analyze Notes, Diagrams & Photos'), findsOneWidget);
  });

  testWidgets('ChatScreen and PlannerScreen render cleanly without overflow', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: ChatScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('AI Assistant'), findsOneWidget);
    expect(find.text('Start a Conversation'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: PlannerScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Study Planner'), findsOneWidget);
    expect(find.text('Focus & Tasks'), findsOneWidget);
    expect(find.text('AI Monthly Plan'), findsOneWidget);

    expect(EnvConfig.isConfigured('your_test_key'), isFalse);
    expect(EnvConfig.isConfigured('cfut_valid'), isTrue);
  });
}
