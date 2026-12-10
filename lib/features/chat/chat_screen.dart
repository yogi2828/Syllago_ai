import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:image_picker/image_picker.dart';
import 'package:syllago_ai/core/theme/app_theme.dart';
import 'package:syllago_ai/features/chat/chat_controller.dart';
import 'package:syllago_ai/core/widgets/glass_card.dart';
import 'package:syllago_ai/core/widgets/studio_widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String? initialPrompt;

  const ChatScreen({super.key, this.initialPrompt});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.initialPrompt != null && widget.initialPrompt!.trim().isNotEmpty) {
      _textController.text = widget.initialPrompt!;
    }
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPrompt != null &&
        widget.initialPrompt != oldWidget.initialPrompt &&
        widget.initialPrompt!.trim().isNotEmpty) {
      _textController.text = widget.initialPrompt!;
    }
  }
  
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(source: source);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _selectedImage = picked;
          _selectedImageBytes = bytes;
        });
      }
    } catch (_) {}
  }

  void _startVoiceInput() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          
          // Simulate voice wave states
          Future.delayed(const Duration(seconds: 2), () {
            if (context.mounted && Navigator.of(context).canPop()) {
              Navigator.pop(context);
            }
            if (!mounted) return;
            setState(() {
              _textController.text = "What is the future of Artificial Intelligence and quantum computing?";
            });
            ScaffoldMessenger.of(this.context).showSnackBar(
              const SnackBar(
                content: Text('Voice transcribed: "What is the future of Artificial Intelligence and quantum computing?"'),
                duration: Duration(seconds: 3),
              ),
            );
          });

          return Container(
            height: 250,
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Listening...',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                // Simulated pulsing sound wave animation
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 6,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )
                    .animate(onPlay: (controller) => controller.repeat(reverse: true))
                    .scaleY(
                      begin: 0.3,
                      end: 1.5,
                      duration: Duration(milliseconds: 400 + (index * 100)),
                      curve: Curves.easeInOut,
                    );
                  }),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Speak now...',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _sendMessage() {
    final text = _textController.text;
    if (text.isNotEmpty || _selectedImageBytes != null) {
      ref.read(chatControllerProvider.notifier).sendMessage(
        text,
        imageBytes: _selectedImageBytes,
        imagePath: _selectedImage?.path,
      );
      _textController.clear();
      setState(() {
        _selectedImage = null;
        _selectedImageBytes = null;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatControllerProvider);
    final isLoading = ref.watch(chatControllerProvider.notifier).isLoading;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<List<ChatMessage>>(chatControllerProvider, (previous, next) {
      if (previous != null && next.length > previous.length) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: ScreenHeader(
              icon: Icons.chat_bubble_rounded,
              title: 'AI Assistant',
              subtitle: 'Ask anything, paste code, or attach an image',
              trailing: IconButton(
                icon: Icon(
                  Icons.delete_sweep_rounded,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
                tooltip: 'Clear Chat History',
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                      title: const Text('Clear Chat?'),
                      content: const Text('Are you sure you want to clear your conversation history?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                        TextButton(
                          onPressed: () {
                            ref.read(chatControllerProvider.notifier).clearHistory();
                            Navigator.pop(context);
                          },
                          child: const Text('Clear', style: TextStyle(color: Colors.redAccent)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: messages.isEmpty
                ? _buildEmptyState(isDark)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return _buildMessageBubble(message, isDark);
                    },
                  ),
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.secondary),
                ),
              ),
            ),
          _buildMessageInput(isDark),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    final starters = [
      {'title': 'Explain DSA Code', 'prompt': 'Can you explain the difference between a stack and a queue with code?', 'icon': Icons.insights_rounded},
      {'title': 'Learn Mobile UI', 'prompt': 'What are the best practices for clean Flutter UI architecture?', 'icon': Icons.phone_android_rounded},
      {'title': 'General AI Helper', 'prompt': 'Explain quantum physics to me in 3 simple sentences.', 'icon': Icons.psychology_rounded},
      {'title': 'Vision OCR Q&A', 'prompt': 'Upload an image and ask me to transcribe or explain it!', 'icon': Icons.add_photo_alternate_rounded},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          const Icon(Icons.chat_bubble_outline_rounded, size: 64, color: AppTheme.primary),
          const SizedBox(height: 16),
          Text(
            'Start a Conversation',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask me anything, or upload an image to analyze it. Try one of these prompts:',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: isDark ? Colors.white54 : Colors.black54),
          ),
          const SizedBox(height: 32),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.4,
            ),
            itemCount: starters.length,
            itemBuilder: (context, index) {
              final s = starters[index];
              return GlassCard(
                onTap: () {
                  _textController.text = s['prompt'] as String;
                },
                padding: const EdgeInsets.all(12),
                bgOpacity: isDark ? 0.05 : 0.03,
                borderOpacity: 0.1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(s['icon'] as IconData, color: AppTheme.primary, size: 24),
                    const SizedBox(height: 8),
                    Text(
                      s['title'] as String,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool isDark) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (message.imagePath != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4, right: 4),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(message.imagePath!),
                  width: 150,
                  height: 150,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 150,
                    height: 150,
                    color: Colors.grey,
                    child: const Icon(Icons.broken_image_rounded),
                  ),
                ),
              ),
            ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: message.isUser ? AppTheme.primary : (isDark ? AppTheme.darkBg.withValues(alpha: 0.5) : AppTheme.lightCard),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: message.isUser ? const Radius.circular(16) : const Radius.circular(0),
                bottomRight: message.isUser ? const Radius.circular(0) : const Radius.circular(16),
              ),
              border: Border.all(
                color: message.isUser ? Colors.transparent : (isDark ? Colors.white12 : Colors.black12),
              ),
            ),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75,
            ),
            child: message.isUser
                ? Text(
                    message.text,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  )
                : MarkdownBody(
                    data: message.text,
                    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                      p: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14, height: 1.5),
                      code: TextStyle(
                        backgroundColor: isDark ? Colors.black45 : Colors.black12,
                        color: AppTheme.emerald,
                        fontSize: 12,
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: isDark ? Colors.black45 : Colors.black12,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
          ),
          if (!message.isUser)
            _buildAssistantToolbar(message),
        ],
      ),
    );
  }

  Widget _buildAssistantToolbar(ChatMessage message) {
    final hasCode = message.text.contains('```');
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 2, bottom: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 16, color: Colors.grey),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message.text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Response copied to clipboard!'), duration: Duration(seconds: 1)),
              );
            },
            tooltip: 'Copy Response',
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
          ),
          if (hasCode) ...[
            const SizedBox(width: 12),
            InkWell(
              onTap: () {
                final regex = RegExp(r'```[a-zA-Z]*\n([\s\S]*?)\n```');
                final matches = regex.allMatches(message.text);
                if (matches.isNotEmpty) {
                  final code = matches.map((m) => m.group(1)).join('\n\n');
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Code copied to clipboard!'), duration: Duration(seconds: 1)),
                  );
                } else {
                  Clipboard.setData(ClipboardData(text: message.text));
                }
              },
              child: const Row(
                children: [
                  Icon(Icons.code_rounded, size: 14, color: AppTheme.emerald),
                  SizedBox(width: 4),
                  Text('Copy Code Only', style: TextStyle(fontSize: 11, color: AppTheme.emerald, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 16, color: Colors.grey),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Reading response aloud: "${message.text.substring(0, message.text.length > 60 ? 60 : message.text.length)}..."'),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
            tooltip: 'Read Aloud',
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16).copyWith(bottom: 24),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBg : AppTheme.lightSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_selectedImage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_selectedImage!.path),
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent),
                        onPressed: () {
                          setState(() {
                            _selectedImage = null;
                            _selectedImageBytes = null;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.add_photo_alternate_rounded, color: AppTheme.primary),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (context) => SafeArea(
                      child: Wrap(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.photo_library_rounded),
                            title: const Text('Gallery'),
                            onTap: () {
                              Navigator.pop(context);
                              _pickImage(ImageSource.gallery);
                            },
                          ),
                          ListTile(
                            leading: const Icon(Icons.camera_alt_rounded),
                            title: const Text('Camera'),
                            onTap: () {
                              Navigator.pop(context);
                              _pickImage(ImageSource.camera);
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.mic_none_rounded, color: AppTheme.secondary),
                onPressed: _startVoiceInput,
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
                  ),
                  child: TextField(
                    controller: _textController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: const InputDecoration(
                      hintText: 'Ask anything...',
                      hintStyle: TextStyle(color: AppTheme.textSecondaryDark),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: AppTheme.primary,
                child: IconButton(
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  onPressed: _sendMessage,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
