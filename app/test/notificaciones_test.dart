import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/controllers/notificaciones_controller.dart';
import 'package:upsglam/models/actividad.dart';
import 'package:upsglam/models/perfil.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/services/auth_servicio.dart';
import 'package:upsglam/services/notificaciones.dart';
import 'package:upsglam/services/repositorio_falso.dart';

class _Notificador implements Notificador {
  final mostradas = <(String, String, String?)>[];
  @override
  Future<void> iniciar(void Function(String ruta) alTocar) async {}
  @override
  Future<void> mostrar({required int id, required String titulo, required String cuerpo, String? ruta}) async =>
      mostradas.add((titulo, cuerpo, ruta));
}

class _Repo extends RepositorioFalso {
  _Repo() : super(latencia: Duration.zero);
  final avisos = <Actividad>[];
  @override
  Future<List<Actividad>> actividad() async => List.of(avisos);
}

void main() {
  test('un like nuevo de otra persona sale una sola vez en la bandeja del sistema', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _Repo();
    final auth = AuthFalso();
    await auth.iniciarSesion('yo@est.ups.edu.ec', 'contrasena123');
    final notif = _Notificador();
    final c = ProviderContainer(overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      repositorioProvider.overrideWithValue(repo),
      authProvider.overrideWithValue(auth),
      notificadorProvider.overrideWithValue(notif),
    ]);
    addTearDown(c.dispose);
    final sub = c.listen(avisosSistemaProvider, (_, _) {});
    addTearDown(sub.close);

    // Aviso viejo (antes de entrar): no debe notificarse.
    const sofia = Perfil(id: 'u-sofia', usuario: 'sofia.vera', nombre: 'Sofía Vera');
    repo.avisos.add(Actividad(
        id: 'viejo', tipo: TipoActividad.like, fecha: DateTime.utc(2020), autor: sofia, publicacionId: 'p1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    repo.avisos.add(Actividad(
        id: 'nuevo',
        tipo: TipoActividad.like,
        fecha: DateTime.now().toUtc().add(const Duration(seconds: 1)),
        autor: sofia,
        publicacionId: 'p1'));
    repo.cambios.add('likes');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(notif.mostradas, [('sofia.vera', 'le dio me gusta a tu publicación.', '/publicacion/p1')]);

    // Otro aviso de Realtime sin novedades: no repite.
    repo.cambios.add('likes');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(notif.mostradas, hasLength(1));
  });
}
