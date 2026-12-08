import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferencias = await SharedPreferences.getInstance();
  if (!AppConfig.usarDatosFalsos) {
    // Realtime sigue abierto en segundo plano: así llegan las notificaciones del sistema
    // con la app minimizada (por defecto se cortaba apenas se pausaba).
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
      realtimeLifecycleOptions: const RealtimeLifecycleOptions.manual(),
    );
  }
  runApp(ProviderScope(
    overrides: [preferenciasProvider.overrideWithValue(preferencias)],
    child: const UpsglamApp(),
  ));
}
