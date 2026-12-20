import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/core_rules/rule.dart';
import 'package:pocket_judge/main.dart';
import 'package:pocket_judge/utils/extensions/context_extensions.dart';
import 'package:pocket_judge/utils/formatting.dart';
import 'package:pocket_judge/widgets/backer.dart';
import 'package:pocket_judge/widgets/rule.dart';
import 'package:shouldly/shouldly.dart';

import 'extensions.dart';

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  doSetup();

  for (final location in ['rules', 'card', 'label']) {
    testWidgets('scales $location backers once at each text size', (
      tester,
    ) async {
      final baselineHeights = <String, double>{};
      final labels = switch (location) {
        'rules' => ['ASSAULT', 'ACTION', 'DEATHKNELL', 'REACTION'],
        'card' => ['ASSAULT', 'ACTION'],
        _ => ['BANNED'],
      };

      for (final scale in [1.0, 1.5, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: Scaffold(
                  body: Builder(
                    builder: (context) => switch (location) {
                      'rules' => RuleWidget(
                        model: const RuleModel(
                          number: '123.',
                          text:
                              '[Assault] [Action][>] [Deathknell][>>][Reaction]',
                        ),
                        callback: (_, _) {},
                        useRiftboundIcons: true,
                      ),
                      'card' => RichText(
                        textScaler: MediaQuery.textScalerOf(context),
                        text: TextSpan(
                          style: Theme.of(context).textTheme.bodyMedium,
                          children: formatCardText(
                            '[Assault] [Action][>]',
                            context,
                          ),
                        ),
                      ),
                      _ => const Backer(
                        text: 'BANNED',
                        color: Colors.white,
                        backgroundColor: Colors.red,
                      ),
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        for (final label in labels) {
          final finder = find.byWidgetPredicate(
            (widget) =>
                widget is RichText && widget.text.toPlainText().trim() == label,
          );
          expect(finder, findsOneWidget);
          final box = tester.renderObject<RenderBox>(finder);
          final height =
              box.localToGlobal(Offset(0, box.size.height)).dy -
              box.localToGlobal(Offset.zero).dy;
          if (scale == 1) {
            baselineHeights[label] = height;
            expect(height, greaterThan(0));
          } else {
            expect(height, closeTo(baselineHeights[label]! * scale, 0.01));
          }
        }
      }
    });
  }

  group('Card text formatting', () {
    final testData = [
      {input: '[Assault]', expected: reddish},
      {input: '[Assault 2]', expected: reddish},
      {input: '[Accelerate]', expected: greenish},
      {input: '[Equip]', expected: grayish},
      {input: '[Deflect]', expected: yellowish},
    ];

    GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();

    for (final data in testData) {
      testWidgets('Keyword formatting: ${data[input]}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(PocketJudge(key: key));
        final result = formatCardText(
          data[input] as String,
          key.currentContext!,
        );
        final widget = result.first as WidgetSpan;
        final container =
            ((widget.child as Transform).child as Transform).child as Container;
        container.should.haveColor(data[expected] as Color);
      });
    }

    testWidgets('extends Card Gallery backers left and retains text offset', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(PocketJudge(key: key));

      for (final token in ['[Action]', '[Reaction][>]']) {
        final backer =
            formatCardText(token, key.currentContext!).single as WidgetSpan;
        late final Container backerContainer;
        late final Transform backgroundTranslation;
        if (token.endsWith('[>]')) {
          backgroundTranslation = backer.child as Transform;
          backerContainer =
              (backgroundTranslation.child as ClipPath).child as Container;
        } else {
          backgroundTranslation =
              (backer.child as Transform).child as Transform;
          backerContainer = backgroundTranslation.child as Container;
        }
        final textTranslation = backerContainer.child as Transform;

        final edgeExtension = token.endsWith('[>]') ? 2 : 1;
        expect(backgroundTranslation.transform.storage[12], -edgeExtension);
        expect((backerContainer.padding as EdgeInsets).left, edgeExtension);
        expect(textTranslation.transform.storage[12], -1);
      }
    });

    final nestedTestData = [
      {input: '[Action]', expected: Transform},
      {input: '[Reaction][>]', expected: Transform},
      {input: ':rb_energy_1:', expected: SvgPicture},
    ];

    for (final data in nestedTestData) {
      testWidgets('Nested formatting: ${data[input]}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(PocketJudge(key: key));
        final widgets = formatCardText(
          '(This is reminder text with ${data[input] as String} in it.)',
          key.currentContext!,
        );
        var bodyStyle = key.currentContext!.textTheme.bodySmall!;

        (widgets.first as TextSpan).should.haveFontStyle(FontStyle.italic);
        (widgets.first as TextSpan).should.haveColor(bodyStyle.color!);
        final type = data[expected] as Type;

        final widgetSpan =
            widgets.firstWhereOrNull((w) => w.runtimeType == WidgetSpan)
                as WidgetSpan?;
        if (widgetSpan != null) {
          widgetSpan.child.runtimeType.should.be(type);
        } else {
          widgets
              .firstWhereOrNull((w) => w.runtimeType == type)
              .should
              .not
              .beNull();
        }
      });
    }
  });

  group('Rules text formatting', () {
    const String fontWeight = 'fontWeight';
    final testData = [
      {
        input: 'See 403.a for',
        expected: 'secondary',
        fontWeight: FontWeight.normal,
      },
      {
        input: 'See 123 for',
        expected: 'secondary',
        fontWeight: FontWeight.normal,
      },
      {input: '[Warning]', expected: 'yellow', fontWeight: FontWeight.bold},
      {input: '[Warnings]', expected: 'yellow', fontWeight: FontWeight.bold},
      {
        input: '[should have default color]',
        expected: 'primary',
        fontWeight: FontWeight.normal,
      },
    ];

    final key = GlobalKey<NavigatorState>();
    final ruleNumber = '123';
    final completer = Completer();

    for (final data in testData) {
      testWidgets('Rules text formatting: ${data[input]}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          PocketJudge(
            future: completer.future,
            child: RuleWidget(
              model: RuleModel(number: ruleNumber, text: data[input] as String),
              callback: () => (),
              key: key,
            ),
          ),
        );

        if (!completer.isCompleted) {
          completer.complete();
        }

        await tester.pumpAndSettle();

        final richText = tester.widget(find.byType(RichText)) as RichText;
        richText.text.toPlainText().should.be(
          '$ruleNumber ${data[input] as String}',
        );

        final number = (richText.text as TextSpan).children?[0] as TextSpan;
        number.should.haveFontWeight(FontWeight.bold);

        final textSpan = (richText.text as TextSpan).children?[1] as TextSpan;

        final expectedColor = switch (data[expected] as String) {
          'primary' => key.currentContext!.colorScheme.primary,
          'secondary' => key.currentContext!.colorScheme.secondary,
          'yellow' => yellowish,
          _ => reddish,
        };
        textSpan.should.haveColor(expectedColor);
        textSpan.should.haveFontWeight(data[fontWeight] as FontWeight);
      });
    }

    final nestedTestData = [
      {input: '[Action]', expected: Transform},
      {input: '[Reaction][>]', expected: Transform},
      {input: ':rb_energy_1:', expected: SvgPicture},
    ];

    for (final data in nestedTestData) {
      testWidgets('Nested formatting: ${data[input]}', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(PocketJudge(key: key));
        final widgets = formatCardText(
          '(This is reminder text with ${data[input] as String} in it.)',
          key.currentContext!,
        );
        var bodyStyle = key.currentContext!.textTheme.bodySmall!;

        (widgets.first as TextSpan).should.haveFontStyle(FontStyle.italic);
        (widgets.first as TextSpan).should.haveColor(bodyStyle.color!);
        final type = data[expected] as Type;

        final widgetSpan =
            widgets.firstWhereOrNull((w) => w.runtimeType == WidgetSpan)
                as WidgetSpan?;
        if (widgetSpan != null) {
          widgetSpan.child.runtimeType.should.be(type);
        } else {
          widgets
              .firstWhereOrNull((w) => w.runtimeType == type)
              .should
              .not
              .beNull();
        }
        //find.byType(data[expected] as Type).should.not.beNull();
      });
    }
  });
}
