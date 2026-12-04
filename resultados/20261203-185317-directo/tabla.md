| Nivel | Usuarios | Procesadas/s | Mediana (ms) | p95 (ms) | Rechazos 503 | Errores | Kernel (ms) |
|---|---|---|---|---|---|---|---|
| bajo | 2 | 83.6 | 11.6 | 12.7 | 0 | 0 % | 0.239 |
| medio | 8 | 135.8 | 28.0 | 46.9 | 0 | 0 % | 0.274 |
| alto | 16 | 126.2 | 45.9 | 113.0 | 1375 | 0 % | 0.275 |
| estres | 16 → 48 | 79.9 | 93.0 | 284.3 | 14697 | 0 % | 0.278 |

Recuperación después del estrés (2 usuarios, 1 min): 100 % de respuestas 200, p95 = 18.5 ms, sin reiniciar el servicio.
