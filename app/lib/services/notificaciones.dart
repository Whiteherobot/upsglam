import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notificaciones del sistema (la bandeja de Android/iOS), como cualquier app.
abstract class Notificador {
  /// Pide permiso (Android 13+/iOS) y registra qué hacer al tocar una notificación.
  Future<void> iniciar(void Function(String ruta) alTocar);
  Future<void> mostrar({required int id, required String titulo, required String cuerpo, String? ruta});
}

class NotificadorSistema implements Notificador {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _listo = false;

  static const _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      'actividad',
      'Actividad',
      channelDescription: 'Likes, comentarios y nuevos seguidores',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<void> iniciar(void Function(String ruta) alTocar) async {
    if (_listo) return;
    _listo = true;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (r) {
        final ruta = r.payload;
        if (ruta != null && ruta.isNotEmpty) alTocar(ruta);
      },
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    // Si la app se abrió tocando una notificación, ir a lo que avisaba.
    final inicio = await _plugin.getNotificationAppLaunchDetails();
    final ruta = inicio?.notificationResponse?.payload;
    if ((inicio?.didNotificationLaunchApp ?? false) && ruta != null && ruta.isNotEmpty) {
      alTocar(ruta);
    }
  }

  @override
  Future<void> mostrar({required int id, required String titulo, required String cuerpo, String? ruta}) =>
      _plugin.show(id: id, title: titulo, body: cuerpo, notificationDetails: _detalles, payload: ruta);
}

/// Web, escritorio y pruebas: no hay bandeja del sistema.
class NotificadorNulo implements Notificador {
  const NotificadorNulo();
  @override
  Future<void> iniciar(void Function(String ruta) alTocar) async {}
  @override
  Future<void> mostrar({required int id, required String titulo, required String cuerpo, String? ruta}) async {}
}

bool get notificacionesDelSistemaDisponibles => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
