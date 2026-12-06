| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 75.7 | 12.7 | 14.7 | 0 | 0 % | 0.239 |
| medio | 8 | 127.7 | 29.9 | 51.1 | 0 | 0 % | 0.277 |
| alto | 16 | 122.1 | 47.3 | 121.5 | 1303 | 0 % | 0.279 |
| estres | 16 → 48 | 72.8 | 103.0 | 311.2 | 13262 | 0 % | 0.281 |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 23.1 ms, sin reiniciar el servicio.
