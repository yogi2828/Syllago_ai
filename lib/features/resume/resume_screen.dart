import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// --- State ---
class ResumeState {
  final int currentStep;
  final Map<String, String> personalInfo;
  final String educationText;
  final String experienceText;
  final String skillsText;
  final String projectsText;
  final bool isGenerating;
  final String generatedContent;
  final String atsReview;

  const ResumeState({
    this.currentStep = 0,
    this.personalInfo = const {'name': '', 'email': '', 'phone': '', 'linkedin': '', 'github': ''},
    this.educationText = '',
    this.experienceText = '',
    this.skillsText = '',
    this.projectsText = '',
    this.isGenerating = false,
    this.generatedContent = '',
    this.atsReview = '',
  });

  ResumeState copyWith({
    int? currentStep,
    Map<String, String>? personalInfo,
    String? educationText,
    String? experienceText,
    String? skillsText,
    String? projectsText,
    bool? isGenerating,
    String? generatedContent,
    String? atsReview,
  }) {
    return ResumeState(
      currentStep: currentStep ?? this.currentStep,
      personalInfo: personalInfo ?? this.personalInfo,
      educationText: educationText ?? this.educationText,
      experienceText: experienceText ?? this.experienceText,
      skillsText: skillsText ?? this.skillsText,
      projectsText: projectsText ?? this.projectsText,
      isGenerating: isGenerating ?? this.isGenerating,
      generatedContent: generatedContent ?? this.generatedContent,
      atsReview: atsReview ?? this.atsReview,
    );
  }
}

class ResumeNotifier extends Notifier<ResumeState> {
  @override
  ResumeState build() => const ResumeState();

  void setStep(int step) => state = state.copyWith(currentStep: step);
  void nextStep() {
    if (state.currentStep < 5) state = state.copyWith(currentStep: state.currentStep + 1);
  }
  void prevStep() {
    if (state.currentStep > 0) state = state.copyWith(currentStep: state.currentStep - 1);
  }

  void updatePersonal(String key, String value) {
    final updated = Map<String, String>.from(state.personalInfo);
    updated[key] = value;
    state = state.copyWith(personalInfo: updated);
  }

  void setEducation(String text) => state = state.copyWith(educationText: text);
  void setExperience(String text) => state = state.copyWith(experienceText: text);
  void setSkills(String text) => state = state.copyWith(skillsText: text);
  void setProjects(String text) => state = state.copyWith(projectsText: text);

  Future<void> generateWithAI(String section, AiService aiService) async {
    if (!aiService.hasApiKey) {
      state = state.copyWith(
        generatedContent: 'Gemini API key is not configured. Add GEMINI_API_KEY to .env and restart.',
        isGenerating: false,
      );
      return;
    }
    state = state.copyWith(isGenerating: true);
    try {
      final prompts = {
        'education': 'Generate a professional ATS-friendly education section for a B.Tech Computer Science student resume. Keep it brief, 2-3 bullet points.',
        'experience': 'Generate a professional ATS-friendly experience section for a software engineering intern resume. Include 2 roles with 3 bullet points each using action verbs.',
        'skills': 'Generate a comprehensive technical skills section for a Flutter/full-stack developer resume. Categorize into: Languages, Frameworks, Tools, Databases, Cloud.',
        'projects': 'Generate 2 impressive project descriptions for a software engineering resume. Include tech stack, key features, and impact metrics.',
      };
      
      final chat = aiService.model.startChat();
      final response = await chat.sendMessage(Content.text(prompts[section] ?? 'Generate resume content'));
      final result = response.text ?? 'Error: No response generated.';

      state = state.copyWith(generatedContent: result, isGenerating: false);
    } catch (e) {
      state = state.copyWith(generatedContent: 'Error: $e', isGenerating: false);
    }
  }

  Future<void> reviewResumeWithAI(String fullResumeText, AiService aiService) async {
    if (!aiService.hasApiKey) {
      state = state.copyWith(
        atsReview: 'Gemini API key is not configured. Add GEMINI_API_KEY to .env and restart.',
        isGenerating: false,
      );
      return;
    }
    state = state.copyWith(isGenerating: true);
    try {
      final prompt =
          'Review this resume for ATS friendliness. Give an estimated ATS Score out of 100 and 3 short bullet improvements:\n\n$fullResumeText';
      final response = await aiService.model.generateContent([Content.text(prompt)]);
      state = state.copyWith(
        atsReview: response.text ?? 'No review returned.',
        isGenerating: false,
      );
    } catch (e) {
      state = state.copyWith(atsReview: 'Error reviewing resume: $e', isGenerating: false);
    }
  }
}

