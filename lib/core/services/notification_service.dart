import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:syllago_ai/core/theme/theme_controller.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String source;
  final DateTime timestamp;
  final bool isRead;
  final String? route;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.source,
    required this.timestamp,
    this.isRead = false,
    this.route,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      source: source,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      route: route,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'source': source,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
        'route': route,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        body: json['body']?.toString() ?? '',
        source: json['source']?.toString() ?? 'System',
        timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
            DateTime.now(),
        isRead: json['isRead'] == true,
        route: json['route']?.toString(),
      );
}

class NotificationState {
  final List<AppNotification> items;
  final String ntfyTopic;
  final bool isRefreshing;
  final String? statusMessage;

  const NotificationState({
    this.items = const [],
    this.ntfyTopic = 'syllago_ai_updates',
    this.isRefreshing = false,
    this.statusMessage,
  });

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationState copyWith({
    List<AppNotification>? items,
    String? ntfyTopic,
    bool? isRefreshing,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return NotificationState(
      items: items ?? this.items,
      ntfyTopic: ntfyTopic ?? this.ntfyTopic,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class NotificationNotifier extends Notifier<NotificationState> {
  static const _itemsKey = 'syllago_notifications_v1';
  static const _topicKey = 'syllago_ntfy_topic_v1';

  @override
  NotificationState build() {
    final initial = _loadInitial();
    return initial;
  }

  NotificationState _loadInitial() {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final topic = prefs.getString(_topicKey) ?? 'syllago_ai_updates';
      final raw = prefs.getStringList(_itemsKey);
      if (raw != null && raw.isNotEmpty) {
        final items = raw
            .map((s) => AppNotification.fromJson(jsonDecode(s)))
            .toList();
        return NotificationState(items: items, ntfyTopic: topic);
      }
      return NotificationState(
        ntfyTopic: topic,
        items: [
          AppNotification(
            id: 'welcome_1',
            title: 'Welcome to Syllago AI',
            body:
                'Tap Refresh to pull live tech updates from Hacker News, ntfy.sh open push messages, and an AI study tip.',
            source: 'Syllago AI',
            timestamp: DateTime.now(),
            route: '/tutor',
          ),
        ],
      );
    } catch (_) {
      return const NotificationState();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_topicKey, state.ntfyTopic);
      await prefs.setStringList(
        _itemsKey,
        state.items.take(30).map((e) => jsonEncode(e.toJson())).toList(),
      );
    } catch (_) {}
  }

  void addLocalNotification({
    required String title,
    required String body,
    String source = 'Study Reminder',
    String? route,
  }) {
    final item = AppNotification(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      source: source,
      timestamp: DateTime.now(),
      route: route,
    );
    state = state.copyWith(items: [item, ...state.items], clearStatus: true);
    _persist();
  }

  Future<void> setNtfyTopic(String topic) async {
    final cleaned = topic.trim().replaceAll(RegExp(r'\s+'), '_');
    if (cleaned.isEmpty) return;
    state = state.copyWith(ntfyTopic: cleaned, clearStatus: true);
    await _persist();
  }

  void markRead(String id) {
    final updated = state.items
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    state = state.copyWith(items: updated);
    _persist();
  }

  void markAllRead() {
    final updated = state.items.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(items: updated);
    _persist();
  }

  void clearAll() {
    state = state.copyWith(items: const [], clearStatus: true);
    _persist();
  }

  /// Pulls open-source ntfy.sh messages, Hacker News top tech stories, and an AI study tip.
  Future<void> refreshOpenNotifications() async {
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true, clearStatus: true);

    final newItems = <AppNotification>[];
    final existingIds = state.items.map((e) => e.id).toSet();

    // 1) Open-source ntfy.sh polling API (https://ntfy.sh/<topic>/json?poll=1&since=24h)
    final ntfyItems = await _fetchNtfyMessages(state.ntfyTopic);
    for (final item in ntfyItems) {
      if (!existingIds.contains(item.id)) {
        newItems.add(item);
        existingIds.add(item.id);
      }
    }

    // 2) Open Hacker News API (top 2 tech stories)
    final hnItems = await _fetchHackerNewsTopStories();
    for (final item in hnItems) {
      if (!existingIds.contains(item.id)) {
        newItems.add(item);
        existingIds.add(item.id);
      }
    }

    // 3) AI Daily Study Tip (Gemini)
    final aiTip = await _generateAiStudyNotification();
    if (aiTip != null) {
      newItems.add(aiTip);
    }

    final merged = [...newItems, ...state.items].take(30).toList();
    state = state.copyWith(
      items: merged,
      isRefreshing: false,
      statusMessage: newItems.isEmpty
          ? 'All feeds checked — no new notifications.'
          : 'Fetched ${newItems.length} new open-API notification(s).',
    );
    await _persist();
  }

  /// Sends a notification to the open-source ntfy.sh topic and refreshes locally.
  Future<bool> sendNtfyNotification({
    required String title,
    required String message,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('https://ntfy.sh/${Uri.encodeComponent(state.ntfyTopic)}');
      final req = await client.postUrl(uri);
      req.headers.set('Title', title);
      req.headers.set('Tags', 'books,sparkles');
      req.write(message);
      final res = await req.close().timeout(const Duration(seconds: 10));
      await res.drain();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        addLocalNotification(
          title: title,
          body: message,
          source: 'ntfy.sh (${state.ntfyTopic})',
        );
        return true;
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return false;
  }

  Future<List<AppNotification>> _fetchNtfyMessages(String topic) async {
    final results = <AppNotification>[];
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.parse(
        'https://ntfy.sh/${Uri.encodeComponent(topic)}/json?poll=1&since=24h',
      );
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        for (final line in LineSplitter.split(body)) {
          if (line.trim().isEmpty) continue;
          final data = jsonDecode(line) as Map<String, dynamic>;
          if (data['event'] != 'message') continue;
          final id = 'ntfy_${data['id'] ?? DateTime.now().millisecondsSinceEpoch}';
          final tsSeconds = (data['time'] as num?)?.toInt() ?? 0;
          results.add(
            AppNotification(
              id: id,
              title: data['title']?.toString() ?? 'ntfy.sh Update',
              body: data['message']?.toString() ?? '',
              source: 'ntfy.sh',
              timestamp: tsSeconds > 0
                  ? DateTime.fromMillisecondsSinceEpoch(tsSeconds * 1000)
                  : DateTime.now(),
            ),
          );
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return results.reversed.take(5).toList();
  }

  Future<List<AppNotification>> _fetchHackerNewsTopStories() async {
    final results = <AppNotification>[];
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final topReq = await client.getUrl(
        Uri.parse('https://hacker-news.firebaseio.com/v0/topstories.json'),
      );
      final topRes = await topReq.close().timeout(const Duration(seconds: 8));
      if (topRes.statusCode != 200) return results;

      final topBody = await topRes.transform(utf8.decoder).join();
      final ids = (jsonDecode(topBody) as List<dynamic>).take(2).toList();

      for (final id in ids) {
        final itemReq = await client.getUrl(
          Uri.parse('https://hacker-news.firebaseio.com/v0/item/$id.json'),
        );
        final itemRes = await itemReq.close().timeout(const Duration(seconds: 6));
        if (itemRes.statusCode == 200) {
          final itemJson = jsonDecode(
            await itemRes.transform(utf8.decoder).join(),
          ) as Map<String, dynamic>;
          final title = itemJson['title']?.toString();
          if (title != null && title.isNotEmpty) {
            final score = itemJson['score'] ?? 0;
            results.add(
              AppNotification(
                id: 'hn_$id',
                title: 'Trending Tech: $title',
                body: 'Score: $score points • Discuss with AI Tutor or Chat.',
                source: 'Hacker News Open API',
                timestamp: DateTime.now(),
                route: '/chat?prompt=${Uri.encodeComponent('Explain this tech topic simply: $title')}',
              ),
            );
          }
        }
      }
    } catch (_) {
    } finally {
      client.close();
    }
    return results;
  }

  Future<AppNotification?> _generateAiStudyNotification() async {
    try {
      final aiService = ref.read(aiServiceProvider);
      if (!aiService.hasApiKey) return null;
      final res = await aiService.model.generateContent([
        Content.text(
          'Give 1 ultra-concise, practical programming or computer science tip in under 22 words. No markdown.',
        ),
      ]).timeout(const Duration(seconds: 12));
      final tip = res.text?.trim();
      if (tip != null && tip.isNotEmpty) {
        return AppNotification(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          title: 'AI Study Spark',
          body: tip,
          source: 'Gemini AI',
          timestamp: DateTime.now(),
          route: '/tutor',
        );
      }
    } catch (_) {}
    return null;
  }
}

final notificationProvider =
    NotifierProvider<NotificationNotifier, NotificationState>(() {
  return NotificationNotifier();
});
