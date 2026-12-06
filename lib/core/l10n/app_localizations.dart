import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:medkerala/core/l10n/app_strings.dart';
import 'package:medkerala/core/l10n/strings_en.dart';
import 'package:medkerala/core/l10n/strings_ml.dart';

class AppLocalizations {
  const AppLocalizations(this.locale, this.strings);

  final Locale locale;
  final AppStrings strings;

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ml'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final instance = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    assert(instance != null, 'AppLocalizations not found in widget tree');
    return instance!;
  }

  static AppStrings stringsForLocale(Locale locale) {
    switch (locale.languageCode) {
      case 'ml':
        return const StringsMl();
      case 'en':
      default:
        return const StringsEn();
    }
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return locale.languageCode == 'en' || locale.languageCode == 'ml';
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(
      AppLocalizations(locale, AppLocalizations.stringsForLocale(locale)),
    );
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsContext on BuildContext {
  AppStrings get l10n => AppLocalizations.of(this).strings;
}
