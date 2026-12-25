import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'erratum.dart';

class ErrataViewModel extends ChangeNotifier {
  late List<ErratumModel> _errata = [];

  List<ErratumModel> _filteredErrata = [];

  List<ErratumModel> get errata => _filteredErrata;

  String _normalizeCardReferences(String text) => text
      .toLowerCase()
      .replaceAll('\u2018', "'")
      .replaceAll('\u2019', "'")
      .replaceAll(RegExp(r'\s*,\s*'), ',');

  List<ErratumModel> faqsForCard(String cardName) {
    final name = _normalizeCardReferences(cardName.trim());
    if (name.isEmpty) return [];

    return _errata
        .where((entry) => entry.faqs?.isNotEmpty ?? false)
        .map((entry) {
          final nameMatches = _normalizeCardReferences(
            entry.name,
          ).contains(name);
          final galleryMatch =
              entry.galleryCards?.any(
                (card) => _normalizeCardReferences(card.trim()) == name,
              ) ??
              false;
          final faqs = nameMatches || galleryMatch ? entry.faqs! : <FaqModel>[];
          return ErratumModel(
            name: entry.name,
            set: entry.set,
            faqs: faqs,
            galleryCards: entry.galleryCards,
            isOfficial: entry.isOfficial,
            isRiftboundFaq: entry.isRiftboundFaq,
            sourceUrl: entry.sourceUrl,
          );
        })
        .where((entry) => entry.faqs!.isNotEmpty)
        .toList();
  }

  void reset() {
    _filteredErrata = _errata;
  }

  void search(String? search) {
    if (search == null || search.isEmpty) {
      _filteredErrata = _errata;
      notifyListeners();
      return;
    }

    var fmt = search.toLowerCase();

    _filteredErrata = _errata
        .where(
          (r) =>
              (r.faqs?.any(
                    (faq) =>
                        (faq.answer?.contains(fmt)) ??
                        false || (faq.question?.contains(fmt) ?? false),
                  ) ??
                  false) ||
              r.name.toLowerCase().contains(fmt) ||
              r.set.toLowerCase().contains(fmt),
        )
        .toList();
    notifyListeners();
  }

  Future load() async {
    if (_errata.isNotEmpty) {
      return;
    }

    final errataFile = await rootBundle.loadString('lib/assets/faqs.json');
    final riftboundFaqsFile = await rootBundle.loadString(
      'lib/assets/riftboundfaqs.json',
    );
    final officialFaqs = await compute(_parseFaqs, (
      json: errataFile,
      isOfficial: true,
    ));
    final riftboundFaqs = await compute(_parseFaqs, (
      json: riftboundFaqsFile,
      isOfficial: false,
    ));
    _errata = [...officialFaqs, ...riftboundFaqs];

    _errata.sort((a, b) => a.name.compareTo(b.name));
    _filteredErrata = _errata;
    notifyListeners();
  }

  Future<List<ErratumModel>> _parseFaqs(
    ({String json, bool isOfficial}) input,
  ) async {
    final List<ErratumModel> errata = [];

    final data = jsonDecode(input.json);

    for (final item in data) {
      errata.add(
        ErratumModel.fromJson(
          item,
          isOfficial: input.isOfficial,
          isRiftboundFaq: !input.isOfficial,
        ),
      );
    }

    return errata;
  }
}
