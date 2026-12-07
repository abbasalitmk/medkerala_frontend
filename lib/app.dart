import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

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

/// Enables smooth mouse, trackpad, touch, and stylus scrolling on Web, Desktop, and Mobile.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.unknown,
      };
}

class MedKeralaApp extends ConsumerStatefulWidget {
  const MedKeralaApp({super.key});

  @override
  ConsumerState<MedKeralaApp> createState() => _MedKeralaAppState();
}

class _MedKeralaAppState extends ConsumerState<MedKeralaApp> {
  static final ThemeData _lightTheme = AppTheme.light();
  static final ThemeData _darkTheme = AppTheme.dark();

  bool _pushInitialized = false;

  void _initPushIfReady(SessionState session) {
    if (session.isAuthenticated && !_pushInitialized) {
      _pushInitialized = true;
      final router = ref.read(appRouterProvider);
      unawaited(
        ref.read(pushServiceProvider).initialize(
              onNavigate: (route) => router.push(route),
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final router = ref.watch(appRouterProvider);

    ref.listen<SessionState>(sessionProvider, (_, next) {
      _initPushIfReady(next);
    });
    _initPushIfReady(ref.read(sessionProvider));

    return MaterialApp.router(
      title: 'Med Kerala',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: _lightTheme,
      darkTheme: _darkTheme,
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
