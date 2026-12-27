import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/core_rules/core_rules_viewmodel.dart';
import 'package:pocket_judge/core_rules/rule.dart';
import 'package:pocket_judge/widgets/rule.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'builds the Core Rules index from the requested rule sections',
    () async {
      final viewModel = CoreRulesViewModel();

      await viewModel.load();

      expect(viewModel.indexMap.map((entry) => entry.number), [
        '000.',
        '001.',
        '050.',
        '100.',
        '101.',
        '104.',
        '119.',
        '125.',
        '140.',
        '147.',
        '153.',
        '160.',
        '169.',
        '173.',
        '177.',
        '179.',
        '188.',
        '193.',
        '197.',
        '201.',
        '300.',
        '301.',
        '318.',
        '325.',
        '349.',
        '360.',
        '408.',
        '447.',
        '461.',
        '465.',
        '469.',
        '475.',
        '483.',
        '649.',
        '700.',
        '701.',
        '706.',
        '712.',
        '716.',
        '720.',
        '726.',
        '728.',
        '734.',
        '739.',
        '741.',
        '750.',
        '756.',
        '759.',
        '764.',
        '800.',
      ]);
      expect(viewModel.indexMap[1].parentNumber, '000.');
      expect(viewModel.indexMap[2].parentNumber, '000.');
      expect(
        viewModel.indexMap
            .singleWhere((entry) => entry.number == '100.')
            .parentNumber,
        isNull,
      );
      expect(
        viewModel.indexMap
            .singleWhere((entry) => entry.number == '101.')
            .parentNumber,
        '100.',
      );
      expect(
        viewModel.indexMap
            .singleWhere((entry) => entry.number == '201.')
            .parentNumber,
        '100.',
      );
      expect(
        viewModel.indexMap
            .singleWhere((entry) => entry.number == '649.')
            .parentNumber,
        '300.',
      );
      expect(
        viewModel.indexMap
            .singleWhere((entry) => entry.number == '800.')
            .parentNumber,
        '700.',
      );
      expect(
        viewModel.indexMap.singleWhere((entry) => entry.number == '759.').text,
        'Naming Cards, Types, and Tags',
      );
      for (final entry in viewModel.indexMap) {
        expect(viewModel.rules[entry.lookup].number, entry.number);
      }

      viewModel.dispose();
    },
  );

  testWidgets('does not add a trailing blank line to rules', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: 'Rule text\n'),
            callback: (_, _) {},
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    expect(richText.text.toPlainText(), '123. Rule text');
  });

  testWidgets('tapping a rule navigates to the selected rule', (tester) async {
    final destinations = <(String, String)>[];
    for (final (number, query) in [
      ('811.c.2.', '811.c.2'),
      ('703.4.c.5.', 'penalty'),
      ('811.', ''),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RuleWidget(
              model: RuleModel(number: number, text: 'Selected penalty rule'),
              searchQuery: query,
              callback: (String from, String to) {
                destinations.add((from, to));
              },
            ),
          ),
        ),
      );
      await tester.tap(find.byType(RichText));
      await tester.pump();
    }

    expect(destinations, [
      ('811.c.2.', '811.c.2.'),
      ('703.4.c.5.', '703.4.c.5.'),
      ('811.', '811.'),
    ]);
  });

  testWidgets('highlights case-insensitive search matches', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: 'Rule text with another RULE.',
            ),
            callback: (_, _) {},
            searchQuery: 'rule',
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final highlightedSpans = (richText.text as TextSpan).children!
        .whereType<TextSpan>()
        .where((span) => span.text?.toLowerCase() == 'rule')
        .toList();

    expect(highlightedSpans, hasLength(2));
    for (final span in highlightedSpans) {
      expect(span.style?.backgroundColor, highlight);
      expect(span.style?.color, highlit);
    }
  });

  testWidgets('fades only matching words over 2100 milliseconds', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: 'Selected rule'),
            callback: (_, _) {},
            searchQuery: 'rule',
            highlightSearchMatches: true,
            highlightAnimationKey: 1,
          ),
        ),
      ),
    );

    TextSpan matchingSpan() {
      final richText = tester.widget<RichText>(find.byType(RichText));
      return (richText.text as TextSpan).children!
          .whereType<TextSpan>()
          .singleWhere((span) => span.text == 'rule');
    }

    final initialMatch = matchingSpan();
    expect(initialMatch.style?.backgroundColor?.a, greaterThan(0));
    final nonmatchingSpan =
        (tester.widget<RichText>(find.byType(RichText)).text as TextSpan)
            .children!
            .whereType<TextSpan>()
            .singleWhere((span) => span.text == 'Selected ');
    expect(nonmatchingSpan.style?.backgroundColor, isNull);

    await tester.pump(const Duration(milliseconds: 1050));
    final halfwayColor = matchingSpan().style!.backgroundColor!;
    expect(halfwayColor.a, lessThan(initialMatch.style!.backgroundColor!.a));
    expect(halfwayColor.a, greaterThan(0));

    await tester.pump(const Duration(milliseconds: 1050));
    expect(matchingSpan().style!.backgroundColor!.a, 0);
  });

  testWidgets('disabling animation removes selected rule highlights', (
    tester,
  ) async {
    Future<void> pumpRule(bool animate, int? animationKey) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RuleWidget(
              model: const RuleModel(number: '123.', text: 'Selected rule'),
              callback: (_, _) {},
              searchQuery: 'rule',
              highlightAnimationKey: animationKey,
              animateHighlight: animate,
            ),
          ),
        ),
      );
    }

    TextSpan matchingSpan() {
      final richText = tester.widget<RichText>(find.byType(RichText));
      return (richText.text as TextSpan).children!
          .whereType<TextSpan>()
          .singleWhere((span) => span.text == 'rule');
    }

    await pumpRule(false, null);
    expect(matchingSpan().style!.backgroundColor, highlight);
    expect(matchingSpan().style!.color, highlit);
    await pumpRule(false, 1);
    expect(matchingSpan().style!.backgroundColor!.a, 0);
    final selectedColor = matchingSpan().style!.color;
    expect(selectedColor, isNot(highlit));
    await tester.pump(const Duration(seconds: 3));
    expect(matchingSpan().style!.backgroundColor!.a, 0);
    expect(matchingSpan().style!.color, selectedColor);
    await pumpRule(true, 2);
    await tester.pump(const Duration(milliseconds: 1050));
    expect(matchingSpan().style!.backgroundColor!.a, lessThan(1));
    await pumpRule(false, 2);
    expect(matchingSpan().style!.backgroundColor!.a, 0);
    expect(matchingSpan().style!.color, selectedColor);
    await pumpRule(true, 2);
    await tester.pump(const Duration(milliseconds: 2100));
    expect(matchingSpan().style!.backgroundColor!.a, 0);
  });

  testWidgets('colors and links card names in curly braces', (
    WidgetTester tester,
  ) async {
    String? linkedCard;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: 'Play {Defiant Dance} now.',
            ),
            callback: (_, _) {},
            onCardTap: (cardName) => linkedCard = cardName,
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final cardSpan = (richText.text as TextSpan).children!
        .whereType<TextSpan>()
        .singleWhere((span) => span.text == 'Defiant Dance');

    expect(richText.text.toPlainText(), '123. Play Defiant Dance now.');
    expect(cardSpan.style?.color, highlight);
    expect(cardSpan.style?.backgroundColor, isNull);
    expect(cardSpan.recognizer, isA<TapGestureRecognizer>());

    (cardSpan.recognizer! as TapGestureRecognizer).onTap!();
    expect(linkedCard, 'Defiant Dance');
  });

  testWidgets('links a card subtitle together with its name', (
    WidgetTester tester,
  ) async {
    String? linkedCard;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: 'Play {Warwick, Hunter} now.',
            ),
            callback: (_, _) {},
            onCardTap: (cardName) => linkedCard = cardName,
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final cardSpan = (richText.text as TextSpan).children!
        .whereType<TextSpan>()
        .singleWhere((span) => span.text == 'Warwick, Hunter');

    expect(richText.text.toPlainText(), '123. Play Warwick, Hunter now.');
    expect(cardSpan.style?.color, highlight);
    expect(cardSpan.style?.backgroundColor, isNull);
    expect(cardSpan.recognizer, isA<TapGestureRecognizer>());

    (cardSpan.recognizer! as TapGestureRecognizer).onTap!();
    expect(linkedCard, 'Warwick, Hunter');
  });

  testWidgets('highlights search matches in card links without breaking taps', (
    WidgetTester tester,
  ) async {
    String? linkedCard;

    Future<void> pumpRule(String query, {bool highlightMatches = true}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RuleWidget(
              model: const RuleModel(
                number: '123.',
                text: 'Play {Defiant Dance} now.',
              ),
              callback: (_, _) {},
              onCardTap: (cardName) => linkedCard = cardName,
              searchQuery: query,
              highlightSearchMatches: highlightMatches,
            ),
          ),
        ),
      );
    }

    await pumpRule('AN');
    var richText = tester.widget<RichText>(find.byType(RichText));
    var spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    var linkSpans = spans.where((span) => span.recognizer != null).toList();
    expect(richText.text.toPlainText(), '123. Play Defiant Dance now.');
    expect(linkSpans.map((span) => span.text), [
      'Defi',
      'an',
      't D',
      'an',
      'ce',
    ]);
    for (final span in linkSpans) {
      expect(span.style?.backgroundColor, span.text == 'an' ? highlight : null);
      expect(span.style?.color, span.text == 'an' ? highlit : highlight);
      (span.recognizer! as TapGestureRecognizer).onTap!();
      expect(linkedCard, 'Defiant Dance');
      linkedCard = null;
    }

    await pumpRule('defiant dance');
    richText = tester.widget<RichText>(find.byType(RichText));
    spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    final fullMatch = spans.singleWhere((span) => span.text == 'Defiant Dance');
    expect(fullMatch.style?.backgroundColor, highlight);
    expect(fullMatch.style?.color, highlit);

    await pumpRule('an', highlightMatches: false);
    richText = tester.widget<RichText>(find.byType(RichText));
    spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    linkSpans = spans.where((span) => span.recognizer != null).toList();
    expect(linkSpans, hasLength(1));
    expect(linkSpans.single.text, 'Defiant Dance');
    expect(linkSpans.single.style?.color, highlight);
    expect(linkSpans.single.style?.backgroundColor, isNull);
  });

  testWidgets('preserves curly-braced text without a card-link callback', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: 'Play {Defiant Dance} now.',
            ),
            callback: (_, _) {},
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    expect(richText.text.toPlainText(), '123. Play {Defiant Dance} now.');
  });

  testWidgets('can disable search match highlighting', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: 'Rule text.'),
            callback: (_, _) {},
            searchQuery: 'rule',
            highlightSearchMatches: false,
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    expect(
      spans.any((span) => span.style?.backgroundColor == highlight),
      isFalse,
    );
  });

  testWidgets('renders Core Rules shorthand with Riftbound Icons', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: '[1][2][10][A][C][E][M][Might][R][G][B][P][Y][O][r][m]',
            ),
            callback: (_, _) {},
            useRiftboundIcons: true,
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText).first);
    final symbolSpans = (richText.text as TextSpan).children!
        .whereType<WidgetSpan>()
        .toList();
    final symbolTooltips = symbolSpans
        .map((span) => span.child as Tooltip)
        .toList();

    expect(
      richText.text.toPlainText(),
      '123. ${List.filled(14, '\uFFFC').join()}[r][m]',
    );
    expect(symbolTooltips.map((tooltip) => tooltip.message).toList(), [
      '[1]',
      '[2]',
      '[10]',
      '[A]',
      '[C]',
      '[E]',
      '[M]',
      '[Might]',
      '[R]',
      '[G]',
      '[B]',
      '[P]',
      '[Y]',
      '[O]',
    ]);
    expect(
      symbolTooltips
          .where(
            (tooltip) => tooltip.message != '[A]' && tooltip.message != '[C]',
          )
          .map((tooltip) => ((tooltip.child as Transform).child as Text).data)
          .toList(),
      ['1', '2', '10', 'T', 'M', 'M', 'f', 'c', 'm', 'C', 'o', 'p'],
    );
    expect(
      symbolTooltips
          .where(
            (tooltip) => tooltip.message != '[A]' && tooltip.message != '[C]',
          )
          .every(
            (tooltip) =>
                ((tooltip.child as Transform).child as Text)
                    .style
                    ?.fontFamily ==
                riftboundIcons,
          ),
      isTrue,
    );
    for (final index in [3, 4]) {
      final runeTranslation = symbolTooltips[index].child as Transform;
      expect(runeTranslation.transform.storage[13], 3);
      expect(runeTranslation.child, isA<SvgPicture>());
    }
    for (final tooltip in symbolTooltips) {
      if (tooltip.message == '[A]' || tooltip.message == '[C]') {
        continue;
      }
      final iconTranslation = tooltip.child as Transform;
      expect(iconTranslation.transform.storage[13], -1);
    }
    expect(
      symbolTooltips.every((tooltip) => tooltip.preferBelow == false),
      isTrue,
    );
    expect(
      symbolTooltips.every(
        (tooltip) =>
            (tooltip.decoration as BoxDecoration).color ==
                const Color(0xff1f3042) &&
            tooltip.textStyle?.color == accentOrange,
      ),
      isTrue,
    );
    expect(
      symbolTooltips.every(
        (tooltip) => tooltip.triggerMode == TooltipTriggerMode.longPress,
      ),
      isTrue,
    );

    await tester.longPress(find.text('C'));
    await tester.pumpAndSettle();
    expect(find.text('[P]'), findsOneWidget);
  });

  testWidgets('sizes rune SVGs with the surrounding text', (
    WidgetTester tester,
  ) async {
    Widget buildRule(double scale) {
      return MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: RuleWidget(
                model: const RuleModel(number: '123.', text: '[A][C]'),
                callback: (_, _) {},
                useRiftboundIcons: true,
              ),
            ),
          ),
        ),
      );
    }

    for (final scale in [1.0, 1.5, 2.0]) {
      await tester.pumpWidget(buildRule(scale));
      final richText = tester.widget<RichText>(find.byType(RichText).first);
      final context = tester.element(find.byType(RichText).first);
      final fontSize = Theme.of(context).textTheme.bodyMedium!.fontSize ?? 14;
      final expectedSize = richText.textScaler.scale(fontSize);

      for (final icon in find.byType(SvgPicture).evaluate()) {
        expect(tester.getSize(find.byWidget(icon.widget)).height, expectedSize);
        expect(tester.getSize(find.byWidget(icon.widget)).width, expectedSize);
      }
    }
  });

  testWidgets('copies original rule text when long-pressed', (
    WidgetTester tester,
  ) async {
    final copiedTexts = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedTexts.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
        }
        return null;
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '456.',
              text: 'Uses [A], [R], [Y], [O], and {Linked Card}.\n',
            ),
            callback: (_, _) {},
            useRiftboundIcons: true,
            onCardTap: (_) {},
          ),
        ),
      ),
    );

    await tester.longPress(find.byType(GestureDetector).first);

    expect(copiedTexts, ['456. Uses [A], [R], [Y], [O], and {Linked Card}.\n']);
  });

  testWidgets('formats all ability keywords like Card Gallery', (
    WidgetTester tester,
  ) async {
    const arrowKeywords = {
      'Action',
      'Reaction',
      'Deathknell',
      'Legion',
      'Level',
    };
    final backerTokens = [
      for (final keyword in getAbilityKeywords()) ...[
        '[$keyword]',
        if (arrowKeywords.contains(keyword)) '[$keyword][>]',
      ],
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: RuleWidget(
                  model: RuleModel(
                    number: '123.',
                    text: backerTokens.join(' '),
                  ),
                  callback: (_, _) {},
                  useRiftboundIcons: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText).first);
    final actionTooltips = (richText.text as TextSpan).children!
        .whereType<WidgetSpan>()
        .map((span) => span.child as Tooltip)
        .toList();

    expect(
      actionTooltips.map((tooltip) => tooltip.message).toList(),
      backerTokens,
    );
    for (var index = 0; index < actionTooltips.length; index++) {
      final tooltipChild = actionTooltips[index].child as Transform;
      final Container backerContainer;
      if (backerTokens[index].endsWith('[>]')) {
        expect(tooltipChild.transform.storage[12], -2);
        backerContainer = (tooltipChild.child as ClipPath).child as Container;
      } else {
        final backgroundTranslation = tooltipChild.child as Transform;
        expect(backgroundTranslation.transform.storage[12], -1);
        backerContainer = backgroundTranslation.child as Container;
      }
      expect(
        (backerContainer.padding as EdgeInsets).left,
        backerTokens[index].endsWith('[>]') ? 2 : 1,
      );
      expect(backerContainer.color, isNotNull);

      final textTranslation = backerContainer.child as Transform;
      expect(textTranslation.transform.storage[12], -1);
      final backerText = textTranslation.child as RichText;
      expect((backerText.text as TextSpan).style?.fontSize, backerSize);
      expect(backerText.textScaler, TextScaler.noScaling);
    }
  });

  testWidgets('formats [>>] separated backers as joined arrow backers', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: '[Deathknell][>>][Action]',
            ),
            callback: (_, _) {},
            useRiftboundIcons: true,
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText).first);
    final backerSpans = (richText.text as TextSpan).children!
        .whereType<WidgetSpan>()
        .toList();
    expect(richText.text.toPlainText(), '123. \uFFFC\uFFFC');
    expect(
      backerSpans.map((span) => (span.child as Tooltip).message).toList(),
      ['[Deathknell]', '[Action]'],
    );

    for (var index = 0; index < backerSpans.length; index++) {
      final tooltip = backerSpans[index].child as Tooltip;
      Widget backerWidget = tooltip.child!;
      if (index == 1) {
        final overlap = backerWidget as SingleChildRenderObjectWidget;
        final overlappedChild = overlap.child!;
        expect(
          tester.getSize(find.byWidget(overlap)).width,
          tester.getSize(find.byWidget(overlappedChild)).width - 5,
        );
        backerWidget = overlappedChild;
      }
      final backer = backerWidget as Transform;
      expect(backer.transform.storage[12], -2);
      expect(backer.child, isA<ClipPath>());
    }
  });

  testWidgets('renders all rules matching an arrow-token search', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(768, 1536);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final viewModel = CoreRulesViewModel();
    await tester.runAsync(() => viewModel.load());
    viewModel.search('[>');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (final rule in viewModel.rules)
                  RuleWidget(
                    model: rule,
                    callback: (_, _) {},
                    useRiftboundIcons: true,
                    searchQuery: '[>',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(viewModel.rules, isNotEmpty);
    viewModel.dispose();
  });

  testWidgets('does not convert shorthand outside Core Rules mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: '[A][Might][R]'),
            callback: (_, _) {},
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    expect(richText.text.toPlainText(), '123. [A][Might][R]');
  });

  testWidgets('rule rich text follows the ambient text scale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: RuleWidget(
                model: const RuleModel(number: '123.', text: 'Rule text.'),
                callback: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    expect(richText.textScaler.scale(10), 15);
  });

  test('loads Core Rules from the bundled local asset', () async {
    final viewModel = CoreRulesViewModel();

    await viewModel.load();

    expect(viewModel.rules, isNotEmpty);
    expect(viewModel.rules.first.number, '000.');
    expect(viewModel.lookup['000.'], 0);

    viewModel.dispose();
  });

  testWidgets('styles Example sentences in Core Rules', (
    WidgetTester tester,
  ) async {
    const ruleText =
        'Core rule. Example: This is an example. '
        'Following sentence. Example: Another example. Final sentence.';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: ruleText),
            callback: (_, _) {},
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final spans = (richText.text as TextSpan).children!;
    final exampleSpans = spans
        .whereType<TextSpan>()
        .where((span) => span.text?.startsWith('Example:') ?? false)
        .toList();
    final bodyFontSize = Theme.of(
      tester.element(find.byType(RichText)),
    ).textTheme.bodyMedium!.fontSize!;

    expect(
      richText.text.toPlainText(),
      contains('Core rule.\nExample: This is an example. Following sentence.'),
    );
    expect(exampleSpans, hasLength(2));
    expect(
      exampleSpans[0].text,
      'Example: This is an example. Following sentence.',
    );
    expect(exampleSpans[1].text, 'Example: Another example. Final sentence.');
    for (final span in exampleSpans) {
      expect(span.style?.color, example);
      expect(span.style?.fontSize, lessThan(bodyFontSize));
    }
  });

  testWidgets('formats parenthetical Examples but skips standalone ones', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: 'Rule text. (Example: An example. Extra detail.)',
            ),
            callback: (_, _) {},
            skipStandaloneExampleFormatting: true,
          ),
        ),
      ),
    );

    var richText = tester.widget<RichText>(find.byType(RichText));
    var spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    final parentheticalExample = spans.singleWhere(
      (span) => span.text?.startsWith('(Example:') ?? false,
    );
    final bodyFontSize = Theme.of(
      tester.element(find.byType(RichText)),
    ).textTheme.bodyMedium!.fontSize!;

    expect(
      richText.text.toPlainText(),
      '123. Rule text.\n(Example: An example. Extra detail.)',
    );
    expect(parentheticalExample.style?.color, example);
    expect(parentheticalExample.style?.fontSize, lessThan(bodyFontSize));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '123.',
              text: '(Example: Only an example.)',
            ),
            callback: (_, _) {},
            skipStandaloneExampleFormatting: true,
          ),
        ),
      ),
    );

    richText = tester.widget<RichText>(find.byType(RichText));
    spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    final standaloneExample = spans.singleWhere(
      (span) => span.text?.startsWith('(Example:') ?? false,
    );

    expect(richText.text.toPlainText(), '123. (Example: Only an example.)');
    expect(standaloneExample.style, isNull);
  });

  testWidgets('formats plural, introductory, and See-number examples', (
    WidgetTester tester,
  ) async {
    const ruleText =
        'Rule text. Examples: First example. For example, another one. '
        'See 402 for more. See CR 128 for more.';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: ruleText),
            callback: (_, _) {},
            skipStandaloneExampleFormatting: true,
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final spans = (richText.text as TextSpan).children!.whereType<TextSpan>();

    expect(
      richText.text.toPlainText(),
      contains(
        'Rule text.\nExamples: First example.\nFor example, another one.\n'
        'See 402 for more.\nSee CR 128 for more.',
      ),
    );
    for (final prefix in [
      'Examples:',
      'For example,',
      'See 402',
      'See CR 128',
    ]) {
      expect(
        spans.any((span) => span.text?.startsWith(prefix) ?? false),
        isTrue,
      );
    }
  });

  testWidgets('formats See rule references like Examples', (
    WidgetTester tester,
  ) async {
    const ruleText =
        'Core rule. See rule 456. Read more. Another sentence. '
        'See Rule 789. Final details.';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(number: '123.', text: ruleText),
            callback: (_, _) {},
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final spans = (richText.text as TextSpan).children!.whereType<TextSpan>();
    final seeRuleSpans = spans
        .where(
          (span) =>
              span.text?.startsWith('See rule') == true ||
              span.text?.startsWith('See Rule') == true,
        )
        .toList();
    final followingSentenceSpans = spans
        .where(
          (span) =>
              span.text?.contains('Read more.') == true &&
              span.text?.contains('Another sentence.') == true,
        )
        .toList();
    final finalSentenceSpans = spans
        .where((span) => span.text?.contains('Final details.') ?? false)
        .toList();
    final bodyFontSize = Theme.of(
      tester.element(find.byType(RichText)),
    ).textTheme.bodyMedium!.fontSize!;
    final linkColor = Theme.of(
      tester.element(find.byType(RichText)),
    ).colorScheme.secondary;

    expect(richText.text.toPlainText(), contains('Core rule.\nSee rule 456.'));
    expect(
      richText.text.toPlainText(),
      contains('Another sentence.\nSee Rule 789.'),
    );
    expect(seeRuleSpans, hasLength(2));
    expect(followingSentenceSpans, hasLength(1));
    expect(finalSentenceSpans, hasLength(1));
    for (final span in [...followingSentenceSpans, ...finalSentenceSpans]) {
      expect(span.style?.color, example);
      expect(span.style?.fontSize, lessThan(bodyFontSize));
    }
    for (final span in seeRuleSpans) {
      expect(span.style?.color, linkColor);
      expect(span.style?.fontSize, lessThan(bodyFontSize));
    }
    expect(seeRuleSpans.every((span) => span.recognizer != null), isTrue);
  });

  testWidgets('links standalone hierarchical rule references', (
    WidgetTester tester,
  ) async {
    String? linkedFrom;
    String? linkedTo;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RuleWidget(
            model: const RuleModel(
              number: '703.4.c.5.',
              text: 'As described in 703.4.a.5. upgrades this penalty.',
            ),
            callback: (from, to) {
              linkedFrom = from;
              linkedTo = to;
            },
          ),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final link = (richText.text as TextSpan).children!
        .whereType<TextSpan>()
        .singleWhere((span) => span.text == '703.4.a.5.');

    expect(link.recognizer, isA<TapGestureRecognizer>());
    (link.recognizer! as TapGestureRecognizer).onTap!();
    expect(linkedFrom, '703.4.c.5.');
    expect(linkedTo, '703.4.a.5.');
  });
}
