import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';
import 'package:ecosort_ai/models/app_message.dart';
import 'package:ecosort_ai/services/groq_ai_service.dart';
import 'package:ecosort_ai/widgets/ai_markdown_message.dart';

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
    'What is the pencil waste category?',
    'Compare collected waste by category.',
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
            '### Welcome to EcoSort AI\n'
            'Ask me about **waste classification**, **ESP32-S3 sensors** '
            '(`Inductive`, `Moisture`, `TCS3200 RGB`), or your live **Supabase** collection telemetry.',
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
          icon: const Icon(Icons.arrow_back, color: AppColors.aiDarkGreen),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.aiLightGreen,
              child: Icon(
                Icons.smart_toy_outlined,
                size: 18,
                color: AppColors.aiPrimaryGreen,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EcoSort AI Assistant',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.aiDarkGreen,
                    ),
                  ),
                  Text(
                    'Groq LLM · Supabase Verified Context',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.aiTeal,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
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
              padding: const EdgeInsets.symmetric(vertical: 10),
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
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.aiDarkGreen,
                          ),
                        ),
                        backgroundColor: AppColors.aiLightGreen,
                        side: BorderSide(
                          color: AppColors.aiPrimaryGreen.withValues(alpha: 0.25),
                        ),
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
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isLoading && index == _messages.length) {
                    return _buildLoadingBubble();
                  }
                  final msg = _messages[index];
                  return _buildMessageBubble(context, msg);
                },
              ),
            ),

            // Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: TextField(
                        controller: _promptController,
                        decoration: const InputDecoration(
                          hintText: 'Ask about waste sorting, sensors, or stats...',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.onSurfaceVariant,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        maxLines: 4,
                        minLines: 1,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _isLoading
                        ? AppColors.outline
                        : AppColors.aiPrimaryGreen,
                    child: IconButton(
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _isLoading ? null : () => _sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16, right: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomLeft: const Radius.circular(4),
          ),
          border: Border.all(
            color: AppColors.aiPrimaryGreen.withValues(alpha: 0.25),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.aiPrimaryGreen,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Analyzing telemetry with Groq...',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.aiDarkGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, AppMessage msg) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxBubbleWidth = math.min(screenWidth * 0.86, 540.0);

    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxBubbleWidth * 0.9),
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.aiPrimaryGreen,
              borderRadius: BorderRadius.circular(18).copyWith(
                bottomRight: const Radius.circular(4),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.aiDarkGreen.withValues(alpha: 0.12),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              msg.message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ),
      );
    }

    final isGroqAi = msg.metadata?['source'] == 'groq_ai';
    final isOfflineFallback = msg.type == AppMessageType.ai_fallback;
    final isError = msg.type == AppMessageType.error ||
        msg.type == AppMessageType.validation ||
        msg.type == AppMessageType.authentication;
    final isRateLimit = msg.type == AppMessageType.rate_limit;
    final sourceLabel = msg.metadata?['source_label'] as String?;
    final dataBadge = msg.metadata?['data_badge'] as String?;

    Color cardBackground;
    Color cardBorder;
    if (isError) {
      cardBackground = AppColors.aiCriticalBg;
      cardBorder = AppColors.aiCriticalRed.withValues(alpha: 0.35);
    } else if (isOfflineFallback || isRateLimit) {
      cardBackground = AppColors.surface;
      cardBorder = AppColors.aiWarningOrange.withValues(alpha: 0.45);
    } else if (isGroqAi) {
      cardBackground = AppColors.surface;
      cardBorder = AppColors.aiPrimaryGreen.withValues(alpha: 0.3);
    } else {
      cardBackground = AppColors.aiLightGreen.withValues(alpha: 0.55);
      cardBorder = AppColors.outlineVariant;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBackground,
            borderRadius: BorderRadius.circular(18).copyWith(
              bottomLeft: const Radius.circular(4),
            ),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Icon, Title, Source Label & Data Badge
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  Icon(
                    msg.icon,
                    size: 16,
                    color: isGroqAi
                        ? AppColors.aiPrimaryGreen
                        : (isError
                            ? AppColors.aiCriticalRed
                            : (isOfflineFallback || isRateLimit
                                ? AppColors.aiWarningOrange
                                : AppColors.aiDarkGreen)),
                  ),
                  Text(
                    msg.title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isGroqAi
                          ? AppColors.aiDarkGreen
                          : (isError
                              ? AppColors.aiCriticalRed
                              : AppColors.aiNormalText),
                    ),
                  ),
                  if (sourceLabel != null)
                    _buildBadge(
                      label: sourceLabel,
                      bgColor: isGroqAi
                          ? AppColors.aiLightGreen
                          : (isOfflineFallback || isRateLimit
                              ? AppColors.aiWarningBg
                              : (isError
                                  ? AppColors.aiCriticalBg
                                  : AppColors.surface)),
                      textColor: isGroqAi
                          ? AppColors.aiDarkGreen
                          : (isOfflineFallback || isRateLimit
                              ? AppColors.aiWarningText
                              : (isError
                                  ? AppColors.aiCriticalRed
                                  : AppColors.onSurfaceVariant)),
                    ),
                  if (dataBadge != null)
                    _buildBadge(
                      label: dataBadge,
                      bgColor: AppColors.aiTealLight,
                      textColor: AppColors.aiTeal,
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // Rich Markdown Body (never shows raw ** or ## or |---|)
              AiMarkdownMessage(rawMarkdown: msg.message),

              if (msg.retryAction != null) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: msg.retryAction,
                  icon: const Icon(Icons.refresh, size: 15),
                  label: const Text(
                    'Retry Request',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.aiPrimaryGreen,
                    side: BorderSide(
                      color: AppColors.aiPrimaryGreen.withValues(alpha: 0.4),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    minimumSize: const Size(50, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
