import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/core_rules/rule.dart';
import 'package:pocket_judge/utils/extensions/context_extensions.dart';
import 'package:pocket_judge/utils/formatting.dart';

class _BackerOverlap extends SingleChildRenderObjectWidget {
  const _BackerOverlap({required this.overlap, required super.child});

  final double overlap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBackerOverlap(overlap);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderBackerOverlap renderObject,
  ) {
    renderObject.overlap = overlap;
  }
}

class _RenderBackerOverlap extends RenderProxyBox {
  _RenderBackerOverlap(this._overlap);

  double _overlap;

  set overlap(double value) {
    if (_overlap == value) return;
    _overlap = value;
    markNeedsLayout();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final childSize = child?.getDryLayout(constraints) ?? constraints.smallest;
    return constraints.constrain(
      Size(math.max(0, childSize.width - _overlap), childSize.height),
    );
  }

  @override
  void performLayout() {
    if (child == null) {
      size = constraints.smallest;
      return;
    }

    child!.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(
      Size(math.max(0, child!.size.width - _overlap), child!.size.height),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child != null) {
      context.paintChild(child!, offset - Offset(_overlap, 0));
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return child?.hitTest(result, position: position + Offset(_overlap, 0)) ??
        false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translate(-_overlap);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      math.max(0, super.computeMinIntrinsicWidth(height) - _overlap);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      math.max(0, super.computeMaxIntrinsicWidth(height) - _overlap);
}

class RuleWidget extends StatefulWidget {
  const RuleWidget({
    super.key,
    required this.model,
    required this.callback,
    this.shouldIndent = true,
    this.skipStandaloneExampleFormatting = false,
    this.searchQuery,
    this.highlightSearchMatches = true,
    this.highlightAnimationKey,
    this.animateHighlight = true,
    this.onCardTap,
    this.useRiftboundIcons = false,
  });

  final RuleModel model;
  final Function callback;
  final bool shouldIndent;
  final bool skipStandaloneExampleFormatting;
  final String? searchQuery;
  final bool highlightSearchMatches;
  final int? highlightAnimationKey;
  final bool animateHighlight;
  final ValueChanged<String>? onCardTap;
  final bool useRiftboundIcons;

  @override
  State<RuleWidget> createState() => _RuleWidgetState();
}

class _RuleWidgetState extends State<RuleWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _highlightAnimationController;

  @override
  void initState() {
    super.initState();
    _highlightAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..addListener(_handleHighlightAnimation);
    if (widget.highlightAnimationKey != null && widget.animateHighlight) {
      _highlightAnimationController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant RuleWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightAnimationKey != oldWidget.highlightAnimationKey ||
        widget.animateHighlight != oldWidget.animateHighlight) {
      if (widget.highlightAnimationKey == null || !widget.animateHighlight) {
        _highlightAnimationController.stop();
      } else {
        _highlightAnimationController.forward(from: 0);
      }
    }
  }

  void _handleHighlightAnimation() {
    if (mounted && widget.highlightAnimationKey != null) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _highlightAnimationController.dispose();
    super.dispose();
  }

  static const _riftboundIconGlyphs = {
    '[M]': 'M',
    '[Might]': 'M',
    '[E]': 'T',
    '[R]': 'f',
    '[G]': 'c',
    '[B]': 'm',
    '[P]': 'C',
    '[Y]': 'o',
    '[O]': 'p',
  };

  String? _getRiftboundIconGlyph(String token) {
    final symbol = _riftboundIconGlyphs[token];
    if (symbol != null) {
      return symbol;
    }

    return RegExp(r'^\[\d+\]$').hasMatch(token)
        ? token.substring(1, token.length - 1)
        : null;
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
    final model = widget.model;
    final callback = widget.callback;
    final shouldIndent = widget.shouldIndent;
    final skipStandaloneExampleFormatting =
        widget.skipStandaloneExampleFormatting;
    final searchQuery = widget.searchQuery;
    final highlightSearchMatches = widget.highlightSearchMatches;
    final highlightAnimationKey = widget.highlightAnimationKey;
    final onCardTap = widget.onCardTap;
    final useRiftboundIcons = widget.useRiftboundIcons;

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

    Tooltip buildOriginalTextTooltip(String original, Widget child) {
      return Tooltip(
        message: original,
        decoration: const BoxDecoration(
          color: Color(0xff1f3042),
          borderRadius: BorderRadius.all(Radius.circular(4)),
        ),
        textStyle: context.textTheme.bodySmall!.copyWith(color: accentOrange),
        preferBelow: false,
        triggerMode: TooltipTriggerMode.longPress,
        child: child,
      );
    }

    void addHighlightedFragments(
      List<InlineSpan> fragments,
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
        final matchedStyle = style ?? bodyStyle;
        final fadeProgress = highlightAnimationKey == null
            ? 0.0
            : widget.animateHighlight
            ? _highlightAnimationController.value
            : 1.0;
        fragments.add(
          TextSpan(
            text: fragmentText.substring(matchStart, matchEnd),
            style: matchedStyle.copyWith(
              backgroundColor: highlight.withValues(alpha: 1 - fadeProgress),
              color: Color.lerp(
                highlit,
                matchedStyle.color ?? context.colorScheme.primary,
                fadeProgress,
              ),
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

    void addTextFragments(List<InlineSpan> fragments, int start, int end) {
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
    final backerKeywordPattern = getAbilityKeywords()
        .map(RegExp.escape)
        .join('|');
    final backerTokenPattern =
        r'\[(?:' + backerKeywordPattern + r')(?: \d+)?\]';
    final chainedBackerPattern = useRiftboundIcons
        ? '$backerTokenPattern(?:\\[>\\])?\\[>>\\]$backerTokenPattern(?:\\[>\\])?'
        : '';
    final RegExp ruleReferenceRegex = RegExp(
      (cardTap == null ? '' : r'\{[^{}]+\}|') +
          r'See (?:[Rr]ule )?(\d+(?:\.?[\w\d]\.?)+).+?(?= for )?|(?<![\w.])(\d{3,}(?:\.\w+)+\.?)(?![\w.])|' +
          (chainedBackerPattern.isEmpty ? '' : '$chainedBackerPattern|') +
          r'\[(?:' +
          backerKeywordPattern +
          r')(?: \d+)?\](?:\[>\])?|\[.+?\]',
      multiLine: true,
      dotAll: true,
    );

    final matches = ruleReferenceRegex.allMatches(text);

    final List<InlineSpan> fragments = [];
    int currentPosition = 0;

    for (final match in matches) {
      if (match.start > 0) {
        addTextFragments(fragments, currentPosition, match.start);
      }

      final text = match.group(0)!;
      final baseStyle = getExampleRange(match.start) == null
          ? bodyStyle
          : exampleStyle;
      WidgetSpan buildAbilityBacker(
        String original, {
        bool forceArrow = false,
        bool overlapNext = false,
      }) {
        final displayToken = forceArrow && !original.endsWith('[>]')
            ? '$original[>]'
            : original;
        final backer =
            formatCardText(
                  displayToken,
                  context,
                  keywordFontSize: backerSize,
                ).single
                as WidgetSpan;
        return WidgetSpan(
          alignment: backer.alignment,
          baseline: backer.baseline,
          style: baseStyle,
          child: buildOriginalTextTooltip(
            original,
            overlapNext
                ? _BackerOverlap(overlap: 5, child: backer.child)
                : backer.child,
          ),
        );
      }

      if (text.startsWith('{') && cardTap != null) {
        final cardName = text.substring(1, text.length - 1);
        addHighlightedFragments(
          fragments,
          cardName,
          style: baseStyle.copyWith(color: highlight),
          recognizer: TapGestureRecognizer()..onTap = () => cardTap(cardName),
        );
      } else if (text.contains('[>>]')) {
        final backers = text.split('[>>]');
        fragments
          ..add(buildAbilityBacker(backers[0], forceArrow: true))
          ..add(
            buildAbilityBacker(backers[1], forceArrow: true, overlapNext: true),
          );
      } else if (text.startsWith('[')) {
        final backerToken = RegExp(r'^\[[^\]]+\]\[>\]$').hasMatch(text)
            ? text.substring(0, text.length - 3)
            : text;
        final backerKeyword = backerToken
            .substring(1, backerToken.length - 1)
            .split(RegExp(r' \d+$'))
            .first;
        final isBackerKeyword = isAbilityKeyword(backerKeyword);
        if (useRiftboundIcons && isBackerKeyword) {
          fragments.add(buildAbilityBacker(text));
        } else {
          final runeAsset = useRiftboundIcons
              ? switch (text) {
                  '[A]' => 'rune_any.svg',
                  '[C]' => 'rune_white.svg',
                  _ => null,
                }
              : null;
          final iconGlyph = useRiftboundIcons
              ? _getRiftboundIconGlyph(text)
              : null;
          if (iconGlyph != null || runeAsset != null) {
            final isSearchMatch =
                query.isNotEmpty &&
                text.toLowerCase().contains(normalizedQuery);
            final iconStyle = baseStyle.copyWith(
              fontFamily: riftboundIcons,
              backgroundColor: isSearchMatch ? highlight : null,
              color: isSearchMatch ? highlit : baseStyle.color,
            );
            final iconSize = MediaQuery.textScalerOf(
              context,
            ).scale(iconStyle.fontSize ?? 14);
            final Widget symbol = runeAsset != null
                ? SvgPicture.asset(
                    'lib/assets/img/$runeAsset',
                    height: iconSize,
                    width: iconSize,
                  )
                : Text(iconGlyph!, style: iconStyle);
            final tooltipChild = isSearchMatch && runeAsset != null
                ? ColoredBox(color: highlight, child: symbol)
                : symbol;
            final verticalOffset = runeAsset != null ? 3.0 : -1.0;
            fragments.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                style: baseStyle,
                child: buildOriginalTextTooltip(
                  text,
                  Transform.translate(
                    offset: Offset(0, verticalOffset),
                    child: tooltipChild,
                  ),
                ),
              ),
            );
          } else {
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
          }
        }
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

    final ruleContent = Padding(
      padding: EdgeInsets.fromLTRB(leftPadding, 0, 0, 12),
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => callback(model.number, model.number),
            onLongPress: () {
              Clipboard.setData(
                ClipboardData(text: '${model.number} ${model.text}'),
              );
              HapticFeedback.vibrate();
            },
            child: Row(children: [Flexible(child: richText)]),
          ),
        ],
      ),
    );
    return ruleContent;
  }
}
