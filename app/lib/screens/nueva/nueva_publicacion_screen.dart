import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_config.dart';
import '../../controllers/editor_controller.dart';
import '../../l10n/generado/app_localizations.dart';
import '../../routes/app_routes.dart';
import '../../utils/constants/app_colores.dart';
import '../../utils/pantalla.dart';

/// Pantalla 3: elegir la foto de la galería o tomarla con la cámara.
class NuevaPublicacionScreen extends ConsumerWidget {
  const NuevaPublicacionScreen({super.key});

  Future<void> _elegir(BuildContext context, WidgetRef ref, ImageSource origen) async {
    // image_picker ya la entrega con el lado mayor en 4096 px: casi nunca llega un 413.
    final x = await ImagePicker().pickImage(
      source: origen,
      maxWidth: AppConfig.maxLado.toDouble(),
      maxHeight: AppConfig.maxLado.toDouble(),
      imageQuality: 92,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    ref.read(editorProvider.notifier).elegirFoto(bytes, x.name);
    if (context.mounted) context.push(AppRoutes.filtros);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final foto = ref.watch(editorProvider.select((e) => e.foto));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            tooltip: l.cancelar, icon: const Icon(Icons.close), onPressed: () => context.pop()),
        title: Text(l.navNueva, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: foto == null ? null : () => context.push(AppRoutes.filtros),
            child: Text(l.siguiente, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SafeArea(
        child: DisposicionFoto(
            foto: AspectRatio(
              aspectRatio: 1,
              child: foto != null
                  ? Image.memory(foto, fit: BoxFit.cover, gaplessPlayback: true)
                  : ColoredBox(
                      color: context.fondoSuave,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 10,
                        children: [
                          Icon(Icons.photo_library_outlined,
                              size: 56, color: context.textoSecundario),
                          Text(l.eligeFoto,
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600,
                                  color: context.textoSecundario)),
                        ],
                      ),
                    ),
            ),
          controles: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _elegir(context, ref, ImageSource.gallery),
                      icon: const Icon(Icons.photo_outlined),
                      label: Text(l.galeria),
                    ),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        shape:
                            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => context.push(AppRoutes.camara),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l.camara),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Text(l.limitesFoto(AppConfig.maxMb, AppConfig.maxLado),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: context.textoSecundario)),
            ),
          ],
        ),
      ),
    );
  }
}
