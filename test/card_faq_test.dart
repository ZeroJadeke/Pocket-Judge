import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_judge/card_search/card.dart' hide Text;
import 'package:pocket_judge/card_search/card_widget.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/errata/errata_viewmodel.dart';
import 'package:pocket_judge/errata/erratum.dart';
import 'package:pocket_judge/errata/erratum_widget.dart';
import 'package:pocket_judge/widgets/backer.dart';
import 'package:pocket_judge/widgets/expansible_header.dart';
import 'package:provider/provider.dart';

class _FaqTestViewModel extends ErrataViewModel {
  @override
  List<ErratumModel> faqsForCard(String cardName) => [
    const ErratumModel(
      name: 'Test FAQ',
      set: 'VEN',
      faqs: [FaqModel(question: 'Question', answer: 'Answer')],
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('gallery FAQ section uses card notes image', (tester) async {
    final vm = _FaqTestViewModel();
    final controller = ExpansibleController()..expand();
    final card = CardModel.test()
      ..name = 'Test Card'
      ..hasErrata = false;

    await tester.pumpWidget(
      ChangeNotifierProvider<ErrataViewModel>.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(model: card, expansibleController: controller),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final sectionHeader = find.ancestor(
      of: find.text("FAQ's and Clarifications"),
      matching: find.byType(ListTile),
    );
    final icon = tester.widget<Image>(
      find.descendant(of: sectionHeader, matching: find.byType(Image)),
    );
    expect(
      (icon.image as AssetImage).assetName,
      'lib/assets/img/card_notes.png',
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });

  testWidgets('card taps are distinct from automatic expansion', (
    tester,
  ) async {
    final vm = ErrataViewModel();
    final controller = ExpansibleController();
    final card = CardModel.test()
      ..name = 'Test Card'
      ..hasErrata = false;
    var tapCount = 0;

    await tester.pumpWidget(
      ChangeNotifierProvider<ErrataViewModel>.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(
                model: card,
                expansibleController: controller,
                onTap: () => tapCount++,
              ),
            ),
          ),
        ),
      ),
    );
    controller.expand();
    await tester.pumpAndSettle();
    expect(tapCount, 0);

    await tester.tap(find.text('Test Card'));
    await tester.pumpAndSettle();
    expect(tapCount, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });

  test('card FAQs match titles and content independently of search', () async {
    final vm = ErrataViewModel();
    await vm.load();
    expect(vm.errata, isNotEmpty);
    expect(vm.errata.any((entry) => entry.isOfficial), isTrue);
    expect(vm.errata.any((entry) => entry.isRiftboundFaq), isTrue);
    expect(
      vm.errata
          .where((entry) => entry.isRiftboundFaq)
          .every((entry) => !entry.isOfficial),
      isTrue,
    );
    vm.search('unrelated search');

    final matches = vm.faqsForCard('gAnGpLaNk, nAvAl');
    expect(matches, isNotEmpty);
    expect(matches.any((entry) => entry.isOfficial), isTrue);
    expect(matches.any((entry) => entry.isRiftboundFaq), isTrue);
    expect(
      matches.map((entry) => entry.name),
      containsAll([
        'Gangplank, Naval, Switcheroo',
        'Gangplank, Naval, Blast Cone, Back Off',
        'Gangplank, Naval, Stupefy',
      ]),
    );
    expect(vm.faqsForCard(''), isEmpty);
    expect(vm.faqsForCard('Not a real card name'), isEmpty);
    expect(
      vm.faqsForCard('Stupefy').map((entry) => entry.name),
      isNot(contains('Cards that Reduce Might')),
    );
    vm.dispose();
  });

  test('loads Riftbound FAQ entries as unofficial clarifications', () async {
    final vm = ErrataViewModel();
    await vm.load();

    final temporalBreach = vm.errata.singleWhere(
      (entry) => entry.name == 'Temporal Breach',
    );
    expect(temporalBreach.isOfficial, isFalse);
    expect(temporalBreach.isRiftboundFaq, isTrue);
    expect(temporalBreach.faqs, isNotEmpty);
    expect(
      vm.faqsForCard('Temporal Breach').any((entry) => entry.isRiftboundFaq),
      isTrue,
    );
    vm.dispose();
  });

  test('JSON cannot mark an untrusted FAQ as official', () {
    final entry = ErratumModel.fromJson({
      'name': 'Unofficial FAQ',
      'set': 'VEN',
      'isOfficial': true,
      'faqs': [
        {'question': 'Question', 'answer': 'Answer'},
      ],
    });

    expect(entry.isOfficial, isFalse);
  });

  test('explicit gallery cards exclude incidental references', () async {
    final vm = ErrataViewModel();
    await vm.load();
    const title = 'Immortal Phoenix, Hextech Ray, Imperial Decree';

    expect(
      vm.faqsForCard('Elder Dragon').map((entry) => entry.name),
      allOf(
        contains('Elder Dragon / Lethal Damage Modification'),
        isNot(contains(title)),
      ),
    );
    for (final name in ['Immortal Phoenix', 'Hextech Ray', 'Imperial Decree']) {
      expect(vm.faqsForCard(name).map((entry) => entry.name), contains(title));
    }
    vm.dispose();
  });

  test(
    'matches gallery names against punctuation variations in FAQs',
    () async {
      final vm = ErrataViewModel();
      await vm.load();

      expect(
        vm.faqsForCard('Yone, Blademaster').map((entry) => entry.name),
        contains('Yone,Blademaster'),
      );
      expect(
        vm.faqsForCard("Kai'Sa, Evolutionary").map((entry) => entry.name),
        isNot(contains('Abandon, Flow cost')),
      );
      vm.dispose();
    },
  );

  testWidgets('gallery shows FAQs with differently formatted card names', (
    tester,
  ) async {
    final vm = ErrataViewModel();
    await tester.runAsync(() => vm.load());
    final controller = ExpansibleController()..expand();
    final card = CardModel.test()
      ..name = 'Yone, Blademaster'
      ..hasErrata = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(model: card, expansibleController: controller),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("FAQ's and Clarifications"));
    await tester.tap(find.text("FAQ's and Clarifications"));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Yone,Blademaster'));
    await tester.tap(find.text('Yone,Blademaster'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'When and how does Yone trigger? If you conquer a battlefield, '
        'is it still open?',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });

  testWidgets('gallery shows the Fox-Fire FAQ', (tester) async {
    final galleryJson = await tester.runAsync(
      () => rootBundle.loadString('lib/assets/scraped_gallery.json'),
    );
    final gallery = jsonDecode(galleryJson!) as List<dynamic>;
    final galleryCard = gallery.singleWhere(
      (card) => card['riftbound_id'] == 'OGN-256-298',
    );
    final vm = ErrataViewModel();
    await tester.runAsync(() => vm.load());
    final controller = ExpansibleController()..expand();
    final card = CardModel.test()
      ..name = galleryCard['name'] as String
      ..hasErrata = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(model: card, expansibleController: controller),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("FAQ's and Clarifications"));
    await tester.tap(find.text("FAQ's and Clarifications"));
    await tester.pumpAndSettle();
    final faqHeading = find.text('Fox-Fire');
    await tester.ensureVisible(faqHeading);
    await tester.tap(faqHeading);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Are the units I choose for Fox-Fire targets? '
        'What happens if some of them gain Might as a reaction?',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });

  testWidgets('gallery excludes unrelated Elder Dragon example', (
    tester,
  ) async {
    final vm = ErrataViewModel();
    await tester.runAsync(() => vm.load());
    final controller = ExpansibleController()..expand();
    final card = CardModel.test()
      ..name = 'Elder Dragon'
      ..hasErrata = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(model: card, expansibleController: controller),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text("FAQ's and Clarifications"));
    await tester.tap(find.text("FAQ's and Clarifications"));
    await tester.pumpAndSettle();

    expect(
      find.text('Elder Dragon / Lethal Damage Modification'),
      findsOneWidget,
    );
    expect(
      find.text('Immortal Phoenix, Hextech Ray, Imperial Decree'),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });

  testWidgets('gallery shows separate expandable FAQ cards', (tester) async {
    final vm = ErrataViewModel();
    await tester.runAsync(() => vm.load());
    final controller = ExpansibleController()..expand();
    final card = CardModel.test()
      ..name = 'Gangplank, Naval'
      ..hasErrata = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(model: card, expansibleController: controller),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final lastLegality = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.textSpan?.toPlainText() == 'LEGAL in 2v2 Constructed.',
    );
    final sectionHeader = find.ancestor(
      of: find.text("FAQ's and Clarifications"),
      matching: find.byType(ListTile),
    );
    expect(
      tester.getRect(sectionHeader).top - tester.getRect(lastLegality).bottom,
      8,
    );
    await tester.ensureVisible(find.text("FAQ's and Clarifications"));
    await tester.tap(find.text("FAQ's and Clarifications"));
    await tester.pumpAndSettle();

    final firstHeader = find.ancestor(
      of: find.text('Gangplank, Naval, Blast Cone, Back Off'),
      matching: find.byType(ExpansibleHeader),
    );
    final secondHeader = find.ancestor(
      of: find.text('Gangplank, Naval, Stupefy'),
      matching: find.byType(ExpansibleHeader),
    );
    expect(
      tester.getRect(firstHeader).left,
      tester.getRect(sectionHeader).left,
    );
    expect(
      tester.getRect(firstHeader).top - tester.getRect(sectionHeader).bottom,
      greaterThan(0),
    );
    expect(
      tester.getRect(secondHeader).top - tester.getRect(firstHeader).bottom,
      greaterThan(0),
    );
    final badge = find.descendant(
      of: firstHeader,
      matching: find.byType(Backer),
    );
    expect(badge, findsOneWidget);
    expect(
      tester.getRect(badge).left,
      greaterThan(
        tester
            .getRect(find.text('Gangplank, Naval, Blast Cone, Back Off'))
            .left,
      ),
    );

    final group = find.text('Gangplank, Naval, Stupefy');
    await tester.ensureVisible(group);
    await tester.tap(group);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('What happens if I play Stupefy'),
      findsOneWidget,
    );
    expect(find.textContaining('He will not.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });

  testWidgets('only official FAQ headers show the official backer', (
    tester,
  ) async {
    final faqController = ExpansibleController();
    final unofficialController = ExpansibleController();
    final errataController = ExpansibleController();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          textTheme: const TextTheme(
            bodyMedium: TextStyle(fontFamily: 'Molde'),
          ),
        ),
        home: Scaffold(
          body: Column(
            children: [
              ErratumWidget(
                model: const ErratumModel(
                  name: 'FAQ',
                  set: 'VEN',
                  faqs: [FaqModel(question: 'Question', answer: 'Answer')],
                  isOfficial: true,
                ),
                expansibleController: faqController,
              ),
              ErratumWidget(
                model: const ErratumModel(
                  name: 'Unofficial FAQ',
                  set: 'VEN',
                  faqs: [FaqModel(question: 'Question', answer: 'Answer')],
                ),
                expansibleController: unofficialController,
              ),
              ErratumWidget(
                model: const ErratumModel(
                  name: 'Errata only',
                  set: 'VEN',
                  oldText: 'Old',
                  newText: 'New',
                  isOfficial: true,
                ),
                expansibleController: errataController,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final badgeFinder = find.byType(Backer);
    expect(badgeFinder, findsOneWidget);
    final badge = tester.widget<Backer>(badgeFinder);
    expect(badge.text, 'OFFICIAL');
    expect(badge.color, Colors.white);
    expect(badge.backgroundColor, const Color(0xffeb0029));

    final icon = tester.widget<SvgPicture>(
      find.descendant(of: badgeFinder, matching: find.byType(SvgPicture)),
    );
    final loader = icon.bytesLoader as SvgAssetLoader;
    expect(loader.assetName, 'lib/assets/img/fist.svg');
    expect(icon.width, 14);
    expect(icon.height, 14);
    expect(
      loader.colorMapper!.substitute(
        null,
        'path',
        'fill',
        const Color(0xfffefefe),
      ),
      Colors.transparent,
    );
    expect(
      loader.colorMapper!.substitute(null, 'path', 'fill', Colors.white),
      Colors.white,
    );
    final label = tester
        .widgetList<RichText>(
          find.descendant(of: badgeFinder, matching: find.byType(RichText)),
        )
        .last;
    expect(label.text.style!.fontFamily, 'Molde');
    expect(
      tester.getRect(find.byType(SvgPicture)).right,
      lessThan(
        tester.getRect(find.text(' OFFICIAL ', findRichText: true)).left,
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    faqController.dispose();
    unofficialController.dispose();
    errataController.dispose();
  });

  testWidgets('Riftbound FAQ headers show the unofficial backer', (
    tester,
  ) async {
    final controller = ExpansibleController()..expand();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErratumWidget(
            model: const ErratumModel(
              name: 'Riftbound FAQ',
              set: 'VEN',
              faqs: [FaqModel(question: 'Question', answer: 'Answer')],
              isRiftboundFaq: true,
              sourceUrl:
                  'https://www.riftboundfaq.com/rulings/cards/riftbound-faq',
            ),
            expansibleController: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final badgeFinder = find.byType(Backer);
    expect(badgeFinder, findsOneWidget);
    final badge = tester.widget<Backer>(badgeFinder);
    expect(badge.text, 'UNOFFICIAL');
    expect(badge.color, Colors.white);
    expect(badge.backgroundColor, const Color(0xfff07d00));
    final image = tester.widget<Image>(
      find.descendant(of: badgeFinder, matching: find.byType(Image)),
    );
    expect(
      (image.image as AssetImage).assetName,
      'lib/assets/img/riftboundfaq.png',
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains(
              'Heads up! This FAQ was sourced from RiftboundFAQ.com.',
            ),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('Find the original FAQ here'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('FAQ text formats keywords and unofficial CR references', (
    tester,
  ) async {
    final controller = ExpansibleController()..expand();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErratumWidget(
            model: const ErratumModel(
              name: 'Riftbound FAQ',
              set: 'VEN',
              faqs: [
                FaqModel(
                  question: 'Does [Tank] apply?',
                  answer: 'Yes. [Accelerate] grants 1 [M]. CR 418.1.e.',
                ),
              ],
              isRiftboundFaq: true,
            ),
            expansibleController: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('CR 418.1.e'), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Container && widget.color == greenish,
      ),
      findsWidgets,
    );
    final runeFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.data == 'M' &&
          widget.style?.fontFamily == riftboundIcons,
    );
    expect(runeFinder, findsWidgets);

    final crTextFinder = find.text('CR 418.1.e');
    expect(crTextFinder, findsWidgets);
    final crText = tester.widget<Text>(crTextFinder.first);
    expect(crText.style!.fontSize, lessThan(14));
    final gestureFinder = find.ancestor(
      of: crTextFinder,
      matching: find.byType(GestureDetector),
    );
    expect(gestureFinder, findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('FAQ questions remain bold', (tester) async {
    final controller = ExpansibleController()..expand();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErratumWidget(
            model: const ErratumModel(
              name: 'FAQ',
              set: 'VEN',
              faqs: [
                FaqModel(
                  question: 'What happens if you Brush a Brush?',
                  answer: 'The Brush token will cease to exist.',
                ),
              ],
              isOfficial: true,
            ),
            expansibleController: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final finder = find.text('What happens if you Brush a Brush?');
    expect(finder, findsOneWidget);
    final text = tester.widget<Text>(finder);
    expect(text.style!.fontWeight, FontWeight.bold);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('FAQ text renders markdown bold and blockquotes', (tester) async {
    final controller = ExpansibleController()..expand();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErratumWidget(
            model: const ErratumModel(
              name: 'Example FAQ',
              set: 'UNL',
              faqs: [
                FaqModel(
                  question: 'Does **this** work?',
                  answer:
                      'The **Brush** token will cease to exist.\n\n> **Example**\n>\n> Blade Dancer triggers with [Reaction].\n> This is the second line.',
                ),
              ],
              isRiftboundFaq: true,
            ),
            expansibleController: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Does this work?'), findsOneWidget);
    expect(find.text('Example'), findsOneWidget);
    expect(find.textContaining('Blade Dancer triggers'), findsOneWidget);
    expect(find.textContaining('> **Example**'), findsNothing);
    expect(find.textContaining('> Blade Dancer'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('gallery hides FAQ section when no FAQ matches', (tester) async {
    final vm = ErrataViewModel();
    await tester.runAsync(() => vm.load());
    final controller = ExpansibleController()..expand();
    final card = CardModel.test()
      ..name = 'Not a real card name'
      ..hasErrata = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardWidget(model: card, expansibleController: controller),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("FAQ's and Clarifications"), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    vm.dispose();
  });
}
