import 'package:flutter/widgets.dart';

extension CodDisplayText on BuildContext {
  /// Titles in Arabic use Noto Naskh Arabic first, then Newsreader for the Latin letters and figures (`.app.ar {--display}`).
  TextStyle display(TextStyle style) => Localizations.localeOf(this).languageCode == 'ar'
      ? style.copyWith(fontFamily: 'Noto Naskh Arabic', fontFamilyFallback: const ['Newsreader', 'IBM Plex Sans Arabic'])
      : style;
}
