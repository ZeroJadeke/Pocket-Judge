import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../utils/sorting.dart';
import 'rule.dart';

class CoreRulesIndexEntry {
  final String number;
  final String text;
  final int lookup;
  final String? parentNumber;

  const CoreRulesIndexEntry({
    required this.number,
    required this.text,
    required this.lookup,
    this.parentNumber,
  });
}

class CoreRulesViewModel extends ChangeNotifier {
  static const _indexRuleNumbers = [
    '000.',
    '001.',
    '050.',
    '100.',
    '101.',
    '104.',
    '119.',
    '125.',
    '140.',
    '147.',
    '153.',
    '160.',
    '169.',
    '173.',
    '177.',
    '179.',
    '188.',
    '193.',
    '197.',
    '201.',
    '300.',
    '301.',
    '318.',
    '325.',
    '349.',
    '360.',
    '408.',
    '447.',
    '461.',
    '465.',
    '469.',
    '475.',
    '483.',
    '649.',
    '700.',
    '701.',
    '706.',
    '712.',
    '716.',
    '720.',
    '726.',
    '728.',
    '734.',
    '739.',
    '741.',
    '750.',
    '756.',
    '759.',
    '764.',
    '800.',
  ];
  static const _indexParents = {
    '001.': '000.',
    '050.': '000.',
    '101.': '100.',
    '104.': '100.',
    '119.': '100.',
    '125.': '100.',
    '140.': '100.',
    '147.': '100.',
    '153.': '100.',
    '160.': '100.',
    '169.': '100.',
    '173.': '100.',
    '177.': '100.',
    '179.': '100.',
    '188.': '100.',
    '193.': '100.',
    '197.': '100.',
    '201.': '100.',
    '301.': '300.',
    '318.': '300.',
    '325.': '300.',
    '349.': '300.',
    '360.': '300.',
    '408.': '300.',
    '447.': '300.',
    '461.': '300.',
    '465.': '300.',
    '469.': '300.',
    '475.': '300.',
    '483.': '300.',
    '649.': '300.',
    '701.': '700.',
    '706.': '700.',
    '712.': '700.',
    '716.': '700.',
    '720.': '700.',
    '726.': '700.',
    '728.': '700.',
    '734.': '700.',
    '739.': '700.',
    '741.': '700.',
    '750.': '700.',
    '756.': '700.',
    '759.': '700.',
    '764.': '700.',
    '800.': '700.',
  };

  late List<RuleModel> _rules = [];
  final Map<String, int> _reverseLookup = {};

  List<RuleModel> _filteredRules = [];
  List<CoreRulesIndexEntry> _indexMap = [];

  List<RuleModel> get rules => _filteredRules;
  bool get isFiltered => _rules.length != _filteredRules.length;
  Map<String, int> get lookup => _reverseLookup;
  List<CoreRulesIndexEntry> get indexMap => _indexMap;

  void reset() {
    _filteredRules = _rules;
  }

  void search(String? search) {
    if (search == null || search.isEmpty) {
      _filteredRules = _rules;
      notifyListeners();
      return;
    }
    search = search.toLowerCase();
    _filteredRules = _rules
        .where(
          (r) =>
              r.text.toLowerCase().contains(search!) ||
              r.number.toLowerCase().contains(search),
        )
        .toList();
    notifyListeners();
  }

  Future load() async {
    if (_rules.isNotEmpty) {
      return;
    }

    final rulesFile = await rootBundle.loadString('lib/assets/core_rules.json');
    _rules = await compute(_parseRules, rulesFile);
    for (var i = 0; i < _rules.length; i++) {
      _reverseLookup[_rules[i].number] = i;
    }
    final indexMap = <CoreRulesIndexEntry>[];
    for (final number in _indexRuleNumbers) {
      final lookup = _reverseLookup[number];
      if (lookup == null) {
        throw StateError('Core Rules index entry $number is missing');
      }
      indexMap.add(
        CoreRulesIndexEntry(
          number: number,
          text: _rules[lookup].text.split(RegExp(r'[:\[]')).first,
          lookup: lookup,
          parentNumber: _indexParents[number],
        ),
      );
    }
    _indexMap = indexMap;

    _filteredRules = _rules;
    notifyListeners();
  }
}

List<RuleModel> _parseRules(String rulesFile) {
  final data = jsonDecode(rulesFile) as List<dynamic>;
  final rules = data
      .map((item) => RuleModel.fromJson(item as Map<String, dynamic>))
      .toList();

  rules.sort((a, b) => sortRules(a.number, b.number));
  return rules;
}
