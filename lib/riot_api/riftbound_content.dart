import 'dart:convert';

import 'package:pocket_judge/card_search/card.dart' as card_model;
import 'package:pocket_judge/utils/hashing.dart';

class RiftboundContent {
  RiftboundContent({
    required this.game,
    required this.version,
    required this.lastUpdated,
    required this.sets,
  });

  factory RiftboundContent.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final payload = rawData is Map<String, dynamic> ? rawData : json;
    final rawSets = payload['sets'];
    if (rawSets is! List) {
      throw const FormatException(
        'Riftbound content response has no sets list',
      );
    }

    return RiftboundContent(
      game: payload['game'] as String?,
      version: payload['version'] as String?,
      lastUpdated: payload['lastUpdated'] as String?,
      sets: rawSets
          .map((set) => RiftboundSet.fromJson(set as Map<String, dynamic>))
          .toList(),
    );
  }

  factory RiftboundContent.decode(String body) {
    return RiftboundContent.fromJson(
      Map<String, dynamic>.from(jsonDecode(body) as Map),
    );
  }

  final String? game;
  final String? version;
  final String? lastUpdated;
  final List<RiftboundSet> sets;

  List<card_model.CardModel> toCardModels() {
    return [
      for (final set in sets)
        for (final card in set.cards) card.toCardModel(set),
    ];
  }
}

class RiftboundSet {
  RiftboundSet({required this.id, required this.name, required this.cards});

  factory RiftboundSet.fromJson(Map<String, dynamic> json) {
    return RiftboundSet(
      id: json['id'] as String,
      name: (json['longName'] ?? json['name']) as String,
      cards: (json['cards'] as List<dynamic>? ?? const [])
          .map((card) => RiftboundCard.fromJson(card as Map<String, dynamic>))
          .toList(),
    );
  }

  final String id;
  final String name;
  final List<RiftboundCard> cards;
}

class RiftboundCard {
  RiftboundCard({
    required this.id,
    required this.collectorNumber,
    required this.set,
    required this.name,
    required this.description,
    required this.type,
    required this.rarity,
    required this.factions,
    required this.stats,
    required this.art,
    required this.flavorText,
    required this.tags,
    required this.subtitle,
    required this.effect,
    required this.supertype,
    required this.orientation,
    required this.altText,
    required this.watcherText,
  });

  factory RiftboundCard.fromJson(Map<String, dynamic> json) {
    final statsJson = json['stats'] as Map<String, dynamic>? ?? const {};
    final artJson = json['art'] as Map<String, dynamic>? ?? const {};
    final mediaJson = json['media'] as List<dynamic>? ?? const [];

    return RiftboundCard(
      id: json['id'] as String,
      collectorNumber: (json['collectorNumber'] as num?)?.toInt(),
      set: (json['set'] ?? json['setId']) as String?,
      name: json['name'] as String,
      description: json['description'] as String?,
      type: _readStringList(json['type'] ?? json['cardTypeIds']),
      rarity: (json['rarity'] ?? json['rarityId']) as String?,
      factions: _readStringList(
        json['faction'] ?? json['colors'] ?? json['domainIds'],
      ),
      stats: RiftboundCardStats.fromJson(statsJson),
      art: RiftboundCardArt.fromJson(
        artJson,
        mediaJson.map((media) => media as Map<String, dynamic>).toList(),
      ),
      flavorText: json['flavorText'] as String?,
      tags: _readStringList(json['tags'] ?? json['tagIds']),
      subtitle: json['subtitle'] as String?,
      effect: json['effect'] as String?,
      supertype: _readStringList(
        json['supertype'] ?? json['superTypeIds'],
      ).join(', '),
      orientation: json['orientation'] as String?,
      altText: json['altText'] as String?,
      watcherText: json['watcherText'] as String?,
    );
  }

  final String id;
  final int? collectorNumber;
  final String? set;
  final String name;
  final String? description;
  final List<String> type;
  final String? rarity;
  final List<String> factions;
  final RiftboundCardStats stats;
  final RiftboundCardArt art;
  final String? flavorText;
  final List<String> tags;
  final String? subtitle;
  final String? effect;
  final String supertype;
  final String? orientation;
  final String? altText;
  final String? watcherText;

