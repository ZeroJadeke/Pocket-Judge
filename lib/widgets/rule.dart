import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/core_rules/rule.dart';
import 'package:pocket_judge/utils/extensions/context_extensions.dart';

class RuleWidget extends StatelessWidget {
  const RuleWidget({
    super.key,
    required this.model,
    required this.callback,
    this.shouldIndent = true,
    this.skipStandaloneExampleFormatting = false,
    this.searchQuery,
    this.highlightSearchMatches = true,
    this.onCardTap,
  });

  final RuleModel model;
  final Function callback;
  final bool shouldIndent;
  final bool skipStandaloneExampleFormatting;
  final String? searchQuery;
  final bool highlightSearchMatches;
  final ValueChanged<String>? onCardTap;

  String _getParentRule() {
    final fragments = model.number.split('.');
    final parentRuleNumber = fragments
        .take(math.min(2, fragments.length))
        .join('.');

    return parentRuleNumber.endsWith('.')
        ? parentRuleNumber
        : '$parentRuleNumber.';
  }

  double countCharacters(String text, String charToCount) {
    double count = 0;
    for (final c in text.characters) {
      if (c == charToCount) {
        count++;
      }
    }
    return count;
  }

  String _addFormattingLineBreaks(String text) {
    final formattingPattern = RegExp(
      r'[ \t]*(?:\([Ee]xamples?\b|Examples?\b|[Ff]or [Ee]xample\b|See (?:(?:[Rr]ule|CR) )?\d+(?:\.?[\w\d]\.?)+)',
    );
    return text.replaceAllMapped(formattingPattern, (match) {
      final marker = match.group(0)!.trimLeft();
      if (match.start == 0 || text[match.start - 1] == '\n') {
        return marker;
      }
      return '\n$marker';
    });
  }

