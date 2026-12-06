| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 77.7 | 12.4 | 14.5 | 0 | 0 % | 0.239 |
| medio | 8 | 123.8 | 30.9 | 52.3 | 0 | 0 % | 0.276 |
| alto | 16 | 120.2 | 48.2 | 124.1 | 1319 | 0 % | 0.278 |
| estres | 16 → 48 | 73.1 | 98.9 | 299.7 | 13846 | 0 % | 0.279 |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 19.1 ms, sin reiniciar el servicio.
