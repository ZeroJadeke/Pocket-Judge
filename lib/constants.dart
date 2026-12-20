import 'package:flutter/cupertino.dart';
import 'package:pocket_judge/utils/extensions/context_extensions.dart';
import 'package:pocket_judge/utils/map_helpers.dart';

const String beaufort = 'Beaufort';
const String molde = 'Molde';
const String riftboundIcons = 'RiftboundIcons';
const String spiegel = 'Spiegel';

const double backerSize = 12; //make sure this scales with the accessibility options 

const Color greenish = Color(0xff157661);
const Color reddish = Color(0xffca3b70);
const Color grayish = Color(0xff717171);
const Color yellowish = Color(0xff90b236);
const Color example = Color(0xff808080);
const Color highlit = Color(0xff000000); //why the hell did i name this 'highlit' 
const Color highlight = Color(0xffc45900);
const Color accentOrange = Color(0xffEC7D24);

final Map<String, String> formats = createMultiKeyMap({
  ['1v1', 'match']: 'constructed',
  ['2v2', 'magma', 'magmachamber']: 'constructed_2v2',
});

final Map<String, String> domains = {
  'r': 'fury',
  'g': 'calm',
  'b': 'mind',
  'o': 'body',
  'p': 'chaos',
  'y': 'order',
};

final penalties = [
  'No Penalty',
  'Warning',
  'Game Loss',
  'Match Loss',
  'Disqualification',
];

final Map<String, Color> _abilityColors = createMultiKeyMap({
  [
    'Accelerate',
    'Action',
    'Ambush',
    'Buff',
    'Deploy',
    'Flow',
    'Hidden',
    'Hunt',
    'Legion',
    'Level',
    'Quick-Draw',
    'Reaction',
    'Repeat',
    'Show Off',
  ]: greenish,
  ['Assault', 'Backline', 'Disarm', 'Shield', 'Tank']: reddish,
  [
    'Add',
    'Burn',
    'Equip',
    'Empower',
    'Mighty',
    'Predict',
    'Stun',
    'Unique',
    'Vision',
    'Weaponmaster',
  ]: grayish,
  [
    'Deathknell',
    'Deflect',
    'Empowered',
    'Ganking',
    'Hunt',
    'Level',
    'Temporary',
  ]: yellowish,
});

String getAbilitiesRegExp() {
  return r'\[.+?(?:\b \d+)?\](?:\[>\])?';
}

Iterable<String> getAbilityKeywords() => _abilityColors.keys;

bool isAbilityKeyword(String ability) {
  return _abilityColors.keys.any((x) => x == ability);
}

Color getAbilityColor(String ability, BuildContext context) {
  return _abilityColors[ability] ?? context.colorScheme.primary;
}

class PreferencesKeys extends InheritedWidget {
  static PreferencesKeys? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PreferencesKeys>();

  const PreferencesKeys({required super.child, required Key super.key});

  @override
  bool updateShouldNotify(PreferencesKeys oldWidget) => false;
}