  List<TextRange> _getFormattedRanges(String text) {
    final matches = RegExp(
      r'\([Ee]xamples?\b|Examples?\b|[Ff]or [Ee]xample\b|See (?:(?:[Rr]ule|CR) )?\d+(?:\.?[\w\d]\.?)+',
    ).allMatches(text).toList();
    return [
      for (var i = 0; i < matches.length; i++)
        TextRange(
          start: matches[i].start,
          end: i + 1 < matches.length
              ? matches[i + 1].start -
                    (text[matches[i + 1].start - 1] == '\n' ? 1 : 0)
              : text.length,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ruleText = model.text.trimRight();
    final isStandaloneExample = RegExp(
      r'^(?:\(?[Ee]xamples?\b|[Ff]or [Ee]xample\b)',
    ).hasMatch(ruleText.trimLeft());
    final shouldFormatExamples =
        !(skipStandaloneExampleFormatting && isStandaloneExample);
    final text = shouldFormatExamples
        ? _addFormattingLineBreaks(ruleText)
        : ruleText;
    final formattedRanges = shouldFormatExamples
        ? _getFormattedRanges(text)
        : <TextRange>[];
    final bodyStyle = context.textTheme.bodyMedium!;
    final exampleStyle = bodyStyle.copyWith(
      color: example,
      fontSize: (bodyStyle.fontSize ?? 14) - 1,
    );
    final query = highlightSearchMatches ? searchQuery?.trim() ?? '' : '';
    final normalizedQuery = query.toLowerCase();

    void addHighlightedFragments(
      List<TextSpan> fragments,
      String fragmentText, {
      TextStyle? style,
      GestureRecognizer? recognizer,
    }) {
      if (query.isEmpty) {
        fragments.add(
          TextSpan(text: fragmentText, style: style, recognizer: recognizer),
        );
        return;
      }

      var position = 0;
      final normalizedText = fragmentText.toLowerCase();
      while (position < fragmentText.length) {
        final matchStart = normalizedText.indexOf(normalizedQuery, position);
        if (matchStart == -1) {
          fragments.add(
            TextSpan(
              text: fragmentText.substring(position),
              style: style,
              recognizer: recognizer,
            ),
          );
          break;
        }

        if (matchStart > position) {
          fragments.add(
            TextSpan(
              text: fragmentText.substring(position, matchStart),
              style: style,
              recognizer: recognizer,
            ),
          );
        }

        final matchEnd = matchStart + query.length;
        fragments.add(
          TextSpan(
            text: fragmentText.substring(matchStart, matchEnd),
            style: (style ?? bodyStyle).copyWith(
              backgroundColor: highlight,
              color: highlit,
            ),
            recognizer: recognizer,
          ),
        );
        position = matchEnd;
      }
    }

    TextRange? getExampleRange(int position) {
      for (final range in formattedRanges) {
        if (range.start <= position && position < range.end) {
          return range;
        }
      }
      return null;
    }

    void addTextFragments(List<TextSpan> fragments, int start, int end) {
      var position = start;
      while (position < end) {
        final range = getExampleRange(position);
        var fragmentEnd = end;
        if (range != null && range.end < fragmentEnd) {
          fragmentEnd = range.end;
        } else if (range == null) {
          for (final candidate in formattedRanges) {
            if (candidate.start > position && candidate.start < fragmentEnd) {
              fragmentEnd = candidate.start;
              break;
            }
          }
        }

        addHighlightedFragments(
          fragments,
          text.substring(position, fragmentEnd),
          style: range == null ? null : exampleStyle,
        );
        position = fragmentEnd;
      }
    }

    final cardTap = onCardTap;
    final RegExp ruleReferenceRegex = RegExp(
      (cardTap == null ? '' : r'\{[^{}]+\}|') +
          r'See (?:[Rr]ule )?(\d+(?:\.?[\w\d]\.?)+).+?(?= for )?|(?<![\w.])(\d{3,}(?:\.\w+)+\.?)(?![\w.])|\[.+?\]',
      multiLine: true,
      dotAll: true,
    );

    final matches = ruleReferenceRegex.allMatches(text);

    List<TextSpan> fragments = [];
    int currentPosition = 0;

    for (final match in matches) {
      if (match.start > 0) {
        addTextFragments(fragments, currentPosition, match.start);
      }

      final text = match.group(0)!;
      final baseStyle = getExampleRange(match.start) == null
          ? bodyStyle
          : exampleStyle;
      if (text.startsWith('{') && cardTap != null) {
        final cardName = text.substring(1, text.length - 1);
        fragments.add(
          TextSpan(
            text: cardName,
            style: baseStyle.copyWith(color: highlight),
            recognizer: TapGestureRecognizer()..onTap = () => cardTap(cardName),
          ),
        );
      } else if (text.startsWith('[')) {
        final isPenalty = penalties.any((p) => text.contains(p));
        final penaltyStyle = baseStyle.copyWith(
          fontWeight: FontWeight.bold,
          color: yellowish,
        );
        addHighlightedFragments(
          fragments,
          text,
          style: isPenalty ? penaltyStyle : baseStyle,
        );
      } else {
        var ruleNumber = (match.group(1) ?? match.group(2)!).split(' ')[0];
        if (!ruleNumber.endsWith('.')) {
          ruleNumber += '.';
        }

        addHighlightedFragments(
          fragments,
          text,
          style: baseStyle.copyWith(color: context.colorScheme.secondary),
          recognizer: TapGestureRecognizer()
            ..onTap = () => callback(model.number, ruleNumber),
        );
      }

      currentPosition = match.end;
    }
    addTextFragments(fragments, currentPosition, text.length);

    final double leftPadding = shouldIndent
        ? math.max(20 * (countCharacters(model.number, '.') - 1), 0)
        : 0;
    final numberFragments = <TextSpan>[];
    addHighlightedFragments(
      numberFragments,
      '${model.number} ',
      style: const TextStyle(fontWeight: FontWeight.bold),
    );
    final richText = RichText(
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(
        style: bodyStyle,
        children: [...numberFragments, ...fragments],
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(leftPadding, 0, 0, 12),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => callback(model.number, _getParentRule()),
            onLongPress: () {
              Clipboard.setData(
                ClipboardData(text: richText.text.toPlainText()),
              );
              HapticFeedback.vibrate();
            },
            child: Row(children: [Flexible(child: richText)]),
          ),
        ],
      ),
    );
  }
}
