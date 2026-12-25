import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:localstorage/localstorage.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/core_rules/core_rules_view.dart';
import 'package:pocket_judge/preferences_state.dart';
import 'package:pocket_judge/utils/formatting.dart';
import 'package:pocket_judge/widgets/backer.dart';
import 'package:pocket_judge/widgets/expansible_header.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/extensions/context_extensions.dart';
import 'erratum.dart';

class ErratumWidget extends StatefulWidget {
  const ErratumWidget({
    super.key,
    required this.model,
    required this.expansibleController,
  });

  final ErratumModel model;
  final ExpansibleController expansibleController;

  @override
  State<ErratumWidget> createState() => _ErratumWidgetState();
}

class _ErratumWidgetState extends State<ErratumWidget> {
  late final ExpansibleController _expansibleController;

  static final _coreRuleReference = RegExp(r'\bCR\s+(\d+(?:\.[a-zA-Z\d]+)*)');

  @override
  initState() {
    _expansibleController = widget.expansibleController;
    super.initState();
  }

  bool _coreRulesFormattingEnabled(BuildContext context) {
    try {
      return Provider.of<PreferencesState>(
        context,
        listen: false,
      ).isCoreRulesFormattingEnabled;
    } catch (_) {
      return true;
    }
  }

  Widget? _buildBadge(BuildContext context) {
    if (widget.model.faqs?.isNotEmpty != true) return null;

    final iconSize = context.textTheme.bodyMedium!.fontSize ?? 14;
    if (widget.model.isOfficial) {
      return Backer(
        text: 'OFFICIAL',
        color: Colors.white,
        backgroundColor: const Color(0xffeb0029),
        leading: SvgPicture.asset(
          'lib/assets/img/fist.svg',
          height: iconSize,
          width: iconSize,
          colorMapper: const _FistColorMapper(),
          excludeFromSemantics: true,
        ),
      );
    }
    if (widget.model.isRiftboundFaq) {
      return Backer(
        text: 'UNOFFICIAL',
        color: Colors.white,
        backgroundColor: const Color(0xfff07d00),
        leading: Image.asset(
          'lib/assets/img/riftboundfaq.png',
          height: iconSize,
          width: iconSize,
          excludeFromSemantics: true,
        ),
      );
    }
    return null;
  }