  card_model.CardModel toCardModel(RiftboundSet parentSet) {
    final imageUrl = art.primaryImageUrl;
    final cardId = '${parentSet.id}:$id';

    final model = card_model.CardModel(
      id: cardId,
      name: name,
      riftboundId: id,
      collectorNumber: collectorNumber,
      attributes: card_model.Attributes(
        energy: stats.energy,
        might: stats.might,
        power: stats.power,
        cost: stats.cost,
        powerText: stats.powerText,
      ),
      classification: card_model.Classification(
        type: type,
        supertype: supertype.isEmpty ? null : supertype,
        rarity: rarity,
        domain: factions,
      ),
      text: card_model.Text(
        rich: watcherText ?? description ?? '',
        plain: description ?? '',
        effect: effect,
        flavour: flavorText,
      ),
      set: card_model.Set(setId: set ?? parentSet.id, label: parentSet.name),
      media: card_model.Media(
        imageUrl: imageUrl,
        artist: art.artist,
        accessibilityText: altText,
      ),
      tags: tags,
      metadata: card_model.Metadata(),
      hasErrata: false,
      legalities: card_model.Legalities(),
      subtitle: subtitle,
      orientation: orientation,
    );
    model.isarId = fastHash(cardId);
    model.images = art.imageUrls
        .map(
          (image) =>
              card_model.ImageData(id: image.name ?? id, imgUrl: image.url),
        )
        .toList();
    if (model.images!.isEmpty && imageUrl != null) {
      model.images = [card_model.ImageData(id: id, imgUrl: imageUrl)];
    }
    return model;
  }
}

class RiftboundCardStats {
  RiftboundCardStats({
    required this.energy,
    required this.might,
    required this.cost,
    required this.power,
    required this.powerText,
  });

  factory RiftboundCardStats.fromJson(Map<String, dynamic> json) {
    return RiftboundCardStats(
      energy: (json['energy'] as num?)?.toInt(),
      might: (json['might'] as num?)?.toInt(),
      cost: _readOptionalString(json['cost']),
      power: _readInt(json['power']),
      powerText: _readInt(json['power']) == null
          ? _readOptionalString(json['power'])
          : null,
    );
  }

  final int? energy;
  final int? might;
  final String? cost;
  final int? power;
  final String? powerText;
}

class RiftboundCardArt {
  RiftboundCardArt({
    required this.thumbnailUrl,
    required this.fullUrl,
    required this.artist,
    required this.imageUrls,
  });

  factory RiftboundCardArt.fromJson(
    Map<String, dynamic> json,
    List<Map<String, dynamic>> mediaJson,
  ) {
    return RiftboundCardArt(
      thumbnailUrl: json['thumbnailURL'] as String?,
      fullUrl: json['fullURL'] as String?,
      artist: json['artist'] as String?,
      imageUrls: mediaJson
          .map(RiftboundMediaAsset.fromJson)
          .where((media) => media.type == 'image' && media.url != null)
          .toList(),
    );
  }

  final String? thumbnailUrl;
  final String? fullUrl;
  final String? artist;
  final List<RiftboundMediaAsset> imageUrls;

  String? get primaryImageUrl {
    if (fullUrl != null) return fullUrl;
    if (thumbnailUrl != null) return thumbnailUrl;
    for (final image in imageUrls) {
      if (image.name == 'card_image_mockup') return image.url;
    }
    return imageUrls.isEmpty ? null : imageUrls.first.url;
  }
}

class RiftboundMediaAsset {
  RiftboundMediaAsset({
    required this.type,
    required this.url,
    required this.name,
  });

  factory RiftboundMediaAsset.fromJson(Map<String, dynamic> json) {
    return RiftboundMediaAsset(
      type: json['type'] as String?,
      url: json['url'] as String?,
      name: json['name'] as String?,
    );
  }

  final String? type;
  final String? url;
  final String? name;
}

List<String> _readStringList(dynamic value) {
  if (value == null) return [];
  if (value is String) return [value];
  if (value is List) return value.map((item) => item as String).toList();
  throw const FormatException('Expected a string or list of strings');
}

String? _readOptionalString(dynamic value) {
  if (value == null) return null;
  if (value is String) return value.isEmpty ? null : value;
  if (value is num) return value.toString();
  throw const FormatException('Expected a string or number');
}

int? _readInt(dynamic value) {
  if (value == null || value == '') return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  throw const FormatException('Expected an integer or numeric string');
}
