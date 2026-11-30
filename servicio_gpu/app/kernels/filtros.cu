// Kernels de UPSGlam. Imagen RGB uint8 intercalada (R,G,B por píxel), fila por fila.
// Un hilo calcula un píxel de salida. Bloques 2D (16x16) y grid 2D que cubre ancho x alto.
// Los bordes se tratan con "clamp": un vecino fuera de la imagen toma el píxel más cercano.

#define MAX_K 15

// La máscara se sube una vez por solicitud a memoria constante: todos los hilos de un warp
// leen el mismo coeficiente a la vez y la caché constante lo sirve con un solo acceso.
__constant__ float c_mascara[MAX_K * MAX_K];

__device__ __forceinline__ int limitar(int v, int lo, int hi) {
    return v < lo ? lo : (v > hi ? hi : v);
}

__device__ __forceinline__ unsigned char a_byte(float v) {
    return (unsigned char)(fminf(fmaxf(v, 0.0f), 255.0f) + 0.5f);
}

// Luminancia BT.601 del píxel (x, y), con los bordes ya limitados.
__device__ __forceinline__ float luminancia(const unsigned char *img, int x, int y, int ancho) {
    const unsigned char *p = img + 3 * (y * ancho + x);
    return 0.299f * p[0] + 0.587f * p[1] + 0.114f * p[2];
}

// Media, nitidez y relieve: convolución k x k por canal con la máscara de memoria constante.
// sesgo se suma al final (el relieve usa 128 para centrar en gris).
__global__ void convolucion_rgb(const unsigned char *entrada, unsigned char *salida,
                                int ancho, int alto, int k, float sesgo) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;  // hilos sobrantes del último bloque

    int radio = k / 2;
    float r = 0.0f, g = 0.0f, b = 0.0f;
    for (int i = 0; i < k; i++) {
        int yy = limitar(y + i - radio, 0, alto - 1);
        for (int j = 0; j < k; j++) {
            int xx = limitar(x + j - radio, 0, ancho - 1);
            const unsigned char *p = entrada + 3 * (yy * ancho + xx);
            float m = c_mascara[i * k + j];
            r += m * p[0];
            g += m * p[1];
            b += m * p[2];
        }
    }
    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = a_byte(r + sesgo);
    q[1] = a_byte(g + sesgo);
    q[2] = a_byte(b + sesgo);
}

// Laplaciano sobre la luminancia: |L| * ganancia, bordes blancos sobre negro.
__global__ void laplaciano_gris(const unsigned char *entrada, unsigned char *salida,
                                int ancho, int alto, float ganancia) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;

    int xi = limitar(x - 1, 0, ancho - 1), xd = limitar(x + 1, 0, ancho - 1);
    int ya = limitar(y - 1, 0, alto - 1), yb = limitar(y + 1, 0, alto - 1);
    float l = luminancia(entrada, x, ya, ancho) + luminancia(entrada, x, yb, ancho)
            + luminancia(entrada, xi, y, ancho) + luminancia(entrada, xd, y, ancho)
            - 4.0f * luminancia(entrada, x, y, ancho);
    unsigned char v = a_byte(fabsf(l) * ganancia);
    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = v; q[1] = v; q[2] = v;
}

// Sobel: magnitud del gradiente de la luminancia, sqrt(Gx^2 + Gy^2) * ganancia.
__global__ void sobel(const unsigned char *entrada, unsigned char *salida,
                      int ancho, int alto, float ganancia) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;

    int xi = limitar(x - 1, 0, ancho - 1), xd = limitar(x + 1, 0, ancho - 1);
    int ya = limitar(y - 1, 0, alto - 1), yb = limitar(y + 1, 0, alto - 1);
    float a = luminancia(entrada, xi, ya, ancho), b = luminancia(entrada, x, ya, ancho),
          c = luminancia(entrada, xd, ya, ancho), d = luminancia(entrada, xi, y, ancho),
          f = luminancia(entrada, xd, y, ancho),  g = luminancia(entrada, xi, yb, ancho),
          h = luminancia(entrada, x, yb, ancho),  i = luminancia(entrada, xd, yb, ancho);
    float gx = (c + 2.0f * f + i) - (a + 2.0f * d + g);
    float gy = (g + 2.0f * h + i) - (a + 2.0f * b + c);
    unsigned char v = a_byte(sqrtf(gx * gx + gy * gy) * ganancia);
    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = v; q[1] = v; q[2] = v;
}

// Efecto UPS: duotono azul UPS (sombras) -> amarillo UPS (luces), viñeta y el sello "UPS"
// compuesto en la GPU. logo es una máscara alfa (0-255) de logo_ancho x logo_alto que se pega
// con su esquina superior izquierda en (logo_x, logo_y).
__global__ void efecto_ups(const unsigned char *entrada, unsigned char *salida,
                           int ancho, int alto, float intensidad,
                           const unsigned char *logo, int logo_ancho, int logo_alto,
                           int logo_x, int logo_y) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;

    const unsigned char *p = entrada + 3 * (y * ancho + x);
    float t = luminancia(entrada, x, y, ancho) / 255.0f;
    t = t * t * (3.0f - 2.0f * t);  // curva S: más contraste

    // Azul UPS #002F6C y amarillo UPS #FDB913.
    float dr = 0.0f + t * 253.0f, dg = 47.0f + t * (185.0f - 47.0f), db = 108.0f + t * (19.0f - 108.0f);
    float r = p[0] + intensidad * (dr - p[0]);
    float g = p[1] + intensidad * (dg - p[1]);
    float b = p[2] + intensidad * (db - p[2]);

    // Viñeta: oscurece hacia las esquinas según la distancia normalizada al centro.
    float nx = (x - 0.5f * ancho) / (0.5f * ancho), ny = (y - 0.5f * alto) / (0.5f * alto);
    float v = 1.0f - 0.35f * intensidad * fminf(1.0f, 0.5f * (nx * nx + ny * ny));
    r *= v; g *= v; b *= v;

    // Sello: blanco con la transparencia de la máscara.
    int lx = x - logo_x, ly = y - logo_y;
    if (lx >= 0 && ly >= 0 && lx < logo_ancho && ly < logo_alto) {
        float a = 0.9f * logo[ly * logo_ancho + lx] / 255.0f;
        r += a * (255.0f - r); g += a * (255.0f - g); b += a * (255.0f - b);
    }

    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = a_byte(r); q[1] = a_byte(g); q[2] = a_byte(b);
}
