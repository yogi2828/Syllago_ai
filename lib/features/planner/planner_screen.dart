import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/widgets/studio_widgets.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:syllago_ai/core/services/notification_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// --- Models ---
class StudyTask {
  final String id;
  final String title;
  final bool isCompleted;

  StudyTask({required this.id, required this.title, this.isCompleted = false});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'isCompleted': isCompleted};
  factory StudyTask.fromJson(Map<String, dynamic> json) => StudyTask(
    id: json['id'] ?? '',
    title: json['title'] ?? '',
    isCompleted: json['isCompleted'] ?? false,
  );

  StudyTask copyWith({bool? isCompleted}) => StudyTask(id: id, title: title, isCompleted: isCompleted ?? this.isCompleted);
}

class MonthPlan {
  final String topic;
  final int targetHours;
  final Map<int, String> dailyMilestones; // Day number -> Milestone text
  final List<int> completedDays; // List of completed day numbers

  MonthPlan({
    required this.topic,
    required this.targetHours,
    required this.dailyMilestones,
    required this.completedDays,
  });

  Map<String, dynamic> toJson() => {
    'topic': topic,
    'targetHours': targetHours,
    'dailyMilestones': dailyMilestones.map((k, v) => MapEntry(k.toString(), v)),
    'completedDays': completedDays,
  };

  factory MonthPlan.fromJson(Map<String, dynamic> json) {
    final rawMilestones = json['dailyMilestones'] as Map<String, dynamic>? ?? {};
    final milestones = rawMilestones.map((k, v) => MapEntry(int.parse(k), v.toString()));
    return MonthPlan(
      topic: json['topic'] ?? '',
      targetHours: json['targetHours'] ?? 2,
      dailyMilestones: milestones,
      completedDays: List<int>.from(json['completedDays'] ?? []),
    );
  }
}

// --- State ---
class PlannerState {
  final int pomodoroMinutes;
  final int secondsRemaining;
  final bool isRunning;
  final int sessionsCompleted;
  final int quoteIndex;
  final List<StudyTask> tasks;
  final MonthPlan? monthPlan;
  final bool isGeneratingPlan;
  final bool isSuggestingTasks;
  final String? liveQuote;
  final String? planError;

  const PlannerState({
    this.pomodoroMinutes = 25,
    this.secondsRemaining = 25 * 60,
    this.isRunning = false,
    this.sessionsCompleted = 0,
    this.quoteIndex = 0,
    this.tasks = const [],
    this.monthPlan,
    this.isGeneratingPlan = false,
    this.isSuggestingTasks = false,
    this.liveQuote,
    this.planError,
  });

  PlannerState copyWith({
    int? pomodoroMinutes,
    int? secondsRemaining,
    bool? isRunning,
    int? sessionsCompleted,
    int? quoteIndex,
    List<StudyTask>? tasks,
    MonthPlan? monthPlan,
    bool clearMonthPlan = false,
    bool? isGeneratingPlan,
    bool? isSuggestingTasks,
    String? liveQuote,
    String? planError,
  }) {
    return PlannerState(
      pomodoroMinutes: pomodoroMinutes ?? this.pomodoroMinutes,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      isRunning: isRunning ?? this.isRunning,
      sessionsCompleted: sessionsCompleted ?? this.sessionsCompleted,
      quoteIndex: quoteIndex ?? this.quoteIndex,
      tasks: tasks ?? this.tasks,
      monthPlan: clearMonthPlan ? null : (monthPlan ?? this.monthPlan),
      isGeneratingPlan: isGeneratingPlan ?? this.isGeneratingPlan,
      isSuggestingTasks: isSuggestingTasks ?? this.isSuggestingTasks,
      liveQuote: liveQuote ?? this.liveQuote,
      planError: planError,
    );
  }

