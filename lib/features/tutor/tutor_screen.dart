import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key});

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _customSubjectController = TextEditingController();

  @override
  void dispose() {
    _customSubjectController.dispose();
    super.dispose();
  }

  void _navigateToLesson(String category) {
    if (category.trim().isEmpty) return;
    context.go('/tutor/lesson?category=${Uri.encodeComponent(category.trim())}');
  }

  void _showSubCourses(BuildContext context, String categoryName, List<Map<String, String>> subCourses, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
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
            const SizedBox(height: 20),
            Text(
              '$categoryName Courses',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Select a topic to generate a complete course roadmap and lessons.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: subCourses.length,
                itemBuilder: (context, index) {
                  final sub = subCourses[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToLesson(sub['name']!);
                      },
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      bgOpacity: isDark ? 0.08 : 0.04,
                      borderOpacity: 0.1,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sub['name']!,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  sub['desc']!,
                                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.auto_awesome_rounded, color: AppTheme.secondary, size: 18),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categories = [
      {
        'name': 'Programming',
        'desc': 'Java, Python, C, C++, Dart, Kotlin, Swift, Go',
        'icon': Icons.code_rounded,
        'color': AppTheme.primary,
        'subCourses': [
          {'name': 'Java Programming', 'desc': 'OOPs, Java Collections, Exception Handling, Multithreading, JDBC'},
          {'name': 'Python Core & Advanced', 'desc': 'Data Types, File I/O, Generators, Decorators, Web Scraping'},
          {'name': 'C++ Development', 'desc': 'Pointers, Memory Management, Standard Template Library (STL)'},
          {'name': 'Dart & Modern JS', 'desc': 'Asynchronous programming, Futures, Streams, ES6 features'},
          {'name': 'Go Lang (Golang)', 'desc': 'Goroutines, Channels, Interfaces, Concurrency Patterns'},
        ]
      },
      {
        'name': 'Flutter & Mobile',
        'desc': 'Cross-platform Mobile Development & Riverpod',
        'icon': Icons.phone_android_rounded,
        'color': AppTheme.secondary,
        'subCourses': [
          {'name': 'Flutter SDK Basics', 'desc': 'Material Design, Stateless/Stateful widgets, Layout builders'},
          {'name': 'Riverpod State Management', 'desc': 'Providers, Notifiers, StateNotifier, AsyncNotifier'},
          {'name': 'Local Storage in Flutter', 'desc': 'SQLite, Hive database integration, Shared Preferences'},
          {'name': 'Mobile Push Notifications', 'desc': 'Firebase Cloud Messaging (FCM), APNS setup'},
        ]
      },
      {
        'name': 'Web Development',
        'desc': 'React, Node, Express, Angular, CSS Flexbox & Grid',
        'icon': Icons.web_rounded,
        'color': AppTheme.accent,
        'subCourses': [
          {'name': 'React.js Frontend', 'desc': 'Hooks, Context API, Redux Toolkit, Virtual DOM optimization'},
          {'name': 'Node.js & Express API', 'desc': 'REST API design, Middleware, JWT Auth, MongoDB Mongoose'},
          {'name': 'HTML5 & Responsive CSS', 'desc': 'CSS Grid, Flexbox, Animations, Media Queries'},
          {'name': 'Angular Enterprise Framework', 'desc': 'Components, Directives, RxJS Observables, Dependency Injection'},
        ]
      },
      {
        'name': 'Data Structures & Algorithms',
        'desc': 'Sorting, Trees, Graphs, Search Algorithms & DP',
        'icon': Icons.insights_rounded,
        'color': AppTheme.emerald,
        'subCourses': [
          {'name': 'Arrays & Linked Lists', 'desc': 'Singly, Doubly lists, Hashmaps, Array manipulation algorithms'},
          {'name': 'Trees & Graph Theory', 'desc': 'Binary Search Tree, DFS/BFS traversals, Dijkstra\'s algorithm'},
          {'name': 'Sorting & Search Algos', 'desc': 'Quicksort, Mergesort, Binary search variants'},
          {'name': 'Dynamic Programming', 'desc': 'Memoization, Tabulation, Knapsack, Longest Common Subsequence'},
        ]
      },
      {
        'name': 'Core CS Subjects',
        'desc': 'DBMS, OS, Computer Networks, Software Engineering',
        'icon': Icons.terminal_rounded,
        'color': AppTheme.primary,
        'subCourses': [
          {'name': 'Database Management Systems', 'desc': 'SQL Normalization, Indexing, Transactions, ACID rules'},
          {'name': 'Operating Systems Core', 'desc': 'Process Scheduling, Deadlocks, Virtual Memory Paging'},
          {'name': 'Computer Networks', 'desc': 'TCP/IP layers, HTTP/HTTPS, DNS routing, WebSockets'},
          {'name': 'System Design Fundamentals', 'desc': 'Horizontal/Vertical scaling, Load balancers, Caching systems'},
        ]
      },
      {
        'name': 'AI & Machine Learning',
        'desc': 'Neural Networks, NLP, Generative AI models',
        'icon': Icons.psychology_rounded,
        'color': AppTheme.secondary,
        'subCourses': [
          {'name': 'Deep Learning Basics', 'desc': 'Neural Networks, CNNs, RNNs, Backpropagation'},
          {'name': 'Natural Language Processing', 'desc': 'Text tokenization, Transformers, BERT, GPT architectures'},
          {'name': 'Computer Vision', 'desc': 'Image filters, Object detection, OpenCV library, YOLO model'},
          {'name': 'Generative AI Engineering', 'desc': 'LLM prompts, Vector databases, RAG systems, LangChain'},
        ]
      },
    ];

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'AI Tutor & Courses',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 6),
            Text(
              'Search any subject centrally, or explore full curriculum courses below.',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
            ),
            const SizedBox(height: 20),

            // CENTRAL SEARCH OPTION (User can search ANYTHING)
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              bgOpacity: isDark ? 0.06 : 0.03,
              borderOpacity: isDark ? 0.15 : 0.2,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customSubjectController,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        hintText: 'Search any technology (e.g. Docker, Kotlin, Rust)...',
                        hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.black38, fontSize: 13),
                        border: InputBorder.none,
                      ),
                      onSubmitted: _navigateToLesson,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search_rounded, color: AppTheme.primary),
                    onPressed: () => _navigateToLesson(_customSubjectController.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            Text(
              'Topic-Wise Full Courses',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black87),
            ),
            const SizedBox(height: 12),

            // Categories list showing sub-courses list modal on click
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: GlassCard(
                    onTap: () => _showSubCourses(
                      context,
                      category['name'] as String,
                      category['subCourses'] as List<Map<String, String>>,
                      isDark,
                    ),
                    bgOpacity: 0.08,
                    borderOpacity: 0.1,
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: (category['color'] as Color).withValues(alpha: 0.15),
                          child: Icon(category['icon'] as IconData, color: category['color'] as Color),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category['name'] as String,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                category['desc'] as String,
                                style: TextStyle(fontSize: 12, color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_right_rounded, color: isDark ? Colors.white38 : Colors.black38),
                      ],
                    ),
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
