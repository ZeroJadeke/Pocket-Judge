import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/core_rules/core_rules_viewmodel.dart';
import 'package:pocket_judge/core_rules/rule.dart';
import 'package:pocket_judge/widgets/rule.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
