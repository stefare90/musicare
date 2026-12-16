import 'package:flutter/widgets.dart';
import 'package:locale_names/locale_names.dart';

extension LanguageLabelBuildContext on BuildContext {
  String languageLabel(String code) {
    final languageCode = code.split(RegExp(r'[-_]')).first;
    final locale = Locale.fromSubtags(languageCode: languageCode);
    final name = locale.displayLanguageIn(Localizations.localeOf(this));
    return name.isEmpty ? code.toUpperCase() : name;
  }
}
