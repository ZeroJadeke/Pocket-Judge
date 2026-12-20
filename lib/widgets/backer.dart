import 'package:flutter/cupertino.dart';

import '../constants.dart';
import '../utils/extensions/context_extensions.dart';

class Backer extends StatelessWidget {
  const Backer({
    super.key,
    required this.text,
    required this.color,
    required this.backgroundColor,
  });

  final String text;
  final Color backgroundColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      WidgetSpan(
        child: Transform(
          transform: Matrix4.skewX(-0.2),
          alignment: Alignment.bottomLeft,
          child: Transform.translate(
            offset: const Offset(-1, 0),
            child: Container(
              color: backgroundColor,
              padding: const EdgeInsets.only(left: 1),
              child: Transform.translate(
                offset: const Offset(-1, 0),
                child: RichText(
                  // WidgetSpan already scales its child.
                  textScaler: TextScaler.noScaling,
                  text: TextSpan(
                    text: ' $text ',
                    style: context.textTheme.bodyMedium!.copyWith(
                      color: color,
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
}
