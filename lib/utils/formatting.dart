import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants.dart';
import 'extensions/context_extensions.dart';
import 'extensions/list_extensions.dart';
import 'image_resolver.dart';

WidgetSpan _buildInlineImageWidget(String runeword) {
  return WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: ImageResolver.getImage(runeword),
  );
}

const _riftboundIconGlyphs = {
  '[M]': 'M',
  '[Might]': 'M',
  '[E]': 'T',
  '[R]': 'f',
  '[G]': 'c',
  '[B]': 'm',
  '[P]': 'C',
  '[Y]': 'o',
  '[O]': 'p',
};

String? _getRiftboundIconGlyph(String token) {
  final symbol = _riftboundIconGlyphs[token];
  if (symbol != null) return symbol;
  return RegExp(r'^\[\d+\]$').hasMatch(token)
      ? token.substring(1, token.length - 1)
      : null;
}

class MyCustomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();
    path.moveTo(0, size.height);
    path.lineTo(size.width - 7, size.height);
    path.lineTo(size.width, size.height / 2);
    path.lineTo(size.width - 7, 0);
    path.lineTo(5, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

List<InlineSpan> formatCardText(
  String relevantText,
  BuildContext context, {
  bool isReminderText = false,
  double? keywordFontSize,
  bool useRiftboundIcons = false,
}) {
  List<InlineSpan> prettified = [];

  var currentPosition = 0;

  var matches = RegExp(
    getAbilitiesRegExp() + r'|\(.+?\)|:\w+:',
  ).allMatches(relevantText);

  var textStyle = isReminderText
      ? context.textTheme.bodyMedium!.copyWith(fontStyle: FontStyle.italic)
      : context.textTheme.bodyMedium!;

  for (final match in matches) {
    final text = match.group(0)!;

    // Doing this split to account for e.g. 'Assault 2'
    final rawAbility = text.startsWith('[')
        ? text.substring(1, text.indexOf(']'))
        : null;
    final ranklessAbility = rawAbility?.replaceFirst(RegExp(r' \d+$'), '');
    final word = ranklessAbility != null && isAbilityKeyword(ranklessAbility)
        ? ranklessAbility
        : text
              .split(RegExp(r'[ \[]'))
              .removeEmpties()[0]
              .replaceAll(RegExp(r'[\[\]]'), '');

    textStyle = isAbilityKeyword(word)
        ? context.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.bold)
        : context.textTheme.bodyMedium!.copyWith(fontStyle: FontStyle.italic);

    if (isReminderText) {
      textStyle = context.textTheme.bodyMedium!.copyWith(
        fontStyle: FontStyle.italic,
      );
    }

    if (match.start != 0) {
      prettified.add(
        TextSpan(
          text: relevantText.substring(currentPosition, match.start),
          style: isReminderText ? textStyle : context.textTheme.bodyMedium,
        ),
      );
    }

    if (text.startsWith('(')) {
      prettified.add(TextSpan(text: '(', style: textStyle));
      prettified.addAll(
        formatCardText(
          text.substring(1, text.length - 1),
          context,
          isReminderText: true,
          keywordFontSize: keywordFontSize,
          useRiftboundIcons: useRiftboundIcons,
        ),
      );
      prettified.add(TextSpan(text: ')', style: textStyle));
    } else if (text.startsWith(':')) {
      prettified.add(_buildInlineImageWidget(text));
    } else if (isAbilityKeyword(word)) {
      final textColor = getAbilityColor(word, context) == yellowish
          ? context.colorScheme.tertiary
          : Colors.white;
      if (text.endsWith('[>]')) {
        final fullMatch = relevantText.substring(match.start, match.end);
        // gets rid of the '[>]' since we're folding it into the path thing
        final formatted = fullMatch
            .substring(1, fullMatch.length - 4)
            .toUpperCase();
        prettified.add(
          WidgetSpan(
            child: Transform.translate(
              offset: const Offset(-2, 3),
              child: ClipPath(
                clipper: MyCustomClipper(),
                child: Container(
                  color: getAbilityColor(word, context),
                  padding: const EdgeInsets.only(left: 2),
                  child: Transform.translate(
                    offset: const Offset(-1, 0),
                    child: RichText(
                      // WidgetSpan already scales its child.
                      textScaler: TextScaler.noScaling,
                      text: TextSpan(
                        text: '  $formatted   ',
                        style: textStyle.copyWith(
                          color: textColor,
                          fontSize: keywordFontSize,
                          fontFamily: molde,
                          fontWeight: FontWeight.normal,
                          fontStyle: FontStyle.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      } else {
        prettified.add(
          WidgetSpan(
            child: Transform(
              transform: Matrix4.skewX(-0.2),
              alignment: Alignment.bottomLeft,
              child: Transform.translate(
                offset: const Offset(-1, 3),
                child: Container(
                  color: getAbilityColor(word, context),
                  padding: const EdgeInsets.only(left: 1),
                  child: Transform.translate(
                    offset: const Offset(-1, 0),
                    child: RichText(
                      textScaler: TextScaler.noScaling,
                      text: TextSpan(
                        text:
                            ' ${relevantText.substring(match.start + 1, match.end - 1).toUpperCase()} ',
                        style: textStyle.copyWith(
                          color: textColor,
                          fontSize: keywordFontSize,
                          fontFamily: molde,
                          fontWeight: FontWeight.normal,
                          fontStyle: FontStyle.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    } else {
      final runeAsset = useRiftboundIcons
          ? switch (text) {
              '[A]' => 'rune_any.svg',
              '[C]' => 'rune_white.svg',
              _ => null,
            }
          : null;
      final iconGlyph = useRiftboundIcons ? _getRiftboundIconGlyph(text) : null;
      if (runeAsset != null || iconGlyph != null) {
        final iconStyle =
            (isReminderText ? textStyle : context.textTheme.bodyMedium!)
                .copyWith(fontFamily: riftboundIcons);
        final iconSize = MediaQuery.textScalerOf(
          context,
        ).scale(iconStyle.fontSize ?? 14);
        final symbol = runeAsset != null
            ? SvgPicture.asset(
                'lib/assets/img/$runeAsset',
                height: iconSize,
                width: iconSize,
              )
            : Text(
                iconGlyph!,
                style: iconStyle.copyWith(height: 1, fontSize: iconSize),
              );
        prettified.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            style: isReminderText ? textStyle : context.textTheme.bodyMedium,
            child: Transform.translate(
              offset: Offset(0, runeAsset != null ? 3 : -1),
              child: symbol,
            ),
          ),
        );
      } else {
        prettified.add(
          TextSpan(
            text: text,
            style: isReminderText ? textStyle : context.textTheme.bodyMedium,
          ),
        );
      }
    }
    currentPosition = match.end;
  }
  final lastBit = relevantText.substring(currentPosition);
  if (lastBit.isNotEmpty) {
    prettified.add(
      TextSpan(
        text: relevantText.substring(currentPosition),
        style: isReminderText ? textStyle : context.textTheme.bodyMedium,
      ),
    );
  }

  return prettified;
}
