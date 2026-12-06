| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 0.6 | 1686.1 | 1831.9 | 0 | 0 % | 0.017 |
| medio | 8 | 2.4 | 1686.9 | 1927.6 | 0 | 0 % | 0.017 |
| alto | 16 | 4.6 | 1729.4 | 2358.2 | 0 | 0 % | 0.017 |
| estres | 16 → 48 | 12.0 | 1822.8 | 2526.9 | 0 | 0 % | 0.017 |

Latencias de arriba: procesamiento completo (POST /api/procesamientos + descarga del resultado).

| Nivel | HTTP procesar mediana / p95 (ms) | Descarga mediana (ms) | Solicitud–usuario–resultado | JPEG válido | Igual a la referencia | Aislamiento entre cuentas |
|---|---|---|---|---|---|---|
| bajo | 880.8 / 1034.4 | 819.5 | 100 % | 100 % | 100 % | 100 % |
| medio | 869.4 / 1043.9 | 810.8 | 100 % | 100 % | 100 % | 100 % |
| alto | 873.2 / 1434.1 | 836.7 | 100 % | 100 % | 100 % | 100 % |
| estres | 1045.3 / 1705.0 | 826.4 | 100 % | 100 % | 100 % | 100 % |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 1034.2 ms, sin reiniciar el servicio.
