import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upsglam/controllers/camara_controller.dart';
import 'package:upsglam/controllers/editor_controller.dart';
import 'package:upsglam/models/error_api.dart';
import 'package:upsglam/providers/app_providers.dart';
import 'package:upsglam/screens/camara/camara_screen.dart';
import 'package:upsglam/services/repositorio_falso.dart';
import 'package:upsglam/utils/fotogramas.dart';

import 'ayudas.dart';

/// Repositorio falso cuyo GPU sí devuelve vistas previas (o falla, según `error`).
class _RepoConGpu extends RepositorioFalso {
  _RepoConGpu() : super(latencia: Duration.zero);
  ErrorApi? error;
  int llamadas = 0;

  @override
  Future<Map<String, Uint8List>> vistasPrevias(
    List<int> bytes,
    String nombreArchivo,
  ) async {
    llamadas++;
    final e = error;
    if (e != null) throw e;
    return {
      for (final c in CamaraController.claves.skip(1)) c: fotoDePrueba(lado: 8),
    };
  }
}

Future<ProviderContainer> _contenedor(RepositorioFalso repo) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      repositorioProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(c.dispose);
  // autoDispose: se mantiene vivo mientras dure la prueba.
  c.listen(camaraProvider, (_, _) {});
  return c;
}

void main() {
  group('CamaraController (modo híbrido)', () {
    test('las miniaturas pasan a ser las del GPU', () async {
      final repo = _RepoConGpu();
      final c = await _contenedor(repo);
      await c.read(camaraProvider.notifier).enviarFotograma(fotoDePrueba());
      final e = c.read(camaraProvider);
      expect(e.gpu, EstadoGpu.enVivo);
      expect(e.previasGpu.keys, containsAll(['ups', 'neon', 'media']));
      expect(e.latenciaMs, isNotNull);
    });

    test(
      'sin endpoint del GPU sigue con la aproximación y reintenta a los 10 s',
      () async {
        final repo = _RepoConGpu()
          ..error = const ErrorApi(
            TipoError.desconocido,
            codigoHttp: 502,
            codigo: 'gpu_fallo',
          );
        final c = await _contenedor(repo);
        final ctrl = c.read(camaraProvider.notifier);
        await ctrl.enviarFotograma(fotoDePrueba());
        expect(c.read(camaraProvider).gpu, EstadoGpu.noDisponible);
        final ahora = DateTime.now();
        expect(
          ctrl.quiereFotograma(ahora.add(const Duration(seconds: 2))),
          isFalse,
        );
        expect(
          ctrl.quiereFotograma(ahora.add(const Duration(seconds: 11))),
          isTrue,
        );

        // Cuando Michael sube el endpoint, se recupera solo.
        repo.error = null;
        await ctrl.enviarFotograma(fotoDePrueba());
        expect(c.read(camaraProvider).gpu, EstadoGpu.enVivo);
      },
    );

    test(
      'con el GPU en vivo pide un fotograma cada 1,5 s, nunca dos a la vez',
      () async {
        final repo = _RepoConGpu();
        final c = await _contenedor(repo);
        final ctrl = c.read(camaraProvider.notifier);
        expect(ctrl.quiereFotograma(), isTrue);
        final envio = ctrl.enviarFotograma(fotoDePrueba());
        expect(ctrl.quiereFotograma(), isFalse, reason: 'ya hay uno en vuelo');
        await ctrl.enviarFotograma(fotoDePrueba()); // se ignora
        await envio;
        expect(repo.llamadas, 1);
        final ahora = DateTime.now();
        expect(
          ctrl.quiereFotograma(ahora.add(const Duration(milliseconds: 500))),
          isFalse,
        );
        expect(
          ctrl.quiereFotograma(ahora.add(const Duration(milliseconds: 1600))),
          isTrue,
        );
      },
    );

    test('datos falsos (mapa vacío) cuentan como GPU no disponible', () async {
      final c = await _contenedor(RepositorioFalso(latencia: Duration.zero));
      await c.read(camaraProvider.notifier).enviarFotograma(fotoDePrueba());
      expect(c.read(camaraProvider).gpu, EstadoGpu.noDisponible);
    });
  });

  test(
    'un fotograma BGRA horizontal sale en JPEG de 256 px y vertical',
    () async {
      // 512×288 BGRA: rojo puro. Rotado 90° debe quedar 144×256.
      const w = 512, h = 288;
      final bytes = Uint8List(w * h * 4);
      for (var i = 0; i < bytes.length; i += 4) {
        bytes[i + 2] = 255; // R
        bytes[i + 3] = 255;
      }
      final jpeg = await fotogramaAJpeg(
        FotogramaCrudo(
          ancho: w,
          alto: h,
          bgra: true,
          planos: [PlanoCrudo(bytes, w * 4, 4)],
          rotacion: 90,
        ),
      );
      final im = img.decodeJpg(jpeg)!;
      expect((im.width, im.height), (144, 256));
      final p = im.getPixel(70, 120);
      expect(p.r, greaterThan(200));
      expect(p.b, lessThan(60));
    },
  );

  testWidgets(
    'deslizar el feed a la derecha abre la cámara; disparar lleva al editor con el filtro',
    (tester) async {
      telefonoAlto(tester);
      final (_, contenedor) = await abrirApp(tester);
      await entrar(tester);

      await tester.fling(
        find.byType(Scaffold).first,
        const Offset(300, 0),
        1000,
      );
      // pump fijo: mientras no responde el GPU las burbujas giran y pumpAndSettle no acaba.
      await tester.pump(const Duration(milliseconds: 400));
      // Sin cámara en las pruebas: imagen de prueba generada en otro isolate.
      // Son dos pasos (foto y miniatura), y cada uno necesita tiempo real para el isolate.
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 800)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.byType(CamaraScreen), findsOneWidget);
      expect(find.text('Sin cámara: imagen de prueba'), findsOneWidget);
      expect(find.text('Graduación UPS'), findsOneWidget);

      // Deslizar el carrusel hasta el último filtro: Neón.
      final ancho =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      await tester.drag(find.byType(PageView), Offset(-ancho * 0.2 * 8, 0));
      await tester.pumpAndSettle();
      expect(find.text('Neón'), findsOneWidget);
      expect(contenedor.read(camaraProvider).filtro, 'neon');

      // Tocar la burbuja del centro (dentro del aro) toma la foto.
      // El repositorio falso escribe la foto en un archivo: el toque corre con tiempo real.
      await tester.runAsync(() async {
        await tester.tap(find.bySemanticsLabel('Tomar foto con Neón'));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.byKey(const Key('boton-siguiente')), findsOneWidget, reason: 'abrió el editor');
      final ed = contenedor.read(editorProvider);
      expect(ed.foto, isNotNull);
      expect(ed.filtro, 'neon');
      // Ya se mandó al GPU sin tocar "Aplicar": en la cámara el filtro ya estaba elegido.
      expect(ed.fase, FaseEditor.listo);
      // El carrusel del editor abre en el filtro elegido, no en "Original".
      final x = tester.getCenter(find.text('Neón')).dx;
      expect(x, inInclusiveRange(0, ancho));
    },
  );
}
