import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/preferences_state.dart';
import 'package:pocket_judge/simple_views/settings_view.dart';
import 'package:pocket_judge/utils/exit_confirmation.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('keeps only the eight most recent distinct card searches', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = PreferencesState();
    await preferences.initialized;

    for (var index = 0; index < 10; index++) {
      await preferences.recordRecentCardSearch('Card $index');
    }

    expect(
      preferences.recentCardSearches.map((search) => search.name).toList(),
      [
        'Card 9',
        'Card 8',
        'Card 7',
        'Card 6',
        'Card 5',
        'Card 4',
        'Card 3',
        'Card 2',
      ],
    );

    await preferences.recordRecentCardSearch('Card 5');
    expect(
      preferences.recentCardSearches.map((search) => search.name).toList(),
      [
        'Card 5',
        'Card 9',
        'Card 8',
        'Card 7',
        'Card 6',
        'Card 4',
        'Card 3',
        'Card 2',
      ],
    );

    await preferences.removeRecentCardSearch('Card 5');
    expect(
      preferences.recentCardSearches.map((search) => search.name),
      isNot(contains('Card 5')),
    );

    final reloadedPreferences = PreferencesState();
    await reloadedPreferences.initialized;
    expect(
      reloadedPreferences.recentCardSearches
          .map((search) => search.name)
          .toList(),
      preferences.recentCardSearches.map((search) => search.name).toList(),
    );
    preferences.dispose();
    reloadedPreferences.dispose();
  });

  testWidgets('persists text size and settings toggles', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    SharedPreferences.setMockInitialValues({});
    final preferences = PreferencesState();
    await preferences.initialized;
    expect(preferences.isCoreRulesFormattingEnabled, isTrue);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: preferences,
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: const SettingsView(title: 'Settings'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('150%'));
    await tester.pumpAndSettle();
    expect(preferences.textScaleFactor, 1.5);
    final sizeCheckboxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .take(3)
        .map((tile) => tile.value)
        .toList();
    expect(sizeCheckboxes, [false, true, false]);

    await tester.tap(find.text('Highlight search results'));
    await tester.pumpAndSettle();
    expect(preferences.isSearchHighlightEnabled, isFalse);

    await tester.tap(find.text('Format Core Rules symbols and keywords'));
    await tester.pumpAndSettle();
    expect(preferences.isCoreRulesFormattingEnabled, isFalse);

    await tester.scrollUntilVisible(
      find.text('Enable exit confirmation'),
      100,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(find.text('Enable exit confirmation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable exit confirmation'));
    await tester.pumpAndSettle();
    expect(preferences.isExitConfirmationEnabled, isTrue);
    expect(find.byType(SwitchListTile), findsNothing);

    final stored = await SharedPreferences.getInstance();
    expect(stored.getDouble(Keys.textScaleFactor), 1.5);
    expect(stored.getBool(Keys.searchHighlight), isFalse);
    expect(stored.getBool(Keys.coreRulesFormatting), isFalse);
    expect(stored.getBool(Keys.exitConfirmation), isTrue);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    preferences.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('animation setting persists and can be re-enabled', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = PreferencesState();
    await preferences.initialized;
    expect(preferences.areAnimationsEnabled, isTrue);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: preferences,
        child: const MaterialApp(home: SettingsView(title: 'Settings')),
      ),
    );
    await tester.ensureVisible(find.text('Enable animations'));
    await tester.tap(find.text('Enable animations'));
    await tester.pumpAndSettle();
    expect(preferences.areAnimationsEnabled, isFalse);

    final reloaded = PreferencesState();
    await reloaded.initialized;
    expect(reloaded.areAnimationsEnabled, isFalse);

    await tester.tap(find.text('Enable animations'));
    await tester.pumpAndSettle();
    expect(preferences.areAnimationsEnabled, isTrue);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getBool(Keys.animations), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    preferences.dispose();
    reloaded.dispose();
  });

  testWidgets('exit confirmation can disable itself after confirmation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    SharedPreferences.setMockInitialValues({Keys.exitConfirmation: true});
    final preferences = PreferencesState();
    await preferences.initialized;
    var didExit = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') {
          didExit = true;
        }
        return null;
      },
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: preferences,
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => requestAppExit(context),
                  child: const Text('Request exit'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Request exit'));
    await tester.pumpAndSettle();
    expect(
      find.text('Are you sure you want to exit Pocket Judge?'),
      findsOneWidget,
    );
    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(dialog.backgroundColor, const Color(0xff1b3143));
    final dialogSurface = find.byWidgetPredicate(
      (widget) => widget is Material && widget.color == const Color(0xff1b3143),
    );
    expect(tester.getSize(dialogSurface).height, lessThan(260));
    final prompt = tester.widget<Text>(
      find.text('Are you sure you want to exit Pocket Judge?'),
    );
    expect(prompt.style?.fontFamily, spiegel);
    expect(prompt.style?.color, accentOrange);
    expect(prompt.style?.fontWeight, FontWeight.bold);
    final dontShow = tester.widget<Text>(find.text("Don't show this again"));
    expect(dontShow.style?.fontFamily, spiegel);
    expect(dontShow.style?.color, example);
    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.activeColor, example);
    expect(checkbox.side?.color, example);
    final checkboxRect = tester.getRect(find.byType(Checkbox));
    final labelRect = tester.getRect(find.text("Don't show this again"));
    expect(checkboxRect.left - labelRect.right, 2);
    final checkboxRowRect = tester.getRect(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(Row)),
    );
    final dialogSurfaceRect = tester.getRect(dialogSurface);
    expect(dialogSurfaceRect.right - checkboxRowRect.right, 20);
    expect(
      checkboxRect.bottom,
      lessThan(tester.getTopLeft(find.text('Cancel')).dy),
    );

    await tester.tap(find.text("Don't show this again"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    await tester.pumpAndSettle();

    expect(didExit, isTrue);
    expect(preferences.isExitConfirmationEnabled, isFalse);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getBool(Keys.exitConfirmation), isFalse);

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    preferences.dispose();
    expect(tester.takeException(), isNull);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