final resumeProvider = NotifierProvider<ResumeNotifier, ResumeState>(() {
  return ResumeNotifier();
});

// --- Screen ---
class ResumeScreen extends ConsumerStatefulWidget {
  const ResumeScreen({super.key});

  @override
  ConsumerState<ResumeScreen> createState() => _ResumeScreenState();
}

class _ResumeScreenState extends ConsumerState<ResumeScreen> {
  final Map<String, TextEditingController> _personalControllers = {};
  final Map<String, TextEditingController> _sectionControllers = {};

  @override
  void initState() {
    super.initState();
    final state = ref.read(resumeProvider);
    for (final key in ['name', 'email', 'phone', 'linkedin', 'github']) {
      _personalControllers[key] =
          TextEditingController(text: state.personalInfo[key] ?? '');
    }
    _sectionControllers['education'] =
        TextEditingController(text: state.educationText);
    _sectionControllers['experience'] =
        TextEditingController(text: state.experienceText);
    _sectionControllers['skills'] =
        TextEditingController(text: state.skillsText);
    _sectionControllers['projects'] =
        TextEditingController(text: state.projectsText);
  }

  @override
  void dispose() {
    for (final c in _personalControllers.values) {
      c.dispose();
    }
    for (final c in _sectionControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(resumeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Resume Builder',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                ),
                const SizedBox(height: 6),
                Text(
                  'Build an ATS-friendly resume with AI assistance.',
                  style: TextStyle(fontSize: 14, color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Step Indicator
          _buildStepIndicator(state.currentStep, isDark),
          const SizedBox(height: 16),

          // Step Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 120),
              child: _buildStepContent(context, ref, state, isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator(int currentStep, bool isDark) {
    final steps = ['Personal', 'Education', 'Experience', 'Skills', 'Projects', 'Preview'];

    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: steps.length,
        itemBuilder: (context, index) {
          final isActive = index == currentStep;
          final isCompleted = index < currentStep;
          final color = isActive
              ? AppTheme.primary
              : isCompleted
                  ? AppTheme.emerald
                  : (isDark ? Colors.white24 : Colors.black26);

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isActive ? color : color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color, width: 1.5),
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isActive ? Colors.white : color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  steps[index],
                  style: TextStyle(
                    color: isActive ? (isDark ? Colors.white : Colors.black87) : (isDark ? Colors.white54 : Colors.black54),
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (index < steps.length - 1)
                  Container(
                    width: 20,
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: isCompleted ? AppTheme.emerald : (isDark ? Colors.white12 : Colors.black12),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepContent(BuildContext context, WidgetRef ref, ResumeState state, bool isDark) {
    switch (state.currentStep) {
      case 0:
        return _buildPersonalInfoStep(ref, state, isDark);
      case 1:
        return _buildTextStep(ref, state, 'Education', 'education', state.educationText,
            (val) => ref.read(resumeProvider.notifier).setEducation(val), isDark);
      case 2:
        return _buildTextStep(ref, state, 'Experience', 'experience', state.experienceText,
            (val) => ref.read(resumeProvider.notifier).setExperience(val), isDark);
      case 3:
        return _buildTextStep(ref, state, 'Skills', 'skills', state.skillsText,
            (val) => ref.read(resumeProvider.notifier).setSkills(val), isDark);
      case 4:
        return _buildTextStep(ref, state, 'Projects', 'projects', state.projectsText,
            (val) => ref.read(resumeProvider.notifier).setProjects(val), isDark);
      case 5:
        return _buildPreview(context, ref, state, isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildPersonalInfoStep(WidgetRef ref, ResumeState state, bool isDark) {
    final fields = [
      {'key': 'name', 'label': 'Full Name', 'icon': Icons.person_rounded},
      {'key': 'email', 'label': 'Email', 'icon': Icons.email_rounded},
      {'key': 'phone', 'label': 'Phone', 'icon': Icons.phone_rounded},
      {'key': 'linkedin', 'label': 'LinkedIn URL', 'icon': Icons.link_rounded},
      {'key': 'github', 'label': 'GitHub URL', 'icon': Icons.code_rounded},
    ];

    return Column(
      children: [
        ...fields.map((field) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                bgOpacity: 0.06,
                borderOpacity: 0.1,
                child: TextField(
                  controller: _personalControllers[field['key'] as String],
                  onChanged: (val) => ref.read(resumeProvider.notifier).updatePersonal(field['key'] as String, val),
                  decoration: InputDecoration(
                    icon: Icon(field['icon'] as IconData, color: AppTheme.primary, size: 20),
                    labelText: field['label'] as String,
                    labelStyle: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black54, fontSize: 14),
                    border: InputBorder.none,
                  ),
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14),
                ),
              ),
            )),
        const SizedBox(height: 16),
        _buildNavButtons(ref, isDark),
      ],
    );
  }

  Widget _buildTextStep(WidgetRef ref, ResumeState state, String title, String section,
      String currentText, ValueChanged<String> onChanged, bool isDark) {
    final aiService = ref.watch(aiServiceProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            const Spacer(),
            SizedBox(
              height: 36,
              child: ElevatedButton.icon(
                onPressed: state.isGenerating
                    ? null
                    : () => ref.read(resumeProvider.notifier).generateWithAI(section, aiService),
                icon: state.isGenerating
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: isDark ? Colors.white : AppTheme.primary),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 16),
                label: Text(state.isGenerating ? 'Generating...' : 'AI Generate', style: const TextStyle(fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent.withValues(alpha: 0.2),
                  foregroundColor: AppTheme.accent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(
          bgOpacity: 0.06,
          borderOpacity: 0.1,
          child: TextField(
            maxLines: 8,
            onChanged: onChanged,
            controller: _sectionControllers[section],
            decoration: InputDecoration(
              hintText: 'Enter your $title details or use AI Generate...',
              hintStyle: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.3) : Colors.black38),
              border: InputBorder.none,
            ),
            style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14, height: 1.6),
          ),
        ),
        if (state.generatedContent.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            bgOpacity: 0.04,
            borderOpacity: 0.08,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded, size: 16, color: AppTheme.accent),
                    const SizedBox(width: 6),
                    const Text('AI Suggestion', style: TextStyle(color: AppTheme.accent, fontSize: 12, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        _sectionControllers[section]?.text = state.generatedContent;
                        onChanged(state.generatedContent);
                      },
                      child: const Text('Use This', style: TextStyle(color: AppTheme.emerald, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  state.generatedContent,
                  style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.8) : Colors.black87.withValues(alpha: 0.8), fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildNavButtons(ref, isDark),
      ],
    );
  }

  Widget _buildPreview(BuildContext context, WidgetRef ref, ResumeState state, bool isDark) {
    final resumeText = '''
${state.personalInfo['name'] ?? 'Your Name'}
${state.personalInfo['email'] ?? ''} | ${state.personalInfo['phone'] ?? ''} | ${state.personalInfo['linkedin'] ?? ''} | ${state.personalInfo['github'] ?? ''}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EDUCATION
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
${state.educationText.isNotEmpty ? state.educationText : 'Not provided'}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EXPERIENCE
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
${state.experienceText.isNotEmpty ? state.experienceText : 'Not provided'}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
SKILLS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
${state.skillsText.isNotEmpty ? state.skillsText : 'Not provided'}

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
PROJECTS
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
${state.projectsText.isNotEmpty ? state.projectsText : 'Not provided'}
''';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Resume Preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
            const Spacer(),
            IconButton(
              icon: Icon(Icons.copy_rounded, color: isDark ? Colors.white38 : Colors.black38),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: resumeText));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Resume copied to clipboard!'), duration: Duration(seconds: 1)),
                );
              },
              tooltip: 'Copy Resume',
            ),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(20),
          bgOpacity: 0.08,
          borderOpacity: 0.12,
          child: SelectableText(
            resumeText,
            style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13, height: 1.8, fontFamily: 'monospace'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: state.isGenerating
                ? null
                : () {
                    final aiService = ref.read(aiServiceProvider);
                    ref.read(resumeProvider.notifier).reviewResumeWithAI(resumeText, aiService);
                  },
            icon: state.isGenerating
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(state.isGenerating ? 'Analyzing Resume...' : 'AI ATS Score & Review'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        if (state.atsReview.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            padding: const EdgeInsets.all(16),
            bgOpacity: 0.06,
            borderOpacity: 0.14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.fact_check_rounded, color: AppTheme.emerald, size: 18),
                    SizedBox(width: 6),
                    Text('AI ATS Feedback', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.emerald)),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  state.atsReview,
                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildNavButtons(ref, isDark),
      ],
    );
  }

  Widget _buildNavButtons(WidgetRef ref, bool isDark) {
    final state = ref.watch(resumeProvider);
    return Row(
      children: [
        if (state.currentStep > 0)
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => ref.read(resumeProvider.notifier).prevStep(),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back'),
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white70 : Colors.black87,
                side: BorderSide(color: isDark ? Colors.white24 : Colors.black26),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        if (state.currentStep > 0) const SizedBox(width: 12),
        if (state.currentStep < 5)
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => ref.read(resumeProvider.notifier).nextStep(),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Next'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
      ],
    );
  }
}
