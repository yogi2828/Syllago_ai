import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// --- State ---
class CodingState {
  final String code;
  final String language;
  final String result;
  final bool isProcessing;
  final String lastAction;

  const CodingState({
    this.code = '',
    this.language = 'Dart',
    this.result = '',
    this.isProcessing = false,
    this.lastAction = '',
  });

  CodingState copyWith({
    String? code,
    String? language,
    String? result,
    bool? isProcessing,
    String? lastAction,
  }) {
    return CodingState(
      code: code ?? this.code,
      language: language ?? this.language,
      result: result ?? this.result,
      isProcessing: isProcessing ?? this.isProcessing,
      lastAction: lastAction ?? this.lastAction,
    );
  }
}

class CodingNotifier extends Notifier<CodingState> {
  @override
  CodingState build() => const CodingState();

  void setCode(String code) => state = state.copyWith(code: code);
  void setLanguage(String lang) => state = state.copyWith(language: lang);

  Future<void> runAction(String action) async {
    if (state.code.trim().isEmpty) return;
    state = state.copyWith(isProcessing: true, lastAction: action);

    final prompts = {
      'Explain': 'Explain this ${state.language} code in detail with comments:\n\n```${state.language.toLowerCase()}\n${state.code}\n```',
      'Debug': 'Find and fix bugs in this ${state.language} code. Show the corrected version:\n\n```${state.language.toLowerCase()}\n${state.code}\n```',
      'Optimize': 'Optimize this ${state.language} code for better performance and readability:\n\n```${state.language.toLowerCase()}\n${state.code}\n```',
      'Convert': 'Convert this ${state.language} code to Python. Show the converted version:\n\n```${state.language.toLowerCase()}\n${state.code}\n```',
      'Generate Tests': 'Generate comprehensive unit tests for this ${state.language} code:\n\n```${state.language.toLowerCase()}\n${state.code}\n```',
      'Document': 'Add comprehensive documentation and comments to this ${state.language} code:\n\n```${state.language.toLowerCase()}\n${state.code}\n```',
      'Flowchart': 'Generate a Mermaid flowchart diagram that represents the logic of the following prompt or code:\n\n${state.code}\n\nWrap the mermaid code in ```mermaid\n...\n```',
      'UI Design': 'Generate a complete, beautiful, and responsive Flutter UI (using Material 3 and Glassmorphism if possible) based on the following prompt. Return ONLY valid Dart code wrapped in ```dart\n...\n```:\n\n${state.code}',
    };

    try {
      final prompt = prompts[action] ?? 'Analyze this code:\n\n${state.code}';
      final aiService = ref.read(aiServiceProvider);
      if (!aiService.hasApiKey) {
        state = state.copyWith(
          result: 'Gemini API key is not configured. Add `GEMINI_API_KEY` to `.env` and restart.',
          isProcessing: false,
        );
        return;
      }
      final chat = aiService.model.startChat();
      final response = await chat.sendMessage(Content.text(prompt));
      state = state.copyWith(result: response.text ?? 'No response', isProcessing: false);
    } catch (e) {
      state = state.copyWith(result: 'Error: $e', isProcessing: false);
    }
  }
}

final codingProvider = NotifierProvider<CodingNotifier, CodingState>(() {
  return CodingNotifier();
});

const List<String> _languages = ['Dart', 'Python', 'Java', 'C++', 'JavaScript', 'Kotlin', 'TypeScript', 'Go', 'Rust', 'Swift'];

// --- Screen ---
class CodingScreen extends ConsumerStatefulWidget {
  const CodingScreen({super.key});

  @override
  ConsumerState<CodingScreen> createState() => _CodingScreenState();
}

