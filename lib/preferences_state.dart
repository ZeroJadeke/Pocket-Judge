import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesState with ChangeNotifier {
  late final Future<void> initialized;
  late SharedPreferences _preferences;
  bool _isAnnotationsEnabled = false;
  double _textScaleFactor = 1;
  bool _isSearchHighlightEnabled = true;
  bool _areAnimationsEnabled = true;
  bool _isExitConfirmationEnabled = false;
  bool _isCoreRulesFormattingEnabled = true;
  List<RecentCardSearch> _recentCardSearches = [];

  PreferencesState() {
    initialized = _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    _preferences = await SharedPreferences.getInstance();
    _isAnnotationsEnabled = _preferences.getBool(Keys.annotations) ?? false;
    _textScaleFactor = _preferences.getDouble(Keys.textScaleFactor) ?? 1;
    _isSearchHighlightEnabled =
        _preferences.getBool(Keys.searchHighlight) ?? true;
    _areAnimationsEnabled = _preferences.getBool(Keys.animations) ?? true;
    _isExitConfirmationEnabled =
        _preferences.getBool(Keys.exitConfirmation) ?? false;
    _isCoreRulesFormattingEnabled =
        _preferences.getBool(Keys.coreRulesFormatting) ?? true;
    final recentCardSearches = _preferences.getString(Keys.recentCardSearches);
    if (recentCardSearches != null) {
      final decoded = jsonDecode(recentCardSearches);
      if (decoded is! List) {
        throw const FormatException('Recent card searches must be a list.');
      }
      _recentCardSearches = decoded.map((entry) {
        if (entry is! Map<String, dynamic>) {
          throw const FormatException('Invalid recent card search entry.');
        }
        return RecentCardSearch.fromJson(entry);
      }).toList();
    }
    notifyListeners();
  }

  bool get isAnnotationsEnabled => _isAnnotationsEnabled;
  double get textScaleFactor => _textScaleFactor;
  bool get isSearchHighlightEnabled => _isSearchHighlightEnabled;
  bool get areAnimationsEnabled => _areAnimationsEnabled;
  bool get isExitConfirmationEnabled => _isExitConfirmationEnabled;
  bool get isCoreRulesFormattingEnabled => _isCoreRulesFormattingEnabled;
  List<RecentCardSearch> get recentCardSearches =>
      List.unmodifiable(_recentCardSearches);

  Future<void> recordRecentCardSearch(String name) async {
    await initialized;
    final recentSearches = [
      RecentCardSearch(name: name),
      ..._recentCardSearches.where((search) => search.name != name),
    ].take(8).toList();
    await _savePreference(
      _preferences.setString(
        Keys.recentCardSearches,
        jsonEncode(recentSearches.map((search) => search.toJson()).toList()),
      ),
      Keys.recentCardSearches,
    );
    _recentCardSearches = recentSearches;
    notifyListeners();
  }

  Future<void> removeRecentCardSearch(String name) async {
    await initialized;
    final recentSearches = _recentCardSearches
        .where((search) => search.name != name)
        .toList();
    await _savePreference(
      _preferences.setString(
        Keys.recentCardSearches,
        jsonEncode(recentSearches.map((search) => search.toJson()).toList()),
      ),
      Keys.recentCardSearches,
    );
    _recentCardSearches = recentSearches;
    notifyListeners();
  }

  Future<void> _savePreference(Future<bool> save, String key) async {
    if (!await save) {
      throw StateError('Failed to save preference "$key".');
    }
  }

  Future<void> setIsAnnotationsEnabled(bool isEnabled) async {
    await initialized;
    await _savePreference(
      _preferences.setBool(Keys.annotations, isEnabled),
      Keys.annotations,
    );
    _isAnnotationsEnabled = isEnabled;
    notifyListeners();
  }

  Future<void> setTextScaleFactor(double factor) async {
    if (![1.0, 1.5, 2.0].contains(factor)) {
      throw ArgumentError.value(factor, 'factor', 'Must be 1.0, 1.5, or 2.0');
    }
    await initialized;
    await _savePreference(
      _preferences.setDouble(Keys.textScaleFactor, factor),
      Keys.textScaleFactor,
    );
    _textScaleFactor = factor;
    notifyListeners();
  }

  Future<void> setSearchHighlightEnabled(bool isEnabled) async {
    await initialized;
    await _savePreference(
      _preferences.setBool(Keys.searchHighlight, isEnabled),
      Keys.searchHighlight,
    );
    _isSearchHighlightEnabled = isEnabled;
    notifyListeners();
  }

  Future<void> setAnimationsEnabled(bool isEnabled) async {
    await initialized;
    await _savePreference(
      _preferences.setBool(Keys.animations, isEnabled),
      Keys.animations,
    );
    _areAnimationsEnabled = isEnabled;
    notifyListeners();
  }

  Future<void> setExitConfirmationEnabled(bool isEnabled) async {
    await initialized;
    await _savePreference(
      _preferences.setBool(Keys.exitConfirmation, isEnabled),
      Keys.exitConfirmation,
    );
    _isExitConfirmationEnabled = isEnabled;
    notifyListeners();
  }

  Future<void> setCoreRulesFormattingEnabled(bool isEnabled) async {
    await initialized;
    await _savePreference(
      _preferences.setBool(Keys.coreRulesFormatting, isEnabled),
      Keys.coreRulesFormatting,
    );
    _isCoreRulesFormattingEnabled = isEnabled;
    notifyListeners();
  }
}

class Keys {
  static const annotations = 'Annotations';
  static const textScaleFactor = 'TextScaleFactor';
  static const searchHighlight = 'SearchHighlight';
  static const animations = 'Animations';
  static const exitConfirmation = 'ExitConfirmation';
  static const coreRulesFormatting = 'CoreRulesFormatting';
  static const recentCardSearches = 'RecentCardSearches';
}

class RecentCardSearch {
  const RecentCardSearch({required this.name});

  final String name;

  factory RecentCardSearch.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String) {
      throw const FormatException('Invalid recent card search values.');
    }
    return RecentCardSearch(name: name);
  }

  Map<String, Object?> toJson() => {'name': name};
}
