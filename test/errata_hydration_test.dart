import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:pocket_judge/card_search/card.dart';
import 'package:pocket_judge/errata/erratum.dart';
import 'package:pocket_judge/utils/hashing.dart';

import '../data_gen/isar_data_hydration.dart';

void main() {
  test('hydrates errata for domainless and domain-specific cards', () async {
    await Isar.initializeIsarCore(download: true);
    final dir = await Directory.systemTemp.createTemp('errata-hydration-');
    final isar = await Isar.open(
      [CardModelSchema],
      directory: dir.path,
      name: 'errata-hydration-test',
    );
    addTearDown(() async {
      await isar.close(deleteFromDisk: true);
      await dir.delete(recursive: true);
    });

    CardModel card(String name, List<String> domains) {
      final card = CardModel.test()
        ..id = name
        ..isarId = fastHash(name)
        ..name = name
        ..hasErrata = false;
      card.classification.domain = domains;
      return card;
    }

    final neutral = card('Neutral Card', []);
    final colored = card('Colored Card', ['Fury']);
    final boss = card('Sett, The Boss', ['Body', 'Order']);
    await isar.writeTxn(() => isar.cardModels.putAll([neutral, colored, boss]));

    final updates = await getErrataUpdates(isar, [
      const ErratumModel(name: 'Neutral Card', set: '', newText: 'Deal [1].'),
      const ErratumModel(name: 'Colored Card', set: '', newText: 'Pay [C].'),
      const ErratumModel(name: 'The Boss', set: '', newText: 'Pay [C].'),
    ]);

    expect(updates, hasLength(3));
    expect(updates[0].hasErrata, isTrue);
    expect(updates[0].text.rich, 'Deal :rb_energy_1:.');
    expect(updates[1].hasErrata, isTrue);
    expect(updates[1].text.rich, 'Pay :rb_rune_fury:.');
    expect(updates[2].hasErrata, isTrue);
    expect(updates[2].text.rich, 'Pay :rb_rune_rainbow:.');
  });

  test('bundled database gives The Boss an any-domain rune', () async {
    await Isar.initializeIsarCore(download: true);
    final dir = await Directory.systemTemp.createTemp('boss-database-test-');
    await File(
      'lib/assets/pocket-judge.isar',
    ).copy('${dir.path}${Platform.pathSeparator}boss-test.isar');
    final isar = await Isar.open(
      [CardModelSchema],
      directory: dir.path,
      name: 'boss-test',
    );
    addTearDown(() async {
      await isar.close(deleteFromDisk: true);
      await dir.delete(recursive: true);
    });

    final boss = await isar.cardModels
        .filter()
        .nameEqualTo('Sett, The Boss')
        .findFirst();
    expect(boss, isNotNull);
    expect(boss!.text.rich, contains('pay :rb_rune_rainbow:'));
    expect(boss.text.rich, isNot(contains(':rb_rune_body:')));
  });
}