  List<InlineSpan> _formatFaqText(
    BuildContext context,
    String text, {
    TextStyle? baseStyle,
  }) {
    final spans = <InlineSpan>[];
    final boldPattern = RegExp(r'\*\*([^*]+)\*\*');
    var currentPosition = 0;

    for (final match in boldPattern.allMatches(text)) {
      if (match.start > currentPosition) {
        spans.addAll(
          _formatFaqPlainText(
            context,
            text.substring(currentPosition, match.start),
            baseStyle: baseStyle,
          ),
        );
      }

      spans.addAll(
        _formatFaqPlainText(
          context,
          match.group(1)!,
          baseStyle: (baseStyle ?? context.textTheme.bodyMedium!).copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      currentPosition = match.end;
    }

    if (currentPosition < text.length) {
      spans.addAll(
        _formatFaqPlainText(
          context,
          text.substring(currentPosition),
          baseStyle: baseStyle,
        ),
      );
    }
    return spans;
  }

  List<InlineSpan> _formatFaqPlainText(
    BuildContext context,
    String text, {
    TextStyle? baseStyle,
  }) {
    final spans = <InlineSpan>[];
    final linkCoreRules = widget.model.isRiftboundFaq;
    final useRiftboundIcons = _coreRulesFormattingEnabled(context);
    var currentPosition = 0;

    List<InlineSpan> applyBaseStyle(List<InlineSpan> formatted) {
      if (baseStyle == null) return formatted;
      return formatted
          .map(
            (span) => span is TextSpan
                ? TextSpan(
                    text: span.text,
                    style: baseStyle.merge(span.style),
                    children: span.children,
                  )
                : span,
          )
          .cast<InlineSpan>()
          .toList();
    }

    for (final match in _coreRuleReference.allMatches(text)) {
      if (match.start > currentPosition) {
        spans.addAll(
          applyBaseStyle(
            formatCardText(
              text.substring(currentPosition, match.start),
              context,
              useRiftboundIcons: useRiftboundIcons,
            ),
          ),
        );
      }

      final reference = text.substring(match.start, match.end);
      final ruleNumber = match.group(1)!;
      final destination = ruleNumber.endsWith('.')
          ? ruleNumber
          : '$ruleNumber.';

      if (linkCoreRules) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Transform.translate(
              offset: const Offset(0, -4),
              child: GestureDetector(
                onTap: () {
                  localStorage.setItem('RuleToJumpTo', destination);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CoreRulesView(title: 'Core Rules'),
                    ),
                  );
                },
                child: Text(
                  reference,
                  style: (baseStyle ?? context.textTheme.bodyMedium!).copyWith(
                    color: context.colorScheme.secondary,
                    fontSize:
                        ((baseStyle ?? context.textTheme.bodyMedium!)
                                .fontSize ??
                            14) *
                        0.75,
                  ),
                ),
              ),
            ),
          ),
        );
      } else {
        spans.addAll(
          applyBaseStyle(
            formatCardText(
              reference,
              context,
              useRiftboundIcons: useRiftboundIcons,
            ),
          ),
        );
      }
      currentPosition = match.end;
    }

    if (currentPosition < text.length) {
      spans.addAll(
        applyBaseStyle(
          formatCardText(
            text.substring(currentPosition),
            context,
            useRiftboundIcons: useRiftboundIcons,
          ),
        ),
      );
    }
    return spans;
  }

  Widget _buildFaqRichText(BuildContext context, String text) {
    return Text.rich(
      TextSpan(
        style: context.textTheme.bodyMedium,
        children: _formatFaqText(context, text),
      ),
      textScaler: MediaQuery.textScalerOf(context),
    );
  }

  Widget _buildFaqAnswer(BuildContext context, String answer) {
    final widgets = <Widget>[];
    final lines = answer.split('\n');
    var normalLines = <String>[];
    var quoteLines = <String>[];

    void flushNormal() {
      if (normalLines.isEmpty) return;
      final text = normalLines.join('\n').trim();
      if (text.isNotEmpty) {
        widgets.add(
          Padding(
            padding: EdgeInsetsGeometry.only(bottom: 12),
            child: _buildFaqRichText(context, text),
          ),
        );
      }
      normalLines = [];
    }

    void flushQuote() {
      if (quoteLines.isEmpty) return;

      final content = quoteLines
          .map(
            (line) => line.trim().startsWith('>')
                ? line.trim().substring(1).trimLeft()
                : line.trim(),
          )
          .toList();
      final headerMatch = content.isNotEmpty
          ? RegExp(r'^\*\*(.+)\*\*$').firstMatch(content.first)
          : null;
      final bodyStyle = context.textTheme.bodyMedium!.copyWith(
        color: example,
        fontSize: (context.textTheme.bodyMedium!.fontSize ?? 14) - 1,
      );

      widgets.add(
        Padding(
          padding: EdgeInsetsGeometry.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (headerMatch != null)
                Text(
                  headerMatch.group(1)!,
                  style: bodyStyle.copyWith(fontWeight: FontWeight.bold),
                ),
              if (content.length > 1)
                Text.rich(
                  TextSpan(
                    style: bodyStyle,
                    children: _formatFaqText(
                      context,
                      content
                          .sublist(headerMatch == null ? 0 : 1)
                          .where((line) => line.isNotEmpty)
                          .join('\n'),
                      baseStyle: bodyStyle,
                    ),
                  ),
                  textScaler: MediaQuery.textScalerOf(context),
                ),
            ],
          ),
        ),
      );
      quoteLines = [];
    }

    for (final line in lines) {
      if (line.trimLeft().startsWith('>')) {
        flushNormal();
        quoteLines.add(line);
      } else {
        flushQuote();
        normalLines.add(line);
      }
    }
    flushNormal();
    flushQuote();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widgets,
    );
  }

  Widget _buildFaqQuestion(BuildContext context, String question) {
    final questionStyle = context.textTheme.bodyMedium!.copyWith(
      fontWeight: FontWeight.bold,
    );
    final hasKeyword = RegExp(getAbilitiesRegExp()).hasMatch(question);
    final hasCoreRuleReference =
        widget.model.isRiftboundFaq && _coreRuleReference.hasMatch(question);
    final hasMarkdownBold = RegExp(r'\*\*[^*]+\*\*').hasMatch(question);

    if (!hasKeyword && !hasCoreRuleReference && !hasMarkdownBold) {
      return Text(question, style: questionStyle);
    }

    return Text.rich(
      TextSpan(
        style: questionStyle,
        children: _formatFaqText(context, question, baseStyle: questionStyle),
      ),
      textScaler: MediaQuery.textScalerOf(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Expansible(
      headerBuilder: (context, animation) => ExpansibleHeader(
        title: widget.model.name,
        context: context,
        animation: animation,
        expansibleController: _expansibleController,
        badge: _buildBadge(context),
      ),
      bodyBuilder: (context, animation) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.model.newText != null) ...[
              Container(
                padding: EdgeInsetsGeometry.fromLTRB(5, 12, 5, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  children: [
                    Text('NEW TEXT', style: context.textTheme.titleMedium),
                    Text(
                      widget.model.newText!,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Center(
                child: FaIcon(
                  FontAwesomeIcons.chevronUp,
                  color: context.colorScheme.secondary,
                ),
              ),
              Container(
                padding: EdgeInsetsGeometry.fromLTRB(5, 12, 5, 12),
                decoration: BoxDecoration(
                  color: context.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  children: [
                    Text('OLD TEXT', style: context.textTheme.titleMedium),
                    Text(
                      widget.model.oldText!,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (widget.model.faqs?.isNotEmpty ?? false)
                const Divider(
                  height: 25,
                  thickness: 3,
                  indent: 25,
                  endIndent: 25,
                  color: Colors.white,
                ),
            ],
            if (widget.model.faqs?.isNotEmpty ?? false)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.model.isRiftboundFaq)
                    Container(
                      decoration: BoxDecoration(
                        color: context.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Padding(
                        padding: EdgeInsetsGeometry.fromLTRB(12, 5, 12, 5),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            const Flexible(
                              child: FaIcon(
                                FontAwesomeIcons.triangleExclamation,
                              ),
                            ),
                            Flexible(
                              flex: 10,
                              child: RichText(
                                textAlign: TextAlign.center,
                                textScaler: MediaQuery.textScalerOf(context),
                                text: TextSpan(
                                  style: context.textTheme.bodyMedium,
                                  children: [
                                    const TextSpan(
                                      text:
                                          'Heads up! This FAQ was sourced from RiftboundFAQ.com. ',
                                    ),
                                    TextSpan(
                                      text: 'Find the original FAQ here',
                                      style: context.textTheme.bodyMedium!
                                          .copyWith(
                                            color:
                                                context.colorScheme.secondary,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () {
                                          final sourceUrl =
                                              widget.model.sourceUrl;
                                          if (sourceUrl != null) {
                                            launchUrl(Uri.parse(sourceUrl));
                                          }
                                        },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Flexible(
                              child: FaIcon(
                                FontAwesomeIcons.triangleExclamation,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (widget.model.set != 'VEN')
                    Container(
                      decoration: BoxDecoration(
                        color: context.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Padding(
                        padding: EdgeInsetsGeometry.fromLTRB(12, 5, 12, 5),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Flexible(
                              child: FaIcon(
                                FontAwesomeIcons.triangleExclamation,
                              ),
                            ),
                            Flexible(
                              flex: 10,
                              child: Text(
                                'Heads up! This FAQ is not from the most recent set. Information may be outdated.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Flexible(
                              child: FaIcon(
                                FontAwesomeIcons.triangleExclamation,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  for (final faq in widget.model.faqs!) ...[
                    if (faq.question?.isNotEmpty ?? false)
                      _buildFaqQuestion(context, faq.question!),
                    _buildFaqAnswer(context, faq.answer!),
                  ],
                ],
              ),
          ],
        );
      },
      controller: _expansibleController,
      expansibleBuilder: (context, header, body, animation) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [header, body],
      ),
    );
  }
}

class _FistColorMapper extends ColorMapper {
  const _FistColorMapper();

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    // The SVG's nearly white background should be transparent on the backer.
    return color == const Color(0xfffefefe) ? Colors.transparent : color;
  }
}
