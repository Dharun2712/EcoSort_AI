import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/models/app_message.dart';
import 'package:ecosort_ai/services/groq_ai_service.dart';

class AiAssistantScreen extends StatefulWidget {
  final GroqAiService? service;

  const AiAssistantScreen({super.key, this.service});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late final GroqAiService _aiService;
  final TextEditingController _promptController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<AppMessage> _messages = [];
  bool _isLoading = false;

  final List<String> _suggestedQuestions = [
    'What type of waste is an apple?',
    'Which waste category has the highest collection?',
    'Explain the inductive proximity sensor.',
    'Explain the capacitive moisture sensor.',
    'What is the function of the RGB colour sensor?',
    'Summarize today\'s waste collection.',
  ];

  @override
  void initState() {
    super.initState();
    _aiService = widget.service ?? GroqAiService();

    _messages.add(
      AppMessage.create(
        type: AppMessageType.info,
        title: 'EcoSort Assistant',
        message:
            'Hello! Ask me about waste classification, ESP32 sensors, or your live Supabase collection telemetry.',
        chatType: AiChatMessageType.system,
        metadata: const {'source_label': 'System Notice'},
      ),
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    super.dispose();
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

  List<Map<String, String>> _buildHistoryPayload() {
    final history = <Map<String, String>>[];
    for (final msg in _messages) {
      if (msg.isUser) {
        history.add({'role': 'user', 'content': msg.message});
      } else if (msg.metadata?['source'] == 'groq_ai') {
        history.add({'role': 'assistant', 'content': msg.message});
      }
    }
    return history;
  }

  Future<void> _sendMessage([String? text, bool appendUserMessage = true]) async {
    final prompt = text ?? _promptController.text.trim();
    if (prompt.isEmpty || _isLoading) return;

    if (appendUserMessage) {
      _promptController.clear();
    }

    final history = _buildHistoryPayload();

    setState(() {
      if (appendUserMessage) {
        _messages.add(
          AppMessage.create(
            type: AppMessageType.info,
            title: 'You',
            message: prompt,
            isUser: true,
          ),
        );
      }
      _isLoading = true;
    });
    _scrollToBottom();

    final response = await _aiService.askQuestion(
      prompt,
      history: history,
      onRetry: () => _sendMessage(prompt, false),
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        _messages.add(response);
      });
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'EcoSort AI Assistant',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              'Supabase Edge Proxy · Groq LLM',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Suggested Questions Strip
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              color: AppColors.surface,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: _suggestedQuestions.map((q) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(
                          q,
                          style: const TextStyle(fontSize: 12),
                        ),
                        backgroundColor: AppColors.surfaceContainerLow,
                        side: const BorderSide(color: AppColors.outlineVariant),
                        onPressed: () => _sendMessage(q),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.outlineVariant),

            // Message Thread
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return _buildMessageBubble(msg);
                },
              ),
            ),

            if (_isLoading)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                alignment: Alignment.centerLeft,
                child: const Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Analyzing telemetry with Groq...',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

            // Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promptController,
                      decoration: const InputDecoration(
                        hintText: 'Ask about waste sorting, sensors, or stats...',
                        hintStyle: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      maxLines: null,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send_rounded, color: AppColors.primary),
                    onPressed: () => _sendMessage(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(AppMessage msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16).copyWith(
              bottomRight: const Radius.circular(2),
            ),
          ),
          child: Text(
            msg.message,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.3,
            ),
          ),
        ),
      );
    }

    final isGroqAi = msg.metadata?['source'] == 'groq_ai';
    final isOfflineFallback = msg.type == AppMessageType.ai_fallback;
    final isError =
        msg.type == AppMessageType.error || msg.type == AppMessageType.validation;
    final sourceLabel = msg.metadata?['source_label'] as String?;
    final dataBadge = msg.metadata?['data_badge'] as String?;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14, right: 36),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isGroqAi ? AppColors.surface : msg.containerColor,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomLeft: const Radius.circular(2),
          ),
          border: Border.all(
            color: isError
                ? AppColors.error.withValues(alpha: 0.35)
                : (isGroqAi
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : AppColors.outlineVariant),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                Icon(msg.icon, size: 16, color: msg.color),
                Text(
                  msg.title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: msg.color,
                  ),
                ),
                if (sourceLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isGroqAi
                          ? AppColors.primaryContainer
                          : (isOfflineFallback
                              ? AppColors.warningContainer
                              : AppColors.surfaceContainer),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      sourceLabel,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: isGroqAi
                            ? AppColors.onPrimaryContainer
                            : (isOfflineFallback
                                ? AppColors.onWarningContainer
                                : AppColors.onSurfaceVariant),
                      ),
                    ),
                  ),
                if (dataBadge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      dataBadge,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSecondaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              msg.message,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.onSurface,
                height: 1.4,
              ),
            ),
            if (msg.retryAction != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: msg.retryAction,
                icon: const Icon(Icons.refresh, size: 14),
                label: const Text('Retry Request', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(50, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
