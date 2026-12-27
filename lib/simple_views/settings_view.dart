import 'package:flutter/material.dart';
import 'package:pocket_judge/constants.dart';
import 'package:pocket_judge/preferences_state.dart';
import 'package:pocket_judge/widgets/app_wrapper.dart';
import 'package:provider/provider.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesState>();
    final optionStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: accentOrange);

    return AppWrapper(
      title: title,
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Text size',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: accentOrange),
            ),
          ),
          for (final factor in [1.0, 1.5, 2.0])
            CheckboxListTile(
              title: Text('${(factor * 100).round()}%', style: optionStyle),
              value: preferences.textScaleFactor == factor,
              activeColor: accentOrange,
              side: const BorderSide(color: accentOrange),
              onChanged: (isSelected) {
                if (isSelected == true) {
                  preferences.setTextScaleFactor(factor);
                }
              },
            ),
          const Divider(),
          CheckboxListTile(
            title: Text('Highlight search results', style: optionStyle),
            subtitle: const Text('Highlight text when searching.'),
            value: preferences.isSearchHighlightEnabled,
            activeColor: accentOrange,
            side: const BorderSide(color: accentOrange),
            onChanged: (isEnabled) {
              if (isEnabled != null) {
                preferences.setSearchHighlightEnabled(isEnabled);
              }
            },
          ),
          CheckboxListTile(
            title: Text('Enable animations', style: optionStyle),
            subtitle: const Text(
              'Animate the \'recent searches\' dropdown of the Card Gallery.'
              'and the fading of highlighted rules text',
            ),
            value: preferences.areAnimationsEnabled,
            activeColor: accentOrange,
            side: const BorderSide(color: accentOrange),
            onChanged: (isEnabled) {
              if (isEnabled != null) {
                preferences.setAnimationsEnabled(isEnabled);
              }
            },
          ),
          CheckboxListTile(
            title: Text(
              'Fancy formatting for the Core Rules',
              style: optionStyle,
            ),
            subtitle: const Text(
              'Show Riftbound icons and backers instead of bracketed text.',
            ),
            value: preferences.isCoreRulesFormattingEnabled,
            activeColor: accentOrange,
            side: const BorderSide(color: accentOrange),
            onChanged: (isEnabled) {
              if (isEnabled != null) {
                preferences.setCoreRulesFormattingEnabled(isEnabled);
              }
            },
          ),
          CheckboxListTile(
            title: Text('Enable exit confirmation', style: optionStyle),
            subtitle: const Text('Add a confirmation menu to exit the app.'),
            value: preferences.isExitConfirmationEnabled,
            activeColor: accentOrange,
            side: const BorderSide(color: accentOrange),
            onChanged: (isEnabled) {
              if (isEnabled != null) {
                preferences.setExitConfirmationEnabled(isEnabled);
              }
            },
          ),
        ],
      ),
    );
  }
}
