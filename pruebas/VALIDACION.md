# Validación funcional

Cada prueba con entradas, pasos, resultado esperado, obtenido y evidencia. Las evidencias van en
`resultados/validacion/` con el número de la prueba en el nombre (`V05-celular-A.jpg`, `V05-celular-B.jpg`).
Servidor: laptop de Michael ([DESPLIEGUE.md](../DESPLIEGUE.md)). Cliente: APK en dos Android distintos al servidor.

**Estado:** ✅ pasó · ❌ falló (se deja escrito, no se borra) · ⏳ pendiente

| # | Prueba | Entradas | Pasos | Esperado | Obtenido | Evidencia | Estado |
|---|---|---|---|---|---|---|---|
| V01 | Filtros: resultado conocido | Imágenes pequeñas sintéticas | `pytest -q pruebas` | Cada filtro coincide con su referencia NumPy (≤1 nivel en convolución, ≤2 en efectos) | | Salida de pytest | ⏳ |
| V02 | Graduación UPS | Foto representativa, nivel bajo, medio y alto | Procesar desde la app | Confeti y birretes solo en la región del efecto; la mezcla respeta el tono de la foto | | 3 capturas | ⏳ |
| V03 | Uso real de la GPU | Una foto, un filtro | Procesar y buscar su `id` en `logs_servicio_gpu.txt` | El log trae ese `id` con kernels, bloque, grid y `kernel_ms`; coincide con el historial | | Captura del historial + línea del log | ⏳ |
| V04 | Flujo completo | Cuenta `morocho` | Login → elegir foto → filtro → procesar → ver → guardar en galería → publicar → verla en el feed | Cada paso funciona y la publicación aparece con sus métricas GPU | | Video corto o capturas por paso | ⏳ |
| V05 | Aislamiento a la vez | Dos cuentas, dos fotos distintas, celulares A y B | Pulsar "procesar" en los dos al mismo tiempo | Cada uno recibe **su** foto con su filtro; ninguno ve el resultado del otro en su historial | | Capturas de A y B + historial de cada uno | ⏳ |
| V06 | Aislamiento automático | `cuentas.json` con dos cuentas | Campaña k6 por backend | `aislamiento_entre_usuarios` y `verificacion_usuario_resultado` al 100 % | | `resultados/*-backend/rep*/tabla.md` | ⏳ |
| V07 | Archivo no válido | Un PDF renombrado a `.jpg` | Subirlo | 415 `no_es_imagen` con mensaje claro; el servicio sigue vivo | | Captura + `GET /api/salud` | ⏳ |
| V08 | Imagen sobre el límite | Imagen de más de 4096 px de lado | Subirla | 413 `imagen_muy_grande` y la app ofrece reducirla | | Captura | ⏳ |
| V09 | Filtro o nivel no permitido | `filtro=xyz`, `nivel=maximo` | `curl` al backend con token | 422 con la lista de `permitidos` | | Salida de curl | ⏳ |
| V10 | Permisos sobre publicaciones | Cuenta B sobre una publicación de A | Intentar editar o borrar | 403 `no_permitido`; en la app no aparece la opción | | Captura + curl | ⏳ |
| V11 | Likes y comentarios en vivo | Celulares A y B en la misma publicación | B da like y comenta | A ve el contador y el comentario sin recargar | | Video corto de los dos celulares | ⏳ |
| V12 | Historial y métricas | Cuenta `morocho` | Abrir el historial | Cada procesamiento muestra filtro, estado, bloque, grid, hilos y tiempos | | Captura | ⏳ |
| V13 | Recuperación tras un fallo | Una solicitud inválida (V07) y luego una válida | Enviar las dos seguidas | La primera falla con su error y no figura como éxito; la segunda se procesa bien | | Capturas | ⏳ |
| V14 | Recuperación tras el estrés | Campaña k6 nivel estrés | Ver la fase de recuperación | `ok_recuperacion` > 99 % sin reiniciar el servicio | | `estres.txt` | ⏳ |
| V15 | Demo desde otro dispositivo | APK release en un celular | Conectarse al servidor por el túnel | La app funciona contra el servidor con GPU desde otra red | | Captura con la URL del servidor | ⏳ |

## Comandos de apoyo (V09 y V10)

```bash
TOKEN=<JWT de la cuenta>   # se ve en la app en modo debug o con el login de Supabase
API=https://<túnel>.trycloudflare.com
curl -s -X POST "$API/api/procesamientos" -H "Authorization: Bearer $TOKEN" \
  -F imagen=@pruebas/k6/foto_backend.jpg -F filtro=xyz -F nivel=medio
curl -s -X DELETE "$API/api/publicaciones/<id de una publicación ajena>" -H "Authorization: Bearer $TOKEN" -w '\n%{http_code}\n'
```