  String get formattedTime {
    final min = (secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final sec = (secondsRemaining % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  double get progress {
    final total = pomodoroMinutes * 60;
    if (total == 0) return 0;
    return 1.0 - (secondsRemaining / total);
  }

  double get consistencyScore {
    if (monthPlan == null || monthPlan!.dailyMilestones.isEmpty) return 0;
    return (monthPlan!.completedDays.length / 30) * 100;
  }
}

class PlannerNotifier extends Notifier<PlannerState> {
  Timer? _timer;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  String get _tasksKey => '${_uid}_planner_tasks_v2';
  String get _planKey => '${_uid}_planner_month_plan_v2';

  @override
  PlannerState build() {
    ref.onDispose(() => _timer?.cancel());
    _loadState();
    return const PlannerState();
  }

  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load daily tasks
      final tasksStr = prefs.getStringList(_tasksKey);
      List<StudyTask> loadedTasks = [];
      if (tasksStr != null) {
        loadedTasks = tasksStr.map((item) => StudyTask.fromJson(jsonDecode(item))).toList();
      }

      // Load monthly plan
      final planJson = prefs.getString(_planKey);
      MonthPlan? loadedPlan;
      if (planJson != null) {
        loadedPlan = MonthPlan.fromJson(jsonDecode(planJson));
      }

      state = state.copyWith(tasks: loadedTasks, monthPlan: loadedPlan);
    } catch (_) {}
  }

  Future<void> _saveTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tasksStr = state.tasks.map((t) => jsonEncode(t.toJson())).toList();
      await prefs.setStringList(_tasksKey, tasksStr);
    } catch (_) {}
  }

  Future<void> _savePlan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (state.monthPlan != null) {
        await prefs.setString(_planKey, jsonEncode(state.monthPlan!.toJson()));
      } else {
        await prefs.remove(_planKey);
      }
    } catch (_) {}
  }

  // Task Actions
  void addTask(String title) {
    if (title.trim().isEmpty) return;
    final newTask = StudyTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title.trim(),
    );
    state = state.copyWith(tasks: [...state.tasks, newTask]);
    _saveTasks();
  }

  void toggleTask(String id) {
    final updated = state.tasks.map((t) {
      if (t.id == id) return t.copyWith(isCompleted: !t.isCompleted);
      return t;
    }).toList();
    state = state.copyWith(tasks: updated);
    _saveTasks();
  }

  void deleteTask(String id) {
    final updated = state.tasks.where((t) => t.id != id).toList();
    state = state.copyWith(tasks: updated);
    _saveTasks();
  }

  // Monthly AI Plan Actions
  Future<void> generateMonthlyPlan(AiService aiService, String topic, int hours) async {
    if (topic.trim().isEmpty) return;
    if (!aiService.hasApiKey) {
      state = state.copyWith(
        isGeneratingPlan: false,
        planError: 'Gemini API key is not configured. Add GEMINI_API_KEY to .env and restart.',
      );
      return;
    }
    state = state.copyWith(isGeneratingPlan: true);

    try {
      final prompt = 'Create a 30-day study roadmap for the topic "$topic" studying $hours hours per day. '
          'Respond ONLY with a JSON array where each object represents a day and has "day" (1 to 30) and "milestone" (brief string) keys. '
          'Do not use any markdown formatting or wrapper tags.';
      
      final response = await aiService.model.generateContent([Content.text(prompt)]);
      final text = response.text;
      
      if (text == null) throw Exception('Empty response from AI');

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
      final milestones = <int, String>{};
      for (final item in parsed) {
        final day = int.tryParse(item['day'].toString()) ?? 1;
        milestones[day] = item['milestone']?.toString() ?? 'Study Topic';
      }

      final newPlan = MonthPlan(
        topic: topic,
        targetHours: hours,
        dailyMilestones: milestones,
        completedDays: [],
      );

      state = state.copyWith(monthPlan: newPlan, isGeneratingPlan: false, planError: null);
      await _savePlan();
    } catch (e) {
      state = state.copyWith(
        isGeneratingPlan: false,
        planError: 'Could not generate plan: $e',
      );
    }
  }

  void toggleDayCompleted(int dayNum) {
    if (state.monthPlan == null) return;
    final plan = state.monthPlan!;
    final updatedCompleted = List<int>.from(plan.completedDays);
    if (updatedCompleted.contains(dayNum)) {
      updatedCompleted.remove(dayNum);
    } else {
      updatedCompleted.add(dayNum);
    }

    state = state.copyWith(
      monthPlan: MonthPlan(
        topic: plan.topic,
        targetHours: plan.targetHours,
        dailyMilestones: plan.dailyMilestones,
        completedDays: updatedCompleted,
      ),
    );
    _savePlan();
  }

  void clearPlan() {
    state = state.copyWith(clearMonthPlan: true);
    _savePlan();
  }

  // Timer Actions
  void startPause() {
    if (state.isRunning) {
      _timer?.cancel();
      state = state.copyWith(isRunning: false);
    } else {
      state = state.copyWith(isRunning: true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (state.secondsRemaining > 0) {
          state = state.copyWith(secondsRemaining: state.secondsRemaining - 1);
        } else {
          _timer?.cancel();
          final completed = state.sessionsCompleted + 1;
          state = state.copyWith(
            isRunning: false,
            sessionsCompleted: completed,
          );
          try {
            ref.read(notificationProvider.notifier).addLocalNotification(
              title: 'Focus Session Complete!',
              body: 'Completed ${state.pomodoroMinutes}m study block (Total today: $completed).',
              source: 'Pomodoro Timer',
              route: '/planner',
            );
          } catch (_) {}
        }
      });
    }
  }

  void reset() {
    _timer?.cancel();
    state = state.copyWith(
      secondsRemaining: state.pomodoroMinutes * 60,
      isRunning: false,
    );
  }

  void setDuration(int minutes) {
    _timer?.cancel();
    state = state.copyWith(
      pomodoroMinutes: minutes,
      secondsRemaining: minutes * 60,
      isRunning: false,
    );
  }

  Future<void> nextQuote() async {
    state = state.copyWith(quoteIndex: (state.quoteIndex + 1) % _quotes.length);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse('https://dummyjson.com/quotes/random'));
      final res = await req.close().timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
        final q = data['quote']?.toString();
        final a = data['author']?.toString();
        if (q != null && q.isNotEmpty) {
          state = state.copyWith(liveQuote: '"$q" — ${a ?? 'Unknown'}');
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
  }

  Future<void> suggestTasksWithAI(AiService aiService) async {
    if (!aiService.hasApiKey || state.isSuggestingTasks) return;
    state = state.copyWith(isSuggestingTasks: true);
    try {
      final topic = state.monthPlan?.topic ?? 'Flutter & Data Structures';
      final prompt =
          'Suggest 3 concise, actionable study tasks for today on "$topic". '
          'Respond ONLY with a raw JSON array of 3 short strings.';
      final res = await aiService.model.generateContent([Content.text(prompt)]);
      var clean = (res.text ?? '').trim();
      final s = clean.indexOf('[');
      final e = clean.lastIndexOf(']');
      if (s != -1 && e > s) clean = clean.substring(s, e + 1);
      final parsed = jsonDecode(clean) as List<dynamic>;
      final now = DateTime.now().millisecondsSinceEpoch;
      final suggested = parsed
          .take(3)
          .toList()
          .asMap()
          .entries
          .map((entry) => StudyTask(id: '${now}_${entry.key}', title: entry.value.toString()))
          .toList();
      state = state.copyWith(
        tasks: [...state.tasks, ...suggested],
        isSuggestingTasks: false,
      );
      await _saveTasks();
    } catch (_) {
      state = state.copyWith(isSuggestingTasks: false);
    }
  }
}

