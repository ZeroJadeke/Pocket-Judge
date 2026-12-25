import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_judge/simple_views/about_view.dart';
import 'package:pocket_judge/widgets/app_wrapper.dart';
import 'package:pocket_judge/widgets/search_bar.dart';

void main() {
  testWidgets('AppWrapper fits portrait and landscape safe areas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    const safeInsets = FakeViewPadding(left: 24, right: 24, bottom: 24);
    tester.view.padding = safeInsets;
    tester.view.viewPadding = safeInsets;

    for (final size in [const Size(390, 844), const Size(844, 390)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          home: AppWrapper(
            title: 'Test',
            searchBar: const SizedBox(height: 40),
            fab: FloatingActionButton(onPressed: () {}),
            body: ListView.builder(
              key: const ValueKey('content-list'),
              itemCount: 20,
              itemBuilder: (context, index) => Text('Item $index'),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byType(Scaffold)).dx, 0);
      expect(tester.getSize(find.byType(Scaffold)).width, size.width);
      expect(
        tester.getSize(find.byKey(const ValueKey('appbar-background'))).width,
        size.width,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('body-background'))).width,
        size.width,
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('content-list'))).dx,
        36,
      );
      expect(
        tester
            .getRect(find.byType(FloatingActionButton))
            .overlaps(
              tester.getRect(find.byKey(const ValueKey('content-list'))),
            ),
        isFalse,
      );
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetViewPadding();
  });

  testWidgets('AppWrapper can extend scrollable content behind its FAB', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);

    await tester.pumpWidget(
      MaterialApp(
        home: AppWrapper(
          title: 'Test',
          fab: FloatingActionButton(onPressed: () {}),
          extendBodyBehindFab: true,
          body: ListView.builder(
            key: const ValueKey('content-list'),
            itemCount: 20,
            itemBuilder: (context, index) => Text('Item $index'),
          ),
        ),
      ),
    );

    expect(
      tester.getRect(find.byKey(const ValueKey('content-list'))).bottom,
      greaterThan(tester.getRect(find.byType(FloatingActionButton)).top),
    );

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('About content scrolls in short landscape layouts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 390);

    await tester.pumpWidget(const MaterialApp(home: AboutView(title: 'About')));

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(
      find.textContaining('FAQs and Clarifications provided by Christian'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('RiftboundFAQ.com'),
      ),
      findsOneWidget,
    );

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('AppWrapper expands the app and search bars at 200%', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final controller = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: AppWrapper(
              title: 'Tournament Rules',
              searchBar: CustomSearchBar(textController: controller),
              body: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AppBar)).height, kToolbarHeight * 2);
    expect(
      tester.getSize(find.byType(SearchBar)).height,
      lessThanOrEqualTo(120),
    );

    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    final tournamentTitleFinder = find.descendant(
      of: find.byType(Drawer),
      matching: find.text('TOURNAMENT RULES'),
    );
    expect(tournamentTitleFinder, findsOneWidget);
    final tournamentTitle = tester.widget<Text>(tournamentTitleFinder);
    expect(tournamentTitle.softWrap, isFalse);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
