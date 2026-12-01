import 'package:aasha_saathi/localization/strings_en.dart';
import 'package:aasha_saathi/localization/strings_hi.dart';
import 'package:aasha_saathi/localization/strings_te.dart';
import 'package:aasha_saathi/models/models.dart';

/// Central lookup. To add a language: add a strings file, an [AppLanguage]
/// value and one entry here.
class Strings {
  const Strings(this.language);
  final AppLanguage language;

  static const Map<AppLanguage, Map<String, String>> tables = {
    AppLanguage.en: englishStrings,
    AppLanguage.hi: hindiStrings,
    AppLanguage.te: teluguStrings,
  };

  String call(String key, [Map<String, String> params = const {}]) {
    var text = tables[language]![key] ?? englishStrings[key] ?? key;
    // Single pass, so user text containing braces is never substituted again.
    return text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => params[m.group(1)] ?? m.group(0)!);
  }

  String address(GreetingStyle style, String name) => switch (style) {
    GreetingStyle.amma => call('addrAmma'),
    GreetingStyle.nanna => call('addrNanna'),
    GreetingStyle.byName => name.trim().isEmpty ? '' : call('addrName', {'name': name.trim()}),
  };

  String greeting(GreetingStyle style, String name, DateTime now) {
    final String key;
    if (now.hour >= 4 && now.hour < 12) {
      key = switch (style) {
        GreetingStyle.amma => 'greet_morning',
        GreetingStyle.nanna => 'greet_morning_m',
        GreetingStyle.byName => 'greet_morning_n',
      };
    } else {
      key = now.hour >= 16 || now.hour < 4 ? 'greet_evening' : 'greet_day';
    }
    return call(key, {'address': address(style, name)});
  }
}
