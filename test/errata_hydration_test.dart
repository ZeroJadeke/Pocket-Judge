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
    await isar.writeTxn(() => isar.cardModels.putAll([neutral, colored]));

    final updates = await getErrataUpdates(isar, [
      const ErratumModel(name: 'Neutral Card', set: '', newText: 'Deal [1].'),
      const ErratumModel(name: 'Colored Card', set: '', newText: 'Pay [C].'),
    ]);

    expect(updates, hasLength(2));
    expect(updates[0].hasErrata, isTrue);
    expect(updates[0].text.rich, 'Deal :rb_energy_1:.');
    expect(updates[1].hasErrata, isTrue);
    expect(updates[1].text.rich, 'Pay :rb_rune_fury:.');
  });
}
