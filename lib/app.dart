import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/core/l10n/app_localizations.dart';
import 'package:medkerala/core/l10n/locale_provider.dart';
import 'package:medkerala/core/network/offline_banner.dart';
import 'package:medkerala/core/push/push_service.dart';
import 'package:medkerala/core/router/app_router.dart';
import 'package:medkerala/core/router/session_provider.dart';
import 'package:medkerala/core/theme/app_theme.dart';

class MedKeralaApp extends ConsumerStatefulWidget {
  const MedKeralaApp({super.key});

  @override
  ConsumerState<MedKeralaApp> createState() => _MedKeralaAppState();
}

class _MedKeralaAppState extends ConsumerState<MedKeralaApp> {
  bool _pushInitialized = false;

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final router = ref.watch(appRouterProvider);
    final session = ref.watch(sessionProvider);

    if (session.isInitialized && session.isAuthenticated && !_pushInitialized) {
      _pushInitialized = true;
      unawaited(
        ref.read(pushServiceProvider).initialize(
              onNavigate: (route) => router.push(route),
            ),
      );
    }

    return MaterialApp.router(
      title: 'Med Kerala',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        return Column(
          children: [
            const OfflineBanner(),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
