import 'dart:math' as math;

import 'package:benaa_l10n/benaa_l10n.dart';
import 'package:flutter/widgets.dart';

/// Languages written right to left.
const Set<String> _rightToLeft = {'ar'};

/// The tallest result of [measure] over every app language.
///
/// A text box gets this height, so what comes below it stays at the same
/// place in Arabic and English, also when one language needs more lines
/// (large system text) – user 2026-12-08: the logo, the buttons and the
/// cards keep their places when the language changes. All languages use
/// the same font ([BenaaFonts.family]), so the current style measures the
/// other language's text correctly.
double tallestInAppLanguages(
  double Function(AppLocalizations l10n, TextDirection direction) measure,
) {
  var tallest = 0.0;
  for (final locale in AppLocalizations.supportedLocales) {
    final direction = _rightToLeft.contains(locale.languageCode)
        ? TextDirection.rtl
        : TextDirection.ltr;
    tallest = math.max(
      tallest,
      measure(lookupAppLocalizations(locale), direction),
    );
  }
  return tallest;
}

/// Height of [text] laid out centred in [width].
double measureTextHeight(
  String text, {
  required TextStyle? style,
  required double width,
  required TextDirection direction,
  required TextScaler textScaler,
  StrutStyle? strut,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    strutStyle: strut,
    textAlign: TextAlign.center,
    textDirection: direction,
    textScaler: textScaler,
  )..layout(maxWidth: math.max(width, 1));
  final height = painter.height;
  painter.dispose();
  return height;
}

/// [child] in the middle of a box of [height] (see [tallestInAppLanguages]).
class SharedTextBox extends StatelessWidget {
  const SharedTextBox({required this.height, required this.child, super.key});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(child: child),
  );
}
