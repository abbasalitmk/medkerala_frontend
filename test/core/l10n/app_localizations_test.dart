import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/l10n/strings_en.dart';
import 'package:medkerala/core/l10n/strings_ml.dart';

void main() {
  group('AppLocalizations', () {
    test('delegate loads English and Malayalam strings', () async {
      expect(AppLocalizations.delegate.isSupported(const Locale('en')), isTrue);
      expect(AppLocalizations.delegate.isSupported(const Locale('ml')), isTrue);
      expect(
        AppLocalizations.delegate.isSupported(const Locale('hi')),
        isFalse,
      );

      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final ml = await AppLocalizations.delegate.load(const Locale('ml'));

      expect(en.strings, isA<StringsEn>());
      expect(ml.strings, isA<StringsMl>());
      expect(en.strings.appName, 'Med Kerala');
      expect(ml.strings.appName, 'മെഡ് കേരള');
    });

    test('error codes map to non-empty localized messages', () {
      const codes = <String>[
        'VALIDATION_ERROR',
        'INVALID_STATE_TRANSITION',
        'NOT_ELIGIBLE',
        'NOT_AUTHENTICATED',
        'TOKEN_INVALID',
        'FIREBASE_TOKEN_INVALID',
        'PERMISSION_DENIED',
        'SOS_BLOCKED',
        'ACCOUNT_DISABLED',
        'NOT_FOUND',
        'OFFER_CLOSED',
        'ALREADY_RESPONDED',
        'DUPLICATE',
        'ACTIVE_TRIP_EXISTS',
        'ACTIVE_SOS_EXISTS',
        'UPGRADE_REQUIRED',
        'THROTTLED',
        'SERVER_ERROR',
        'SERVICE_UNAVAILABLE',
        'NETWORK_ERROR',
        'SOME_OTHER_ERROR',
      ];

      const en = StringsEn();
      const ml = StringsMl();

      for (final code in codes) {
        expect(en.messageForErrorCode(code), isNotEmpty);
        expect(ml.messageForErrorCode(code), isNotEmpty);
      }
    });
  });
}
