import 'package:flutter_test/flutter_test.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/services/repositorio_falso.dart';

void main() {
  late RepositorioFalso repo;
  setUp(() => repo = RepositorioFalso(latencia: Duration.zero));

  test('procesar → publicar → borrar: el historial se queda', () async {
    final proc = await repo.procesar(
        bytes: [1, 2, 3], nombreArchivo: 'f.jpg', filtro: 'ups', nivel: 'alto');
    expect(proc.metricas!.bloque, [16, 16, 1]);
    expect(proc.metricas!.hilosTotales, greaterThanOrEqualTo(proc.metricas!.pixeles));

    final pub = await repo.publicar(procesamientoId: proc.id, descripcion: 'hola');
    expect((await repo.feed()).first.id, pub.id);

    await repo.eliminarPublicacion(pub.id);
    expect((await repo.feed()).any((p) => p.id == pub.id), isFalse);
    expect((await repo.historial()).single.id, proc.id);
  });

  test('like no se duplica y comentar suma al contador', () async {
    final id = (await repo.feed())[1].id; // sin comentarios de ejemplo
    final antes = (await repo.feed())[1].likes;
    await repo.darLike(id);
    await repo.darLike(id);
    expect((await repo.feed())[1].likes, antes + 1);
    await repo.comentar(id, 'buena');
    expect((await repo.comentarios(id)).single.texto, 'buena');
  });

  test('filtro inexistente da 422 como el servicio', () async {
    expect(
        () => repo.procesar(bytes: [1], nombreArchivo: 'f', filtro: 'acuarela', nivel: 'medio'),
        throwsA(isA<ErrorApi>().having((e) => e.codigoHttp, 'http', 422)));
  });

  test('fallarCon simula los estados de error de la maqueta', () async {
    repo.fallarCon = TipoError.colaLlena;
    expect(() => repo.feed(), throwsA(isA<ErrorApi>()));
  });
}
