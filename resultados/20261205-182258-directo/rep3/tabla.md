| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 78.0 | 12.3 | 14.5 | 0 | 0 % | 0.239 |
| medio | 8 | 126.8 | 30.2 | 51.2 | 0 | 0 % | 0.276 |
| alto | 16 | 120.5 | 48.4 | 122.6 | 1391 | 0 % | 0.278 |
| estres | 16 → 48 | 73.9 | 97.5 | 298.5 | 13932 | 0 % | 0.279 |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 19.6 ms, sin reiniciar el servicio.
