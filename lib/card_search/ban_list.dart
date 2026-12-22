import 'dart:developer' as dev;

import 'package:isar_community/isar.dart';

import 'card.dart';

const Map<String, List<String>> bannedCardNames = {
  'constructed': [
    'Draven, Vanquisher',
    'Called Shot',
    'Fight or Flight',
    'Scrapheap',
    'The Dreaming Tree',
    'Obelisk of Power',
    'Reaver\'s Row',
    'Stealthy Pursuer',
    'The Arena\'s Greatest',
    'Aspirant\'s Climb',
    'Stacked Deck',
    'Ekko, Recurrent',
    'Riven, Broken Blade',
    'Zhonya\'s Hourglass',
    'Stellacorn Herder',
    'Nocturne, Horrifying',
    'Rhasa the Sunderer',
    'Brynhir Thundersong',
    'Dazzling Aurora',
    'Baited Hook',
    'Emperor\'s Dais',
    'Star Spring',
  ],
  'constructed_2v2': [
    'Draven, Vanquisher',
    'Called Shot',
    'Fight or Flight',
    'Scrapheap',
    'The Dreaming Tree',
    'Obelisk of Power',
    'Reaver\'s Row',
    'Stealthy Pursuer',
    'The Arena\'s Greatest',
    'Aspirant\'s Climb',
    'Master Yi, Wuju Bladesman, Starter',
    'Stacked Deck',
    'Ekko, Recurrent',
    'Riven, Broken Blade',
    'Zhonya\'s Hourglass',
    'Stellacorn Herder',
    'Nocturne, Horrifying',
    'Rhasa the Sunderer',
    'Brynhir Thundersong',
    'Dazzling Aurora',
    'Baited Hook',
    'Emperor\'s Dais',
    'Star Spring',
  ],
};

Future<void> updateBanList(Isar isar) async {
  final cards = await isar.cardModels.where().findAll();
  final cardsByName = <String, CardModel>{};

  for (final card in cards) {
    cardsByName.putIfAbsent(_normalizeName(card.name), () => card);
    card.legalities
      ..constructed = 'legal'
      ..constructed_2v2 = 'legal';
  }

  final missingCardNames = <String>{};
  for (final entry in bannedCardNames.entries) {
    for (final name in entry.value) {
      final card = cardsByName[_normalizeName(name)];
      if (card == null) {
        missingCardNames.add(name);
        continue;
      }

      card.legalities.setLegality(entry.key, 'banned');
    }
  }

  await isar.writeTxn(() => isar.cardModels.putAll(cards));

  if (missingCardNames.isNotEmpty) {
    dev.log(
      'Ban-list entries not found in the card database: '
      '${missingCardNames.join(', ')}',
      name: 'pocket_judge.ban_list',
      level: 900,
    );
  }
}

String _normalizeName(String name) => name
    .trim()
    .toLowerCase()
    .replaceAll('\u2018', "'")
    .replaceAll('\u2019', "'");
