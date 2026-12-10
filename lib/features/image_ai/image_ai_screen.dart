import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'package:syllago_ai/core/services/ai_service.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/widgets/studio_widgets.dart';
import 'package:syllago_ai/features/image_ai/image_ai_provider.dart';

export 'image_ai_provider.dart';

/// Image AI Studio screen combining AI artwork creation (`Create Art`) and
/// multimodal image analysis (`Vision AI`).
class ImageAiScreen extends ConsumerStatefulWidget {
  const ImageAiScreen({super.key});

  @override
  ConsumerState<ImageAiScreen> createState() => _ImageAiScreenState();
}

class _ImageAiScreenState extends ConsumerState<ImageAiScreen> {
  int _activeTab = 0;

  @override
  Widget build(BuildContext context) {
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
                  icon: Icons.auto_awesome_rounded,
                  title: 'Image AI Studio',
                  subtitle: 'Create artwork & analyze notes or photos',
                ),
                const SizedBox(height: 14),
                SegmentedTabSwitcher(
                  activeIndex: _activeTab,
                  onChanged: (index) => setState(() => _activeTab = index),
                  tabs: const [
                    SegmentedTabItem(icon: Icons.palette_rounded, label: 'Create Art'),
                    SegmentedTabItem(icon: Icons.document_scanner_rounded, label: 'Vision AI'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _activeTab,
              children: [
                _ImageGenerationView(
                  isDark: isDark,
                  onInspectGenerated: (bytes) {
                    ref.read(imageAnalysisProvider.notifier).setImageBytes(bytes);
                    setState(() => _activeTab = 1);
                  },
                ),
                _ImageAnalysisView(isDark: isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _openFullscreenImage(BuildContext context, Uint8List bytes, String? caption) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.94),
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.5,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          Positioned(
            top: 18,
            right: 18,
            child: IconButton.filled(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
            ),
          ),
          if (caption != null && caption.isNotEmpty)
            Positioned(
              left: 20,
              right: 20,
              bottom: 28,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  caption,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

// --- Generation View ---
class _ImageGenerationView extends ConsumerStatefulWidget {
  final bool isDark;
  final void Function(Uint8List bytes) onInspectGenerated;

  const _ImageGenerationView({
    required this.isDark,
    required this.onInspectGenerated,
  });

  @override
  ConsumerState<_ImageGenerationView> createState() => _ImageGenerationViewState();
}

class _ImageGenerationViewState extends ConsumerState<_ImageGenerationView> {
  final _promptController = TextEditingController();
  bool _isEnhancing = false;

  @override
  void initState() {
    super.initState();
    _promptController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _enhancePrompt() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a short idea first, then tap AI Enhance.')),
      );
      return;
    }
    final aiService = ref.read(aiServiceProvider);
    if (!aiService.hasApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add GEMINI_API_KEY in .env to use AI Prompt Enhance.')),
      );
      return;
    }
    setState(() => _isEnhancing = true);
    try {
      final res = await aiService.model.generateContent([
        Content.text(
          'Rewrite this image idea into a vivid, concise 20-word text-to-image prompt (lighting, style, detail). Return ONLY the enhanced prompt:\n$text',
        ),
      ]).timeout(const Duration(seconds: 10));
      if (mounted && res.text != null && res.text!.trim().isNotEmpty) {
        _promptController.text = res.text!.trim();
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isEnhancing = false);
    }
  }

  Future<void> _saveImageToDevice(Uint8List bytes) async {
    try {
      Directory targetDir = Directory.systemTemp;
      final androidDownloads = Directory('/storage/emulated/0/Download');
      if (await androidDownloads.exists()) {
        targetDir = androidDownloads;
      }
      final file = File(
        '${targetDir.path}/syllago_ai_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved image to ${file.path}')),
        );
      }
    } catch (_) {
      try {
        final fallback = File(
          '${Directory.systemTemp.path}/syllago_ai_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await fallback.writeAsBytes(bytes);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Saved image to ${fallback.path}')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save image: $e')),
          );
        }
      }
    }
  }

  ImageAspectPreset _currentPreset(ImageGenState state) => imageAspectPresets.firstWhere(
        (p) => p.label == state.selectedAspect,
        orElse: () => imageAspectPresets.first,
      );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(imageGenProvider);
    final preset = _currentPreset(state);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStudioCanvas(state, preset),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.all(16),
            bgOpacity: widget.isDark ? 0.06 : 0.03,
            borderOpacity: widget.isDark ? 0.14 : 0.12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text(
                      'Prompt',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: widget.isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        final idea = inspirationPrompts[Random().nextInt(inspirationPrompts.length)];
                        _promptController.text = idea.prompt;
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.casino_outlined, size: 15, color: AppTheme.secondary),
                            const SizedBox(width: 4),
                            const Text(
                              'Surprise',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _isEnhancing ? null : _enhancePrompt,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.accent.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isEnhancing)
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent),
                              )
                            else
                              const Icon(Icons.auto_fix_high_rounded, size: 14, color: AppTheme.accent),
                            const SizedBox(width: 5),
                            const Text(
                              'AI Enhance',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _promptController,
                  maxLines: 3,
                  minLines: 2,
                  style: TextStyle(
                    fontSize: 14,
                    color: widget.isDark ? Colors.white : Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Describe what you want to create...',
                    hintStyle: TextStyle(color: widget.isDark ? Colors.white38 : Colors.black38),
                    filled: true,
                    fillColor: widget.isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.black.withValues(alpha: 0.03),
                    suffixIcon: _promptController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear_rounded,
                              size: 18,
                              color: widget.isDark ? Colors.white38 : Colors.black38,
                            ),
                            onPressed: () => _promptController.clear(),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: inspirationPrompts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final idea = inspirationPrompts[index];
                      return InkWell(
                        onTap: () => _promptController.text = idea.prompt,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: widget.isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: widget.isDark ? Colors.white12 : Colors.black12,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.bolt_rounded, size: 13, color: AppTheme.amber),
                              const SizedBox(width: 4),
                              Text(
                                idea.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: widget.isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Art Style',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: widget.isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: styleOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final opt = styleOptions[index];
                      final isSelected = state.selectedStyle == opt.name;
                      return GestureDetector(
                        onTap: () => ref.read(imageGenProvider.notifier).setStyle(opt.name),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            gradient: isSelected ? AppTheme.primaryGradient : null,
                            color: isSelected
                                ? null
                                : (widget.isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : Colors.black.withValues(alpha: 0.05)),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : (widget.isDark ? Colors.white12 : Colors.black12),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                opt.icon,
                                size: 14,
                                color: isSelected
                                    ? Colors.white
                                    : (widget.isDark ? Colors.white60 : Colors.black54),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                opt.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : (widget.isDark ? Colors.white70 : Colors.black87),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Canvas Ratio',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: widget.isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: imageAspectPresets.map((item) {
                    final isSelected = state.selectedAspect == item.label;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: item == imageAspectPresets.last ? 0 : 8),
                        child: GestureDetector(
                          onTap: () => ref.read(imageGenProvider.notifier).setAspectRatio(item.label),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.secondary.withValues(alpha: 0.2)
                                  : (widget.isDark
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : Colors.black.withValues(alpha: 0.04)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.secondary
                                    : (widget.isDark ? Colors.white12 : Colors.black12),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? AppTheme.secondary
                                        : (widget.isDark ? Colors.white : Colors.black87),
                                  ),
                                ),
                                Text(
                                  '${item.width}x${item.height}',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: widget.isDark ? Colors.white54 : Colors.black45,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                GradientActionButton(
                  icon: Icons.auto_awesome_rounded,
                  isLoading: state.isLoading,
                  label: state.cooldownSeconds > 0
                      ? 'Cooldown (${state.cooldownSeconds}s)'
                      : (state.isLoading ? 'Creating Artwork...' : 'Generate Artwork'),
                  onPressed: (state.isLoading || state.cooldownSeconds > 0)
                      ? null
                      : () {
                          if (_promptController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter an image prompt first.')),
                            );
                            return;
                          }
                          FocusScope.of(context).unfocus();
                          ref.read(imageGenProvider.notifier).generateImage(_promptController.text);
                        },
                ),
              ],
            ),
          ),
          if (state.history.isNotEmpty) ...[
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Creations (${state.history.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: widget.isDark ? Colors.white : Colors.black87,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(imageGenProvider.notifier).clearHistory(),
                  child: const Text('Clear All', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: state.history.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = state.history[index];
                  final isSelected = identical(item.bytes, state.imageBytes);
                  return GestureDetector(
                    onTap: () {
                      _promptController.text = item.prompt;
                      ref.read(imageGenProvider.notifier).selectHistoryItem(item);
                    },
                    child: Container(
                      width: 92,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primary
                              : (widget.isDark ? Colors.white24 : Colors.black12),
                          width: isSelected ? 2.5 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(item.bytes, fit: BoxFit.cover),
                            Positioned(
                              left: 4,
                              right: 4,
                              bottom: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.style == 'None' ? item.aspectRatio : item.style,
                                  style: const TextStyle(color: Colors.white, fontSize: 9),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStudioCanvas(ImageGenState state, ImageAspectPreset preset) {
    if (state.isLoading) {
      return GlassCard(
        padding: const EdgeInsets.all(14),
        bgOpacity: widget.isDark ? 0.06 : 0.03,
        borderOpacity: 0.18,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 340),
          child: AspectRatio(
            aspectRatio: preset.ratio,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primary.withValues(alpha: 0.25),
                    AppTheme.secondary.withValues(alpha: 0.2),
                    AppTheme.accent.withValues(alpha: 0.25),
                  ],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 14),
                  Text(
                    'Crafting ${preset.width}x${preset.height} artwork...',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.selectedStyle == 'None' ? 'Standard style' : '${state.selectedStyle} style',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).shimmer(
                  duration: 1400.ms,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
          ),
        ),
      );
    }

    if (state.error != null) {
      return GlassCard(
        padding: const EdgeInsets.all(20),
        bgOpacity: widget.isDark ? 0.06 : 0.03,
        borderOpacity: 0.2,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.amber.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.hourglass_bottom_rounded, color: AppTheme.amber, size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              state.error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: widget.isDark ? Colors.white70 : Colors.black87,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: state.cooldownSeconds > 0
                  ? null
                  : () {
                      final prompt = state.lastPrompt ?? _promptController.text;
                      ref.read(imageGenProvider.notifier).generateImage(prompt);
                    },
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                state.cooldownSeconds > 0 ? 'Retry in ${state.cooldownSeconds}s' : 'Retry',
              ),
            ),
          ],
        ),
      );
    }

    if (state.imageBytes != null) {
      final badgeParts = [
        if (state.providerLabel != null) state.providerLabel!,
        state.selectedAspect,
        if (state.selectedStyle != 'None') state.selectedStyle,
      ];
      return GlassCard(
        padding: const EdgeInsets.all(14),
        bgOpacity: widget.isDark ? 0.06 : 0.03,
        borderOpacity: widget.isDark ? 0.16 : 0.14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: () => _openFullscreenImage(context, state.imageBytes!, state.lastPrompt),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.memory(
                        state.imageBytes!,
                        width: double.infinity,
                        fit: BoxFit.contain,
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.zoom_out_map_rounded, color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Zoom', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badgeParts.join(' • '),
                            style: const TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _CanvasActionChip(
                  icon: Icons.download_rounded,
                  label: 'Save',
                  isDark: widget.isDark,
                  onTap: () => _saveImageToDevice(state.imageBytes!),
                ),
                _CanvasActionChip(
                  icon: Icons.refresh_rounded,
                  label: state.cooldownSeconds > 0 ? 'Wait ${state.cooldownSeconds}s' : 'New Seed',
                  isDark: widget.isDark,
                  onTap: state.cooldownSeconds > 0
                      ? null
                      : () {
                          final prompt = state.lastPrompt ?? _promptController.text;
                          ref.read(imageGenProvider.notifier).generateImage(prompt);
                        },
                ),
                _CanvasActionChip(
                  icon: Icons.document_scanner_rounded,
                  label: 'Analyze',
                  isDark: widget.isDark,
                  onTap: () => widget.onInspectGenerated(state.imageBytes!),
                ),
                if (state.imageUrl != null)
                  _CanvasActionChip(
                    icon: Icons.link_rounded,
                    label: 'Copy Link',
                    isDark: widget.isDark,
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: state.imageUrl!));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Image link copied to clipboard!')),
                        );
                      }
                    },
                  ),
              ],
            ),
          ],
        ),
      ).animate().fadeIn(duration: 300.ms);
    }

    return GlassCard(
      padding: const EdgeInsets.all(14),
      bgOpacity: widget.isDark ? 0.05 : 0.03,
      borderOpacity: widget.isDark ? 0.14 : 0.12,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 170),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primary.withValues(alpha: widget.isDark ? 0.14 : 0.08),
              AppTheme.accent.withValues(alpha: widget.isDark ? 0.10 : 0.06),
            ],
          ),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: AppTheme.primary, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              'Ready to Create (${preset.label} • ${preset.width}x${preset.height})',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: widget.isDark ? Colors.white : Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Pick an idea chip below or write your own prompt to generate AI art.',
              style: TextStyle(
                fontSize: 12,
                color: widget.isDark ? Colors.white60 : Colors.black54,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CanvasActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  final VoidCallback? onTap;

  const _CanvasActionChip({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : Colors.black.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: isDark ? Colors.white : Colors.black87),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Analysis View ---
class _ImageAnalysisView extends ConsumerStatefulWidget {
  final bool isDark;

  const _ImageAnalysisView({required this.isDark});

  @override
  ConsumerState<_ImageAnalysisView> createState() => _ImageAnalysisViewState();
}

class _ImageAnalysisViewState extends ConsumerState<_ImageAnalysisView> {
  final _questionController = TextEditingController();

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  void _runAnalysis([String? overridePrompt]) {
    final customPrompt = (overridePrompt ?? _questionController.text).trim();
    final prompt = customPrompt.isNotEmpty
        ? customPrompt
        : 'Extract and describe all the relevant text and content from this image in detail. Format cleanly as markdown.';
    FocusScope.of(context).unfocus();
    ref.read(imageAnalysisProvider.notifier).analyzeImage(
          ref.read(aiServiceProvider),
          prompt,
        );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final state = ref.watch(imageAnalysisProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.imageBytes == null)
            GlassCard(
              padding: const EdgeInsets.all(24),
              bgOpacity: isDark ? 0.06 : 0.03,
              borderOpacity: isDark ? 0.15 : 0.14,
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primary.withValues(alpha: 0.22),
                          AppTheme.secondary.withValues(alpha: 0.22),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.document_scanner_rounded, size: 42, color: AppTheme.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Analyze Notes, Diagrams & Photos',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Upload homework, handwritten notes, diagrams, or code screenshots for instant OCR and explanations.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: _buildUploadButton(
                          icon: Icons.photo_library_rounded,
                          label: 'Gallery',
                          color: AppTheme.primary,
                          onTap: () => ref.read(imageAnalysisProvider.notifier).pickImage(ImageSource.gallery),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildUploadButton(
                          icon: Icons.camera_alt_rounded,
                          label: 'Camera',
                          color: AppTheme.secondary,
                          onTap: () => ref.read(imageAnalysisProvider.notifier).pickImage(ImageSource.camera),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            GlassCard(
              padding: const EdgeInsets.all(16),
              bgOpacity: isDark ? 0.06 : 0.03,
              borderOpacity: isDark ? 0.15 : 0.14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: () => _openFullscreenImage(context, state.imageBytes!, 'Uploaded Image'),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            state.imageBytes!,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => _openFullscreenImage(context, state.imageBytes!, 'Uploaded Image'),
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.zoom_out_map_rounded, color: Colors.white, size: 16),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => ref.read(imageAnalysisProvider.notifier).clearImage(),
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: AppTheme.rose.withValues(alpha: 0.88),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: visionPresets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final action = visionPresets[index];
                        return InkWell(
                          onTap: state.isLoading
                              ? null
                              : () {
                                  _questionController.text = action.prompt;
                                  _runAnalysis(action.prompt);
                                },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(action.icon, size: 14, color: AppTheme.primary),
                                const SizedBox(width: 6),
                                Text(
                                  action.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _questionController,
                    maxLines: 2,
                    minLines: 1,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Ask anything about this image (optional)...',
                      hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 12),
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.03),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  GradientActionButton(
                    icon: Icons.document_scanner_rounded,
                    isLoading: state.isLoading,
                    label: state.isLoading ? 'Analyzing Image...' : 'Analyze Image',
                    onPressed: state.isLoading ? null : () => _runAnalysis(),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          if (state.resultText != null)
            GlassCard(
              padding: const EdgeInsets.all(18),
              bgOpacity: isDark ? 0.06 : 0.03,
              borderOpacity: isDark ? 0.15 : 0.14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppTheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'AI Vision Insights',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy Result',
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: state.resultText!));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Analysis copied to clipboard!')),
                            );
                          }
                        },
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                  Divider(color: isDark ? Colors.white12 : Colors.black12, height: 20),
                  MarkdownBody(
                    data: state.resultText!,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                      p: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                      ),
                      code: TextStyle(
                        fontSize: 13,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 280.ms),
        ],
      ),
    );
  }

  static Widget _buildUploadButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