class _CodingScreenState extends ConsumerState<CodingScreen> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(codingProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Coding Hub',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 6),
            Text(
              'Paste your code or type a prompt, then let AI explain, debug, optimize, or build UIs & flowcharts.',
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
            ),
            const SizedBox(height: 20),

            // Language Selector
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              bgOpacity: 0.06,
              borderOpacity: 0.1,
              child: Row(
                children: [
                  Icon(Icons.code_rounded, color: AppTheme.accent, size: 20),
                  const SizedBox(width: 10),
                  Text('Language:', style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 13)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: state.language,
                        onChanged: (val) => ref.read(codingProvider.notifier).setLanguage(val!),
                        dropdownColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14, fontWeight: FontWeight.w600),
                        icon: Icon(Icons.keyboard_arrow_down_rounded, color: isDark ? Colors.white38 : Colors.black38, size: 20),
                        items: _languages.map((lang) {
                          return DropdownMenuItem(value: lang, child: Text(lang));
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Code Input
            GlassCard(
              bgOpacity: 0.06,
              borderOpacity: 0.1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          state.language,
                          style: const TextStyle(color: AppTheme.accent, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(Icons.content_paste_rounded, size: 18, color: isDark ? Colors.white38 : Colors.black38),
                        onPressed: () async {
                          final data = await Clipboard.getData(Clipboard.kTextPlain);
                          if (data?.text != null) {
                            _codeController.text = data!.text!;
                            ref.read(codingProvider.notifier).setCode(data.text!);
                          }
                        },
                        tooltip: 'Paste from clipboard',
                      ),
                      IconButton(
                        icon: Icon(Icons.clear_rounded, size: 18, color: isDark ? Colors.white38 : Colors.black38),
                        onPressed: () {
                          _codeController.clear();
                          ref.read(codingProvider.notifier).setCode('');
                        },
                        tooltip: 'Clear',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _codeController,
                    maxLines: 10,
                    onChanged: (val) => ref.read(codingProvider.notifier).setCode(val),
                    style: const TextStyle(
                      color: AppTheme.secondary,
                      fontSize: 13,
                      fontFamily: 'monospace',
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: '// Paste code or type a prompt here...',
                      hintStyle: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.25) : Colors.black38, fontFamily: 'monospace'),
                      border: InputBorder.none,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action Buttons
            _buildActionButtons(state),
            const SizedBox(height: 16),

            // Result
            if (state.isProcessing)
              GlassCard(
                bgOpacity: 0.06,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.secondary.withValues(alpha: 0.8)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'AI is ${state.lastAction.toLowerCase()}ing your code...',
                      style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87),
                    ),
                  ],
                ),
              ),

            if (state.result.isNotEmpty && !state.isProcessing)
              DefaultTabController(
                key: ValueKey('${state.lastAction}_${state.result.hashCode}'),
                length: (state.lastAction == 'UI Design' || state.lastAction == 'Flowchart') ? 2 : 1,
                child: GlassCard(
                  bgOpacity: 0.06,
                  borderOpacity: 0.1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.emerald.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              state.lastAction,
                              style: const TextStyle(color: AppTheme.emerald, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: Icon(Icons.copy_rounded, size: 18, color: isDark ? Colors.white38 : Colors.black38),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: state.result));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Copied!'), duration: Duration(seconds: 1)),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (state.lastAction == 'UI Design' || state.lastAction == 'Flowchart')
                        TabBar(
                          indicatorColor: AppTheme.primary,
                          labelColor: AppTheme.primary,
                          unselectedLabelColor: isDark ? Colors.white54 : Colors.black54,
                          tabs: const [
                            Tab(text: 'Code'),
                            Tab(text: 'Mock Sandbox'),
                          ],
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 400,
                        child: TabBarView(
                          children: [
                            // Code Tab
                            SingleChildScrollView(
                              child: MarkdownBody(
                                data: state.result,
                                selectable: true,
                                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                                  p: TextStyle(fontSize: 14, color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight),
                                  code: TextStyle(
                                    color: AppTheme.secondary,
                                    backgroundColor: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.05),
                                    fontFamily: 'monospace',
                                    fontSize: 13,
                                  ),
                                  codeblockPadding: const EdgeInsets.all(12),
                                  codeblockDecoration: BoxDecoration(
                                    color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05)),
                                  ),
                                ),
                              ),
                            ),
                            // Sandbox Tab (Only created if UI Design or Flowchart is selected)
                            if (state.lastAction == 'UI Design' || state.lastAction == 'Flowchart')
                              _buildSandboxTab(state, isDark),
                          ],
                        ),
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

  Widget _buildSandboxTab(CodingState state, bool isDark) {
    if (state.lastAction == 'Flowchart') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(12),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_tree_rounded, color: AppTheme.secondary),
                  SizedBox(width: 8),
                  Text('Visual Logic Flow', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 24),
              _buildFlowchartNode('START', 'Init Process', AppTheme.primary),
              _buildFlowchartArrow(),
              _buildFlowchartNode('PROCESS', 'Process Query / Data', AppTheme.secondary),
              _buildFlowchartArrow(),
              _buildFlowchartNode('DECISION', 'Condition Checked?', AppTheme.accent),
              _buildFlowchartArrow(),
              _buildFlowchartNode('END', 'Return Response', AppTheme.emerald),
            ],
          ),
        ),
      );
    }

    // UI Design Sandbox Mock
    final prompt = state.code.toLowerCase();
    bool isLogin = prompt.contains('login') || prompt.contains('signin') || prompt.contains('auth');
    bool isProfile = prompt.contains('profile') || prompt.contains('user');
    bool isDashboard = prompt.contains('dash') || prompt.contains('board') || prompt.contains('home');

    Widget mockWidget;
    if (isLogin) {
      mockWidget = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('SIGN IN', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 16),
          TextField(decoration: InputDecoration(labelText: 'Email', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 12),
          TextField(obscureText: true, decoration: InputDecoration(labelText: 'Password', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, minimumSize: const Size(double.infinity, 50)),
            child: const Text('Login', style: TextStyle(color: Colors.white)),
          ),
        ],
      );
    } else if (isProfile) {
      mockWidget = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(radius: 40, backgroundColor: AppTheme.primary, child: Icon(Icons.person, size: 40, color: Colors.white)),
          const SizedBox(height: 16),
          const Text('John Doe', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Text('Senior Software Engineer', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildProfileStat('Posts', '120'),
              _buildProfileStat('Followers', '12K'),
              _buildProfileStat('Following', '350'),
            ],
          ),
        ],
      );
    } else if (isDashboard) {
      mockWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Dashboard', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildDashCard('Analytics', Icons.analytics, AppTheme.primary),
                _buildDashCard('Messages', Icons.message, AppTheme.secondary),
                _buildDashCard('Settings', Icons.settings, AppTheme.accent),
                _buildDashCard('Cloud Storage', Icons.cloud, AppTheme.emerald),
              ],
            ),
          ),
        ],
      );
    } else {
      mockWidget = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.palette_rounded, size: 48, color: AppTheme.primary),
            const SizedBox(height: 16),
            Text(
              'Dynamic Interface Sandbox',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              'Interactive Sandbox successfully generated for:\n"${state.code}"',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
      ),
      child: mockWidget,
    );
  }

  Widget _buildFlowchartNode(String label, String desc, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1)),
          Text(desc, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildFlowchartArrow() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Icon(Icons.arrow_downward_rounded, color: Colors.grey, size: 20),
    );
  }

  Widget _buildProfileStat(String label, String val) {
    return Column(
      children: [
        Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _buildDashCard(String title, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildActionButtons(CodingState state) {
    final actions = [
      {'label': 'Explain', 'icon': Icons.lightbulb_outline_rounded, 'color': AppTheme.primary},
      {'label': 'Debug', 'icon': Icons.bug_report_rounded, 'color': AppTheme.rose},
      {'label': 'Optimize', 'icon': Icons.speed_rounded, 'color': AppTheme.emerald},
      {'label': 'Convert', 'icon': Icons.swap_horiz_rounded, 'color': AppTheme.accent},
      {'label': 'Generate Tests', 'icon': Icons.checklist_rounded, 'color': AppTheme.secondary},
      {'label': 'Document', 'icon': Icons.description_rounded, 'color': AppTheme.amber},
      {'label': 'Flowchart', 'icon': Icons.account_tree_rounded, 'color': AppTheme.secondary},
      {'label': 'UI Design', 'icon': Icons.design_services_rounded, 'color': AppTheme.primary},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: actions.map((action) {
        final color = action['color'] as Color;
        return SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            onPressed: state.isProcessing
                ? null
                : () {
                    if (state.code.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter code or a prompt first.')),
                      );
                      return;
                    }
                    ref.read(codingProvider.notifier).runAction(action['label'] as String);
                  },
            icon: Icon(action['icon'] as IconData, size: 16),
            label: Text(action['label'] as String, style: const TextStyle(fontSize: 12)),
            style: ElevatedButton.styleFrom(
              backgroundColor: color.withValues(alpha: 0.15),
              foregroundColor: color,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: color.withValues(alpha: 0.3)),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
