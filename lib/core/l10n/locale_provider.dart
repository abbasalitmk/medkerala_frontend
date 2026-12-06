import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/storage/cache_store.dart';
import 'package:medkerala/core/storage/storage_keys.dart';

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final store = ref.watch(cacheStoreProvider);
    final savedCode = store.getSetting(SettingsKey.localeCode);
    if (savedCode == 'ml') {
      return const Locale('ml');
    }
    return const Locale('en');
  }

  Future<void> setLocale(Locale locale) async {
    final normalized =
        locale.languageCode == 'ml' ? const Locale('ml') : const Locale('en');
    state = normalized;
    await ref
        .read(cacheStoreProvider)
        .putSetting(SettingsKey.localeCode, normalized.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