final plannerProvider = NotifierProvider<PlannerNotifier, PlannerState>(() {
  return PlannerNotifier();
});

const List<String> _quotes = [
  '"The secret of getting ahead is getting started." — Mark Twain',
  '"It does not matter how slowly you go as long as you do not stop." — Confucius',
  '"Success is the sum of small efforts, repeated day in and day out." — Robert Collier',
  '"The only way to do great work is to love what you do." — Steve Jobs',
  '"Learning never exhausts the mind." — Leonardo da Vinci',
];

// --- Screen ---
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  int _activeTab = 0;
  final _taskController = TextEditingController();
  final _topicController = TextEditingController();
  final _hoursController = TextEditingController(text: '2');

  @override
  void dispose() {
    _taskController.dispose();
    _topicController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  void _addNewTask() {
    if (_taskController.text.trim().isNotEmpty) {
      ref.read(plannerProvider.notifier).addTask(_taskController.text);
      _taskController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(plannerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ScreenHeader(
                  icon: Icons.timer_rounded,
                  title: 'Study Planner',
                  subtitle: 'Pomodoro timer, daily tasks & 30-day AI roadmap',
                ),
                const SizedBox(height: 14),
                SegmentedTabSwitcher(
                  activeIndex: _activeTab,
                  onChanged: (index) => setState(() => _activeTab = index),
                  tabs: const [
                    SegmentedTabItem(icon: Icons.timer_rounded, label: 'Focus & Tasks'),
                    SegmentedTabItem(icon: Icons.calendar_month_rounded, label: 'AI Monthly Plan'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _activeTab,
              children: [
                _buildDailyTab(state, isDark),
                _buildMonthlyTab(state, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTab(PlannerState state, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quote
          GestureDetector(
            onTap: () => ref.read(plannerProvider.notifier).nextQuote(),
            child: GlassCard(
              padding: const EdgeInsets.all(16),
              bgOpacity: isDark ? 0.06 : 0.03,
              child: Row(
                children: [
                  const Icon(Icons.format_quote_rounded, color: AppTheme.accent, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.liveQuote ?? _quotes[state.quoteIndex],
                      style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13, fontStyle: FontStyle.italic, height: 1.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.refresh_rounded, size: 16, color: isDark ? Colors.white38 : Colors.black38),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Timer
          _buildPomodoroTimer(state, isDark),
          const SizedBox(height: 24),

          // Checklist
          Row(
            children: [
              const Expanded(
                child: Text('📝 Daily Tasks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              if (state.tasks.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    '${state.tasks.where((t) => t.isCompleted).length}/${state.tasks.length} Done',
                    style: const TextStyle(fontSize: 12, color: AppTheme.emerald, fontWeight: FontWeight.bold),
                  ),
                ),
              TextButton.icon(
                onPressed: state.isSuggestingTasks
                    ? null
                    : () {
                        final aiService = ref.read(aiServiceProvider);
                        if (!aiService.hasApiKey) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Add GEMINI_API_KEY in .env for AI task suggestions.')),
                          );
                          return;
                        }
                        ref.read(plannerProvider.notifier).suggestTasksWithAI(aiService);
                      },
                icon: state.isSuggestingTasks
                    ? const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 14, color: AppTheme.accent),
                label: const Text('AI Suggest', style: TextStyle(fontSize: 12, color: AppTheme.accent)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            bgOpacity: isDark ? 0.06 : 0.03,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _taskController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'Add a new study goal (e.g. Read Chapter 5)',
                      hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.black38, fontSize: 13),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _addNewTask(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_task_rounded, color: AppTheme.primary),
                  onPressed: _addNewTask,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (state.tasks.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text('No goals added yet. Plan one above!', style: TextStyle(color: isDark ? Colors.white30 : Colors.black38)),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.tasks.length,
              itemBuilder: (context, index) {
                final t = state.tasks[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    bgOpacity: isDark ? 0.05 : 0.02,
                    child: Row(
                      children: [
                        Checkbox(
                          value: t.isCompleted,
                          activeColor: AppTheme.emerald,
                          onChanged: (_) => ref.read(plannerProvider.notifier).toggleTask(t.id),
                        ),
                        Expanded(
                          child: Text(
                            t.title,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
                              decoration: t.isCompleted ? TextDecoration.lineThrough : null,
                              decorationColor: AppTheme.emerald,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                          onPressed: () => ref.read(plannerProvider.notifier).deleteTask(t.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildMonthlyTab(PlannerState state, bool isDark) {
    final aiService = ref.watch(aiServiceProvider);

    if (state.isGeneratingPlan) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppTheme.secondary),
            const SizedBox(height: 16),
            Text('Gemini is generating your 30-day roadmap...', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
          ],
        ),
      );
    }

    if (state.monthPlan == null) {
      // Inputs to generate plan
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.calendar_month_rounded, size: 64, color: AppTheme.primary),
            const SizedBox(height: 16),
            const Text(
              'AI 30-Day Study Planner',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Input your subject and target daily hours, and Gemini will map out a day-by-day customized learning road map for the entire month.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _topicController,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Study Subject / Skill',
                hintText: 'e.g. Flutter Mobile Development',
                filled: true,
                fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hoursController,
              keyboardType: TextInputType.number,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Target Hours per Day',
                hintText: 'e.g. 2',
                filled: true,
                fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 32),
            if (state.planError != null) ...[
              Text(
                state.planError!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: () {
                final topic = _topicController.text.trim();
                final hours = int.tryParse(_hoursController.text.trim()) ?? 2;
                if (topic.isNotEmpty) {
                  ref.read(plannerProvider.notifier).generateMonthlyPlan(aiService, topic, hours);
                }
              },
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Generate 30-Day Plan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      );
    }

    final plan = state.monthPlan!;
    final score = state.consistencyScore;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Progress & Consistency Dashboard
          GlassCard(
            padding: const EdgeInsets.all(20),
            bgOpacity: isDark ? 0.08 : 0.04,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(plan.topic, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('Goal: ${plan.targetHours} Hours / Day', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                      tooltip: 'Clear Plan',
                      onPressed: () => ref.read(plannerProvider.notifier).clearPlan(),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatIndicator('Consistency', '${score.toStringAsFixed(0)}%', AppTheme.primary),
                    _buildStatIndicator('Total Hours', '${plan.completedDays.length * plan.targetHours} hrs', AppTheme.emerald),
                    _buildStatIndicator('Progress', '${plan.completedDays.length}/30 Days', AppTheme.accent),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text('📅 30-Day Consistency Grid', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),

          // 30 Days Grid View
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 30,
            itemBuilder: (context, index) {
              final dayNum = index + 1;
              final isCompleted = plan.completedDays.contains(dayNum);
              final color = isCompleted ? AppTheme.emerald : (isDark ? Colors.white12 : Colors.black12);

              return InkWell(
                onTap: () {
                  // Show milestone in dialog
                  final milestone = plan.dailyMilestones[dayNum] ?? 'Study session';
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                      title: Text('Day $dayNum Goal'),
                      content: Text(milestone),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                        TextButton(
                          onPressed: () {
                            ref.read(plannerProvider.notifier).toggleDayCompleted(dayNum);
                            Navigator.pop(context);
                          },
                          child: Text(
                            isCompleted ? 'Mark Incomplete' : 'Complete Day',
                            style: TextStyle(color: isCompleted ? Colors.redAccent : AppTheme.emerald),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isCompleted ? color.withValues(alpha: 0.2) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$dayNum', style: TextStyle(fontWeight: FontWeight.bold, color: isCompleted ? AppTheme.emerald : (isDark ? Colors.white60 : Colors.black54))),
                        if (isCompleted) const Icon(Icons.check_circle_rounded, color: AppTheme.emerald, size: 14),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatIndicator(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  Widget _buildPomodoroTimer(PlannerState state, bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      bgOpacity: isDark ? 0.08 : 0.04,
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [15, 25, 45, 60].map((min) {
              final isSelected = state.pomodoroMinutes == min;
              return ChoiceChip(
                label: Text('${min}m'),
                selected: isSelected,
                onSelected: state.isRunning ? null : (_) => ref.read(plannerProvider.notifier).setDuration(min),
                selectedColor: AppTheme.primary,
                backgroundColor: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide(color: isSelected ? AppTheme.primary : (isDark ? Colors.white24 : Colors.black26)),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 180,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 180,
                  height: 180,
                  child: CircularProgressIndicator(
                    value: state.progress,
                    strokeWidth: 8,
                    backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation<Color>(state.secondsRemaining == 0 ? AppTheme.emerald : AppTheme.primary),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      state.formattedTime,
                      style: TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87, fontFamily: 'monospace'),
                    ),
                    Text(
                      state.isRunning ? 'FOCUS' : state.secondsRemaining == 0 ? 'DONE!' : 'PAUSED',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: state.isRunning ? AppTheme.emerald : (isDark ? Colors.white54 : Colors.black54),
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => ref.read(plannerProvider.notifier).reset(),
                icon: const Icon(Icons.refresh_rounded, size: 28),
                color: isDark ? Colors.white54 : Colors.black54,
              ),
              const SizedBox(width: 16),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.accent]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconButton(
                  onPressed: () => ref.read(plannerProvider.notifier).startPause(),
                  icon: Icon(state.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 28, color: Colors.white),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                children: [
                  Text('${state.sessionsCompleted}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.emerald)),
                  Text('Sessions', style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.black54)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
