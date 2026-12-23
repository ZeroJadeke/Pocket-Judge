import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_judge/riot_api/riftbound_content.dart';
import 'package:pocket_judge/utils/hashing.dart';

void main() {
  test('decodes Riot content and maps card data to CardModel', () {
    final content = RiftboundContent.decode('''
      {
        "game": "Riftbound",
        "version": "1.2",
        "lastUpdated": "2026-12-22T00:00:00Z",
        "sets": [
          {
            "id": "OGN",
            "name": "Origins",
            "cards": [
              {
                "id": "OGN-001",
                "collectorNumber": 1,
                "set": "OGN",
                "name": "Example Champion",
                "description": "Official card text",
                "type": "Unit",
                "rarity": "Common",
                "faction": "Fury",
                "stats": {
                  "energy": 2,
                  "might": 3,
                  "cost": 4,
                  "power": 1
                },
                "art": {
                  "thumbnailURL": "https://example.com/thumb.jpg",
                  "fullURL": "https://example.com/full.jpg",
                  "artist": "Artist"
                },
                "flavorText": "Flavor text",
                "tags": ["Champion"],
                "subtitle": "The Example",
                "effect": "Optional effect"
              }
            ]
          }
        ]
      }
    ''');

    final card = content.toCardModels().single;

    expect(content.version, '1.2');
    expect(content.lastUpdated, '2026-12-22T00:00:00Z');
    expect(card.id, 'OGN:OGN-001');
    expect(card.isarId, fastHash('OGN:OGN-001'));
    expect(card.name, 'Example Champion');
    expect(card.collectorNumber, 1);
    expect(card.attributes.energy, 2);
    expect(card.attributes.might, 3);
    expect(card.attributes.cost, '4');
    expect(card.attributes.power, 1);
    expect(card.classification.type, ['Unit']);
    expect(card.classification.domain, ['Fury']);
    expect(card.classification.rarity, 'Common');
    expect(card.text.rich, 'Official card text');
    expect(card.text.flavour, 'Flavor text');
    expect(card.text.effect, 'Optional effect');
    expect(card.set.setId, 'OGN');
    expect(card.set.label, 'Origins');
    expect(card.media.imageUrl, 'https://example.com/full.jpg');
    expect(card.media.artist, 'Artist');
    expect(card.tags, ['Champion']);
    expect(card.subtitle, 'The Example');
    expect(card.hasErrata, isFalse);
    expect(card.legalities.banned, isFalse);
  });

  test('accepts omitted optional API fields', () {
    final content = RiftboundContent.fromJson({
      'sets': [
        {
          'id': 'OGN',
          'name': 'Origins',
          'cards': [
            {'id': 'OGN-001', 'name': 'Example Card'},
          ],
        },
      ],
    });

    final card = content.toCardModels().single;

    expect(card.attributes.energy, isNull);
    expect(card.classification.domain, isEmpty);
    expect(card.text.rich, isEmpty);
    expect(card.media.imageUrl, isNull);
    expect(card.tags, isEmpty);
  });

  test('decodes the wrapped Riftbound API response shape', () {
    final content = RiftboundContent.fromJson({
      'metadata': {'version': '2.0', 'language': 'en'},
      'data': {
        'game': 'Riftbound',
        'version': '1.5.23',
        'lastUpdated': '2026-12-23T00:00:00Z',
        'sets': [
          {
            'id': 'OGN',
            'name': 'OGN',
            'longName': 'Origins',
            'size': 298,
            'cards': [
              {
                'id': 'OGN-281/298',
                'collectorNumber': 281,
                'setId': 'OGN',
                'name': 'Hallowed Tomb',
                'description': 'Official description',
                'cardTypeIds': ['battlefield'],
                'colors': ['Colorless'],
                'rarityId': 'uncommon',
                'stats': {'cost': '', 'power': ''},
                'media': [
                  {
                    'type': 'image',
                    'url': 'media/en/ogn281298illustration.png',
                    'name': 'illustration',
                  },
                  {
                    'type': 'image',
                    'url': 'media/en/ogn281298card_image_mockup.png',
                    'name': 'card_image_mockup',
                  },
                ],
                'domainIds': ['colorless'],
                'tagIds': [],
                'subtitle': '',
                'watcherText': 'Watcher-formatted card text',
                'orientation': 'landscape',
                'altText': 'Card image description',
              },
            ],
          },
        ],
      },
    });

    final cards = content.toCardModels();
    expect(cards, hasLength(1));
    final card = cards.single;
    expect(content.version, '1.5.23');
    expect(card.set.label, 'Origins');
    expect(card.classification.type, ['battlefield']);
    expect(card.classification.domain, ['Colorless']);
    expect(card.classification.rarity, 'uncommon');
    expect(card.text.rich, 'Watcher-formatted card text');
    expect(card.text.plain, 'Official description');
    expect(card.media.imageUrl, 'media/en/ogn281298card_image_mockup.png');
    expect(card.images, hasLength(2));
    expect(card.media.accessibilityText, 'Card image description');
  });
}
