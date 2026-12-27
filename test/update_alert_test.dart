import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/widgets/update_alert.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upgrader/upgrader.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Upgrader makeUpgrader({String? minAppVersion, String languageCode = 'en'}) {
    return Upgrader(
      client: MockClient(
        (_) async => http.Response(
          '{"results":[{"version":"2.0.0",'
          '"trackViewUrl":"https://example.com/app",'
          '"releaseNotes":"Bug fixes."}]}',
          200,
        ),
      ),
      upgraderOS: MockUpgraderOS(ios: true),
      messages: PocketJudgeUpgraderMessages(code: languageCode),
      minAppVersion: minAppVersion,
    )..installPackageInfo(
      packageInfo: PackageInfo(
        appName: 'Pocket Judge',
        packageName: 'example.pocketjudge',
        version: '1.0.0',
        buildNumber: '1',
      ),
    );
  }

  Future<void> showUpdate(
    WidgetTester tester, {
    String? minAppVersion,
    String languageCode = 'en',
    double textScale = 1,
    bool original = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark().copyWith(
          textTheme: const TextTheme(
            titleLarge: TextStyle(
              fontFamily: beaufort,
              fontWeight: FontWeight.bold,
              color: accentOrange,
            ),
            bodyMedium: TextStyle(
              fontFamily: spiegel,
              color: Color(0xffbbcfdd),
            ),
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: original
            ? UpgradeAlert(
                upgrader: makeUpgrader(
                  minAppVersion: minAppVersion,
                  languageCode: languageCode,
                ),
                child: const Scaffold(body: Text('Home')),
              )
            : UpdateAlert(
                upgrader: makeUpgrader(
                  minAppVersion: minAppVersion,
                  languageCode: languageCode,
                ),
                child: const Scaffold(body: Text('Home')),
              ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  TextStyle renderedStyle(WidgetTester tester, Finder finder) {
    return tester
        .widget<RichText>(
          find.descendant(of: finder, matching: find.byType(RichText)).first,
        )
        .text
        .style!;
  }

  testWidgets('styles the update prompt and keeps Later working', (
    tester,
  ) async {
    await showUpdate(tester);

    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(dialog.backgroundColor, const Color(0xff1e3142));
    expect(dialog.surfaceTintColor, Colors.transparent);

    final title = renderedStyle(tester, find.text('Update Available.'));
    expect(title.fontFamily, beaufort);
    expect(title.color, accentOrange);
    expect(title.fontWeight, FontWeight.bold);

    final notesHeading = renderedStyle(tester, find.text('Release Notes'));
    expect(notesHeading.fontFamily, title.fontFamily);
    expect(notesHeading.color, title.color);
    expect(notesHeading.fontWeight, FontWeight.bold);

    final body = renderedStyle(tester, find.text('Bug fixes.'));
    expect(body.fontFamily, spiegel);
    expect(body.color, const Color(0xffbbcfdd));
    final message = renderedStyle(
      tester,
      find.text(
        'A new version of Pocket Judge is available! Version 2.0.0 is now available — You have 1.0.0.',
      ),
    );
    expect(message.fontFamily, body.fontFamily);
    expect(message.color, body.color);
    expect(find.text('Would you like to update now?'), findsOneWidget);

    for (final button in ['IGNORE', 'LATER', 'UPDATE NOW']) {
      final style = renderedStyle(tester, find.text(button));
      expect(style.fontFamily, title.fontFamily);
      expect(style.color, title.color);
    }

    await tester.tap(find.text('LATER'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('keeps mandatory updates mandatory at larger text sizes', (
    tester,
  ) async {
    await showUpdate(tester, minAppVersion: '3.0.0', textScale: 2);

    expect(find.text('Update Available.'), findsOneWidget);
    expect(find.text('IGNORE'), findsNothing);
    expect(find.text('LATER'), findsNothing);
    expect(find.text('UPDATE NOW'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses the original update button text sizes', (tester) async {
    for (final scale in [1.0, 2.0]) {
      SharedPreferences.setMockInitialValues({});
      await showUpdate(tester, original: true, textScale: scale);
      final originalSizes = {
        for (final button in ['IGNORE', 'LATER', 'UPDATE NOW'])
          button: renderedStyle(tester, find.text(button)).fontSize,
      };

      await tester.pumpWidget(const SizedBox.shrink());
      SharedPreferences.setMockInitialValues({});
      await showUpdate(tester, textScale: scale);

      for (final button in originalSizes.keys) {
        final updatedStyle = renderedStyle(tester, find.text(button));
        expect(updatedStyle.fontSize, originalSizes[button]);
        expect(updatedStyle.fontFamily, beaufort);
        expect(updatedStyle.color, accentOrange);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('retains the updater title for other languages', (tester) async {
    await showUpdate(tester, languageCode: 'fr');
    expect(find.text(UpgraderMessages(code: 'fr').title), findsOneWidget);
  });
}
