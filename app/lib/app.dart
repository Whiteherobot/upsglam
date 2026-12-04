import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/tema.dart';
import 'l10n/generado/app_localizations.dart';
import 'providers/app_providers.dart';
import 'routes/router.dart';

class UpsglamApp extends ConsumerWidget {
  const UpsglamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'UPSGlam',
      debugShowCheckedModeBanner: false,
      theme: temaUpsglam(),
      darkTheme: temaOscuro(),
      themeMode: ref.watch(temaProvider),
      routerConfig: ref.watch(routerProvider),
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
