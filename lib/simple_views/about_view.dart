import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../utils/extensions/context_extensions.dart';
import '../widgets/app_wrapper.dart';

class VersionInfo {
  final String version;
  final String buildNumber;

  VersionInfo(this.version, this.buildNumber);
}

class AboutView extends StatelessWidget {
  const AboutView({super.key, required this.title});

  final String title;

  Future<VersionInfo> _fetchPackageInfo() async {
    var info = await PackageInfo.fromPlatform();
    return VersionInfo(info.version, info.buildNumber);
  }

  @override
  Widget build(BuildContext context) {
    final Uri githubUri = Uri.parse(
      'https://github.com/ZeroJadeke/Pocket-Judge',
    );
    final Uri discordUri = Uri.parse(
      'https://discord.com/channels/1460345778706055323/1584653861115797707',
    );
    final Uri kofiUri = Uri.parse('https://ko-fi.com/pocketjudge');
    final Uri legalUri = Uri.parse('https://www.riotgames.com/en/legal');
    final Uri riftboundFaqUri = Uri.parse('https://www.riftboundfaq.com');

    return AppWrapper(
      title: title,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pocket Judge', style: context.textTheme.titleLarge),
            Text('Built by Villa and Tobias Vyseri'),
            Text('Maintained by Zero Jadeke and Tobias Vyseri'),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text:
                        'FAQs and Clarifications provided by Christian “Near” Ivicevic at ',
                  ),
                  TextSpan(
                    text: 'RiftboundFAQ.com',
                    style: context.textTheme.bodyMedium!.copyWith(
                      color: context.colorScheme.secondary,
                      fontWeight: FontWeight.bold,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => launchUrl(riftboundFaqUri),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            FutureBuilder<VersionInfo>(
              future: _fetchPackageInfo(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return RichText(
                    textScaler: MediaQuery.textScalerOf(context),
                    text: TextSpan(
                      style: TextStyle(color: context.colorScheme.primary),
                      children: [
                        TextSpan(
                          text: 'Version ',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(
                          text:
                              '${snapshot.data!.version} (build# ${snapshot.data!.buildNumber})',
                        ),
                      ],
                    ),
                  );
                }
                return Text('');
              },
            ),
            const SizedBox(height: 10),
            Text(
              'For feedback, feature requests, or bug reports, please contact pocketjudge.business@riftboundjudge.net or open an issue on Github.',
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () async {
                    launchUrl(githubUri);
                  },
                  child: FaIcon(FontAwesomeIcons.github, size: 25),
                ),
                TextButton(
                  onPressed: () async {
                    launchUrl(discordUri);
                  },
                  child: FaIcon(FontAwesomeIcons.discord, size: 25),
                ),
              ],
            ),
            Text(
              'Pocket Judge will never collect any personal information for any reason.',
            ),
            const SizedBox(height: 10),
            Text(
              'This app is not produced by or affiliated with Riot Games, Riftbound, Tencent, UVS, or any related entities. All card images remain the copyright of Riot Games. All rules, guides, card information, etc are published by Riot Games.',
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: "Pocket Judge was created under Riot Games' "),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: InkWell(
                      onTap: () => launchUrl(legalUri),
                      child: Text(
                        '"Legal Jibber Jabber" policy',
                        style: context.textTheme.bodyMedium!.copyWith(
                          color: context.colorScheme.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  TextSpan(
                    text:
                        ' using assets owned by Riot Games. Riot Games does not endorse or sponsor this project.',
                  ),
                ],
              ),
            ),
            if (Platform.isAndroid) ...[
              Center(child: Text('Want to support the project?')),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('You can do so through '),
                  InkWell(
                    child: Text(
                      'KoFi',
                      style: context.textTheme.bodyMedium!.copyWith(
                        color: context.colorScheme.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onTap: () => launchUrl(kofiUri),
                  ),
                  TextButton(
                    onPressed: () async {
                      launchUrl(kofiUri);
                    },
                    child: const FaIcon(FontAwesomeIcons.koFi, size: 25),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
