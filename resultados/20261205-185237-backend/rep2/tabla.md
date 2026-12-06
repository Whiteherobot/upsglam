| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 0.6 | 1742.8 | 1996.1 | 0 | 0 % | 0.017 |
| medio | 8 | 2.4 | 1735.8 | 1920.4 | 0 | 0 % | 0.017 |
| alto | 16 | 4.8 | 1699.8 | 1923.0 | 0 | 0 % | 0.017 |
| estres | 16 → 48 | 11.7 | 1828.4 | 2730.5 | 0 | 0 % | 0.017 |

Latencias de arriba: procesamiento completo (POST /api/procesamientos + descarga del resultado).

| Nivel | HTTP procesar mediana / p95 (ms) | Descarga mediana (ms) | Solicitud–usuario–resultado | JPEG válido | Igual a la referencia | Aislamiento entre cuentas |
|---|---|---|---|---|---|---|
| bajo | 868.9 / 1323.0 | 813.5 | 100 % | 100 % | 100 % | 100 % |
| medio | 865.6 / 1019.6 | 875.7 | 100 % | 100 % | 100 % | 100 % |
| alto | 857.6 / 1043.0 | 825.5 | 100 % | 100 % | 100 % | 100 % |
| estres | 1024.1 / 1924.4 | 819.5 | 100 % | 100 % | 100 % | 100 % |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 964.0 ms, sin reiniciar el servicio.
