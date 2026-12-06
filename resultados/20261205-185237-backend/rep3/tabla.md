| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 0.6 | 1721.8 | 1973.6 | 0 | 0 % | 0.017 |
| medio | 8 | 2.4 | 1686.0 | 1928.3 | 0 | 0 % | 0.017 |
| alto | 16 | 4.7 | 1716.5 | 1976.0 | 0 | 0 % | 0.017 |
| estres | 16 → 48 | 12.0 | 1832.1 | 2589.8 | 0 | 0 % | 0.017 |

Latencias de arriba: procesamiento completo (POST /api/procesamientos + descarga del resultado).

| Nivel | HTTP procesar mediana / p95 (ms) | Descarga mediana (ms) | Solicitud–usuario–resultado | JPEG válido | Igual a la referencia | Aislamiento entre cuentas |
|---|---|---|---|---|---|---|
| bajo | 870.4 / 963.2 | 837.1 | 100 % | 100 % | 100 % | 100 % |
| medio | 872.4 / 1064.6 | 820.3 | 100 % | 100 % | 100 % | 100 % |
| alto | 867.8 / 1072.6 | 830.9 | 100 % | 100 % | 100 % | 100 % |
| estres | 1052.9 / 1783.9 | 810.1 | 100 % | 100 % | 100 % | 100 % |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 1057.9 ms, sin reiniciar el servicio.
