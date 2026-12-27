import 'package:flutter/material.dart';
import 'package:upgrader/upgrader.dart';

class PocketJudgeUpgraderMessages extends UpgraderMessages {
  PocketJudgeUpgraderMessages({super.code});

  @override
  String get body {
    if (languageCode == 'en') {
      return 'A new version of {{appName}} is available! Version {{currentAppStoreVersion}} is now available — You have {{currentInstalledVersion}}.';
    }
    return super.body;
  }

  @override
  String get prompt {
    if (languageCode == 'en') {
      return 'Would you like to update now?';
    }
    return super.prompt;
  }
}

class UpdateAlert extends UpgradeAlert {
  UpdateAlert({super.key, required super.upgrader, required super.child});

  @override
  UpgradeAlertState createState() => _UpdateAlertState();
}

class _UpdateAlertState extends UpgradeAlertState {
  @override
  Widget alertDialog(
    Key? key,
    String title,
    String message,
    String? releaseNotes,
    BuildContext context,
    bool cupertino,
    UpgraderMessages messages,
  ) {
    final original =
        super.alertDialog(
              key,
              title,
              message,
              releaseNotes,
              context,
              cupertino,
              messages,
            )
            as AlertDialog;
    final theme = Theme.of(context);
    final headingStyle = theme.textTheme.titleLarge!;

    return Theme(
      data: theme.copyWith(
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: headingStyle.color,
            textStyle: theme.textTheme.labelLarge!.copyWith(
              fontFamily: headingStyle.fontFamily,
              fontWeight: headingStyle.fontWeight,
            ),
          ),
        ),
      ),
      child: AlertDialog(
        key: original.key,
        backgroundColor: const Color(0xff1e3142),
        surfaceTintColor: Colors.transparent,
        title: Text(
          messages.languageCode == 'en' ? 'Update Available.' : title,
          key: const Key('upgrader.dialog.title'),
        ),
        titleTextStyle: headingStyle,
        contentTextStyle: theme.textTheme.bodyMedium,
        content: Container(
          constraints: const BoxConstraints(maxHeight: 400),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message),
                if (widget.showPrompt)
                  Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: Text(messages.message(UpgraderMessage.prompt) ?? ''),
                  ),
                if (releaseNotes != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          messages.message(UpgraderMessage.releaseNotes) ?? '',
                          style: headingStyle,
                        ),
                        Text(releaseNotes),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: original.actions,
      ),
    );
  }
}
