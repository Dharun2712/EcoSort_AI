import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ecosort_ai/core/theme/app_colors.dart';

enum _SegmentKind { markdown, table, warningCallout, criticalCallout }

class _MarkdownSegment {
  final _SegmentKind kind;
  final String content;

  const _MarkdownSegment(this.kind, this.content);
}

/// Renders AI assistant responses with rich Markdown formatting, EcoSort palette
/// styling, horizontally scrollable tables for small screens, and semantic
/// warning / critical safety callout boxes without exposing raw Markdown syntax.
class AiMarkdownMessage extends StatelessWidget {
  final String rawMarkdown;
  final bool selectable;

  const AiMarkdownMessage({
    super.key,
    required this.rawMarkdown,
    this.selectable = true,
  });

  /// Normalizes common LLM spacing/HTML quirks before Markdown parsing.
  static String normalizeMarkdown(String input) {
    var text = input.trim();
    // Ensure space after heading hashes (e.g., "###Answer" -> "### Answer")
    text = text.replaceAllMapped(
      RegExp(r'^(#{1,6})([^\s#])', multiLine: true),
      (m) => '${m.group(1)} ${m.group(2)}',
    );
    // Replace HTML line breaks inside LLM tables with comma-space
    text = text.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ', ');
    // Normalize bullet symbols "• " to standard Markdown "- "
    text = text.replaceAll(RegExp(r'^•\s+', multiLine: true), '- ');
    return text;
  }

  /// Splits normalized Markdown into standard Markdown, table blocks, and
  /// semantic warning/critical callouts so tables can scroll horizontally
  /// and warnings/safety notes receive distinct visual emphasis.
  static List<_MarkdownSegment> _parseSegments(String input) {
    final normalized = normalizeMarkdown(input);
    final lines = normalized.split('\n');
    final segments = <_MarkdownSegment>[];

    final buffer = <String>[];
    var i = 0;

    void flushMarkdown() {
      if (buffer.isNotEmpty) {
        final joined = buffer.join('\n').trim();
        if (joined.isNotEmpty) {
          segments.add(_MarkdownSegment(_SegmentKind.markdown, joined));
        }
        buffer.clear();
      }
    }

    bool isTableLine(String line) {
      final trimmed = line.trim();
      return trimmed.startsWith('|') && trimmed.contains('|', 1);
    }

    bool isTableSeparator(String line) {
      final trimmed = line.trim();
      return trimmed.startsWith('|') &&
          RegExp(r'^\|[\s:|-]+\|?$').hasMatch(trimmed);
    }

    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();

      // Detect Markdown table (header + separator row)
      if (isTableLine(trimmed) &&
          i + 1 < lines.length &&
          isTableSeparator(lines[i + 1])) {
        flushMarkdown();
        final tableLines = <String>[trimmed, lines[i + 1].trim()];
        i += 2;
        while (i < lines.length && isTableLine(lines[i])) {
          tableLines.add(lines[i].trim());
          i++;
        }
        segments.add(
          _MarkdownSegment(_SegmentKind.table, tableLines.join('\n')),
        );
        continue;
      }

      // Detect semantic callout lines (Critical / Safety vs Warning / Important Note)
      final strippedQuote =
          trimmed.startsWith('>') ? trimmed.substring(1).trim() : trimmed;
      final lower = strippedQuote.toLowerCase();

      bool isNewCalloutStart(String rawLine) {
        final t = rawLine.trim();
        final s = t.startsWith('>') ? t.substring(1).trim().toLowerCase() : t.toLowerCase();
        return s.startsWith('**critical') ||
            s.startsWith('critical:') ||
            s.startsWith('critical safety:') ||
            s.startsWith('**safety warning') ||
            s.startsWith('**warning') ||
            s.startsWith('warning:') ||
            s.startsWith('⚠️') ||
            s.startsWith('**important note:**') ||
            s.startsWith('important note:');
      }

      if (lower.startsWith('**critical') ||
          lower.startsWith('critical:') ||
          lower.startsWith('critical safety:') ||
          lower.startsWith('**safety warning')) {
        flushMarkdown();
        final calloutLines = <String>[strippedQuote];
        i++;
        while (i < lines.length &&
            lines[i].trim().startsWith('>') &&
            !isNewCalloutStart(lines[i])) {
          calloutLines.add(lines[i].trim().substring(1).trim());
          i++;
        }
        segments.add(
          _MarkdownSegment(
            _SegmentKind.criticalCallout,
            calloutLines.join('\n'),
          ),
        );
        continue;
      }

      if (lower.startsWith('**warning') ||
          lower.startsWith('warning:') ||
          lower.startsWith('⚠️') ||
          lower.startsWith('**important note:**') ||
          lower.startsWith('important note:')) {
        flushMarkdown();
        final calloutLines = <String>[strippedQuote];
        i++;
        while (i < lines.length &&
            lines[i].trim().startsWith('>') &&
            !isNewCalloutStart(lines[i])) {
          calloutLines.add(lines[i].trim().substring(1).trim());
          i++;
        }
        segments.add(
          _MarkdownSegment(
            _SegmentKind.warningCallout,
            calloutLines.join('\n'),
          ),
        );
        continue;
      }

      buffer.add(line);
      i++;
    }

    flushMarkdown();
    return segments;
  }

  MarkdownStyleSheet _buildStyleSheet(
    BuildContext context, {
    Color? paragraphColor,
    Color? strongColor,
  }) {
    final textColor = paragraphColor ?? AppColors.aiNormalText;
    final boldColor = strongColor ?? AppColors.aiPrimaryGreen;

    return MarkdownStyleSheet(
      h1: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.aiDarkGreen,
        height: 1.35,
      ),
      h1Padding: const EdgeInsets.only(top: 10, bottom: 4),
      h2: const TextStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: AppColors.aiDarkGreen,
        height: 1.35,
      ),
      h2Padding: const EdgeInsets.only(top: 10, bottom: 4),
      h3: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.aiDarkGreen,
        height: 1.35,
      ),
      h3Padding: const EdgeInsets.only(top: 10, bottom: 4),
      p: TextStyle(
        fontSize: 14,
        color: textColor,
        height: 1.5,
      ),
      pPadding: const EdgeInsets.only(bottom: 6),
      strong: TextStyle(
        fontWeight: FontWeight.w700,
        color: boldColor,
      ),
      em: const TextStyle(
        fontStyle: FontStyle.italic,
        color: AppColors.aiTeal,
      ),
      code: const TextStyle(
        fontSize: 12.5,
        fontFamily: 'monospace',
        fontWeight: FontWeight.w600,
        color: AppColors.aiTeal,
        backgroundColor: AppColors.aiLightGreen,
      ),
      codeblockPadding: const EdgeInsets.all(10),
      codeblockDecoration: BoxDecoration(
        color: AppColors.aiLightGreen,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      listBullet: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.aiPrimaryGreen,
      ),
      listIndent: 18,
      listBulletPadding: const EdgeInsets.only(right: 6),
      blockquote: const TextStyle(
        fontSize: 13.5,
        color: AppColors.aiNormalText,
        height: 1.45,
      ),
      blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      blockquoteDecoration: BoxDecoration(
        color: AppColors.aiLightGreen.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
        border: const Border(
          left: BorderSide(color: AppColors.aiPrimaryGreen, width: 3),
        ),
      ),
      a: const TextStyle(
        color: AppColors.aiTeal,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
      ),
      tableHead: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.aiDarkGreen,
      ),
      tableBody: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.aiNormalText,
        height: 1.35,
      ),
      tableHeadAlign: TextAlign.left,
      tableBorder: TableBorder.all(
        color: AppColors.outlineVariant,
        width: 1,
        borderRadius: BorderRadius.circular(8),
      ),
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      tableCellsDecoration: const BoxDecoration(
        color: AppColors.surface,
      ),
      tableColumnWidth: const IntrinsicColumnWidth(),
      horizontalRuleDecoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.outlineVariant, width: 1),
        ),
      ),
    );
  }

  Future<void> _handleTapLink(
    BuildContext context,
    String text,
    String? href,
  ) async {
    if (href == null || href.trim().isEmpty) return;
    final uri = Uri.tryParse(href.trim());
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $href')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final segments = _parseSegments(rawMarkdown);
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: segments.map((segment) {
        switch (segment.kind) {
          case _SegmentKind.table:
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 240),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: MarkdownBody(
                      data: segment.content,
                      selectable: selectable,
                      styleSheet: _buildStyleSheet(context),
                      onTapLink: (t, href, _) =>
                          _handleTapLink(context, t, href),
                    ),
                  ),
                ),
              ),
            );

          case _SegmentKind.warningCallout:
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.aiWarningBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.aiWarningOrange.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: AppColors.aiWarningOrange,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MarkdownBody(
                      data: segment.content.replaceFirst('⚠️', '').trim(),
                      selectable: selectable,
                      styleSheet: _buildStyleSheet(
                        context,
                        paragraphColor: AppColors.aiWarningText,
                        strongColor: AppColors.aiWarningText,
                      ),
                      onTapLink: (t, href, _) =>
                          _handleTapLink(context, t, href),
                    ),
                  ),
                ],
              ),
            );

          case _SegmentKind.criticalCallout:
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.aiCriticalBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.aiCriticalRed.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.gpp_maybe_outlined,
                      size: 18,
                      color: AppColors.aiCriticalRed,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MarkdownBody(
                      data: segment.content,
                      selectable: selectable,
                      styleSheet: _buildStyleSheet(
                        context,
                        paragraphColor: AppColors.aiCriticalRed,
                        strongColor: AppColors.aiCriticalRed,
                      ),
                      onTapLink: (t, href, _) =>
                          _handleTapLink(context, t, href),
                    ),
                  ),
                ],
              ),
            );

          case _SegmentKind.markdown:
            return MarkdownBody(
              data: segment.content,
              selectable: selectable,
              styleSheet: _buildStyleSheet(context),
              onTapLink: (t, href, _) => _handleTapLink(context, t, href),
            );
        }
      }).toList(),
    );
  }
}
