// Kernels de UPSGlam. Imagen RGB uint8 intercalada (R,G,B por píxel), fila por fila.
// Un hilo calcula un píxel de salida. Bloques 2D (16x16) y grid 2D que cubre ancho x alto.
// Los bordes se tratan con "clamp": un vecino fuera de la imagen toma el píxel más cercano.

#define MAX_K 15
#define MAX_RG 24

// Las máscaras y los pesos se suben una vez por solicitud a memoria constante.
__constant__ float c_mascara[MAX_K * MAX_K];
__constant__ float c_gauss[2 * MAX_RG + 1];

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

__device__ __forceinline__ void gradiente_sobel(const unsigned char *img, int x, int y,
                                                int ancho, int alto, float *gx, float *gy) {
    int xi = limitar(x - 1, 0, ancho - 1), xd = limitar(x + 1, 0, ancho - 1);
    int ya = limitar(y - 1, 0, alto - 1), yb = limitar(y + 1, 0, alto - 1);
    float a = luminancia(img, xi, ya, ancho), b = luminancia(img, x, ya, ancho),
          c = luminancia(img, xd, ya, ancho), d = luminancia(img, xi, y, ancho),
          f = luminancia(img, xd, y, ancho),  g = luminancia(img, xi, yb, ancho),
          h = luminancia(img, x, yb, ancho),  i = luminancia(img, xd, yb, ancho);
    *gx = (c + 2.0f * f + i) - (a + 2.0f * d + g);
    *gy = (g + 2.0f * h + i) - (a + 2.0f * b + c);
}

// Un hilo suma la máscara de su píxel; todos reutilizan los coeficientes constantes.
__global__ void convolucion_rgb(const unsigned char *entrada, unsigned char *salida,
                                int ancho, int alto, int k, float sesgo) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;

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

// Cada hilo calcula un píxel y accede a sus vecinos con clamp.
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

// Un hilo calcula una posición de la convolución horizontal sobre RGB float intercalado.
__global__ void desenfoque_h(const float *entrada, float *salida, int ancho, int alto, int radio) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    float suma[3] = {0.0f, 0.0f, 0.0f};
    for (int i = -radio; i <= radio; i++) {
        int xx = limitar(x + i, 0, ancho - 1);
        const float *p = entrada + 3 * (y * ancho + xx);
        float w = c_gauss[i + MAX_RG];
        suma[0] += w * p[0]; suma[1] += w * p[1]; suma[2] += w * p[2];
    }
    float *q = salida + 3 * (y * ancho + x);
    q[0] = suma[0]; q[1] = suma[1]; q[2] = suma[2];
}

// Un hilo calcula una posición de la convolución vertical sobre RGB float intercalado.
__global__ void desenfoque_v(const float *entrada, float *salida, int ancho, int alto, int radio) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    float suma[3] = {0.0f, 0.0f, 0.0f};
    for (int i = -radio; i <= radio; i++) {
        int yy = limitar(y + i, 0, alto - 1);
        const float *p = entrada + 3 * (yy * ancho + x);
        float w = c_gauss[i + MAX_RG];
        suma[0] += w * p[0]; suma[1] += w * p[1]; suma[2] += w * p[2];
    }
    float *q = salida + 3 * (y * ancho + x);
    q[0] = suma[0]; q[1] = suma[1]; q[2] = suma[2];
}

// Un hilo extrae la halación de un píxel brillante en un buffer RGB float.
__global__ void pelicula_luces(const unsigned char *entrada, float *luces, int ancho, int alto) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    float h = fmaxf(luminancia(entrada, x, y, ancho) / 255.0f - 0.7f, 0.0f);
    float *q = luces + 3 * (y * ancho + x);
    q[0] = h * 255.0f; q[1] = h * 0.35f * 255.0f; q[2] = h * 0.15f * 255.0f;
}

// Cada hilo aplica curva, halo, viñeta y grano determinista al píxel correspondiente.
__global__ void pelicula_compone(const unsigned char *entrada, const float *halo,
                                 unsigned char *salida, int ancho, int alto,
                                 float intensidad, unsigned int semilla) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    const unsigned char *p = entrada + 3 * (y * ancho + x);
    const float *h = halo + 3 * (y * ancho + x);
    unsigned int hash = x * 374761393u + y * 668265263u + semilla * 2246822519u;
    hash = (hash ^ (hash >> 13)) * 1274126177u;
    hash ^= hash >> 16;
    float grano = (hash & 0xFFFFFF) / 16777216.0f - 0.5f;
    float nx = (x - 0.5f * ancho) / (0.5f * ancho);
    float ny = (y - 0.5f * alto) / (0.5f * alto);
    float vi = 1.0f - 0.35f * (nx * nx + ny * ny);
    unsigned char *q = salida + 3 * (y * ancho + x);
    for (int c = 0; c < 3; c++) {
        float original = p[c], v = original / 255.0f;
        v = v * 0.9f + 0.06f;
        if (c == 0) v *= 1.08f;
        if (c == 2) v *= 0.88f;
        float calidez = c == 0 ? 1.0f : (c == 1 ? 0.6f : 0.2f);
        v += 0.25f * (v - v * v) * calidez;
        v += 1.2f * h[c] / 255.0f;
        v *= vi;
        v += 0.1f * grano;
        q[c] = a_byte(original + intensidad * (v * 255.0f - original));
    }
}

// Cada hilo reutiliza el tile del bloque y su halo desde memoria compartida.
__global__ void bilateral_compartida(const unsigned char *entrada, unsigned char *salida,
                                     int ancho, int alto) {
    __shared__ unsigned char tile[24 * 24 * 3];
    const int lado = 24;
    int base_x = blockIdx.x * 16, base_y = blockIdx.y * 16;
    for (int i = threadIdx.y * 16 + threadIdx.x; i < lado * lado; i += 256) {
        int tx = i % lado, ty = i / lado;
        int gx = limitar(base_x + tx - 4, 0, ancho - 1);
        int gy = limitar(base_y + ty - 4, 0, alto - 1);
        const unsigned char *p = entrada + 3 * (gy * ancho + gx);
        tile[3 * i] = p[0]; tile[3 * i + 1] = p[1]; tile[3 * i + 2] = p[2];
    }
    __syncthreads();

    int x = base_x + threadIdx.x, y = base_y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    int centro_i = ((threadIdx.y + 4) * lado + threadIdx.x + 4) * 3;
    float suma[3] = {0.0f, 0.0f, 0.0f}, peso_total = 0.0f;
    for (int dy = -4; dy <= 4; dy++) {
        for (int dx = -4; dx <= 4; dx++) {
            int i = ((threadIdx.y + 4 + dy) * lado + threadIdx.x + 4 + dx) * 3;
            float dr = (float)tile[i] - tile[centro_i];
            float dg = (float)tile[i + 1] - tile[centro_i + 1];
            float db = (float)tile[i + 2] - tile[centro_i + 2];
            float ds = (float)(dx * dx + dy * dy);
            float rango = dr * dr + dg * dg + db * db;
            float peso = expf(-ds / 18.0f - rango / 1800.0f);
            peso_total += peso;
            suma[0] += peso * tile[i]; suma[1] += peso * tile[i + 1];
            suma[2] += peso * tile[i + 2];
        }
    }
    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = a_byte(suma[0] / peso_total);
    q[1] = a_byte(suma[1] / peso_total);
    q[2] = a_byte(suma[2] / peso_total);
}

__device__ __forceinline__ float hash01(int x, int y, unsigned int semilla) {
    unsigned int hash = (unsigned int)x * 374761393u
                      + (unsigned int)y * 668265263u
                      + semilla * 2246822519u;
    hash = (hash ^ (hash >> 13)) * 1274126177u;
    hash ^= hash >> 16;
    return (hash & 0xFFFFFFu) / 16777216.0f;
}

// Un hilo compone un píxel con defectos deterministas de cinta VHS.
__global__ void glitch_vhs(const unsigned char *entrada, unsigned char *salida,
                           int ancho, int alto, float intensidad, int escala,
                           unsigned int semilla) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;

    float e = (float)escala / 512.0f;
    int hb = max(4, escala / 40);
    int b = y / hb;
    int dx_banda = 0;
    if (hash01(b, 0, semilla) < 0.22f * intensidad) {
        float desplazamiento = (hash01(b, 1, semilla) - 0.5f)
                             * 0.12f * ancho * intensidad;
        dx_banda = (int)roundf(desplazamiento);
    }
    float xs = x + dx_banda
             + sinf(y * 0.045f / e + hash01(0, 0, semilla) * 6.283f)
             * 2.5f * e * intensidad;

    int bl = max(8, escala / 24);
    int bx = x / bl, by = y / bl;
    bool bloque = hash01(bx, by, semilla + 7u) < 0.05f * intensidad;
    int ys = y;
    if (bloque) {
        xs += (int)((hash01(bx, by, semilla + 8u) - 0.5f) * 4.0f * bl);
        ys += (int)((hash01(bx, by, semilla + 9u) - 0.5f) * 2.0f * bl);
    }

    int divisor = max(1, hb / 2);
    int off = (int)roundf((3.0f + 4.0f * hash01(y / divisor, 2, semilla))
                          * e * intensidad);
    int sy = limitar(ys, 0, alto - 1);
    int xr = limitar((int)(xs + off), 0, ancho - 1);
    int xg = limitar((int)xs, 0, ancho - 1);
    int xb = limitar((int)(xs - off), 0, ancho - 1);
    const unsigned char *pr = entrada + 3 * (sy * ancho + xr);
    const unsigned char *pg = entrada + 3 * (sy * ancho + xg);
    const unsigned char *pb = entrada + 3 * (sy * ancho + xb);
    float r_centro = pr[0], g_centro = pg[1], b_centro = pb[2];
    float y_centro = 0.299f * r_centro + 0.587f * g_centro + 0.114f * b_centro;
    float suma_u = 0.0f, suma_v = 0.0f;
    for (int dx = -4; dx <= 4; dx++) {
        int rx = limitar((int)(xs + dx + off), 0, ancho - 1);
        int gx = limitar((int)(xs + dx), 0, ancho - 1);
        int bx_muestra = limitar((int)(xs + dx - off), 0, ancho - 1);
        const unsigned char *r_muestra = entrada + 3 * (sy * ancho + rx);
        const unsigned char *g_muestra = entrada + 3 * (sy * ancho + gx);
        const unsigned char *b_muestra = entrada + 3 * (sy * ancho + bx_muestra);
        float r = r_muestra[0], g = g_muestra[1], b_val = b_muestra[2];
        float lum = 0.299f * r + 0.587f * g + 0.114f * b_val;
        suma_u += b_val - lum;
        suma_v += r - lum;
    }
    float u = suma_u / 9.0f, v = suma_v / 9.0f;
    float res[3];
    res[0] = y_centro + v;
    res[2] = y_centro + u;
    res[1] = (y_centro - 0.299f * res[0] - 0.114f * res[2]) / 0.587f;

    if (hash01(y / 2, 3, semilla) < 0.015f * intensidad) {
        float blanco = 255.0f * hash01(x, y, semilla + 4u);
        for (int c = 0; c < 3; c++) res[c] = 0.5f * res[c] + 0.5f * blanco;
    }
    int periodo = max(2, escala / 256);
    if (y % periodo == 0)
        for (int c = 0; c < 3; c++) res[c] *= 0.72f;
    if (bloque)
        for (int c = 0; c < 3; c++) res[c] = ((int)(res[c] / 64.0f)) * 64.0f + 32.0f;

    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = a_byte(res[0]); q[1] = a_byte(res[1]); q[2] = a_byte(res[2]);
}

// Un hilo compone un píxel a partir de las iteraciones de bilateral compartido.
__global__ void acuarela_compone(const unsigned char *suave, unsigned char *salida,
                                 int ancho, int alto, unsigned int semilla) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    float gx, gy;
    gradiente_sobel(suave, x, y, ancho, alto, &gx, &gy);
    float e = sqrtf(gx * gx + gy * gy) / 255.0f;
    float fx = (float)x / 7.0f, fy = (float)y / 7.0f;
    int cx = (int)floorf(fx), cy = (int)floorf(fy);
    float tx = fx - cx, ty = fy - cy;
    tx = tx * tx * (3.0f - 2.0f * tx);
    ty = ty * ty * (3.0f - 2.0f * ty);
    float n00 = hash01(cx, cy, semilla), n10 = hash01(cx + 1, cy, semilla);
    float n01 = hash01(cx, cy + 1, semilla), n11 = hash01(cx + 1, cy + 1, semilla);
    float ruido = (n00 * (1.0f - tx) + n10 * tx) * (1.0f - ty)
                + (n01 * (1.0f - tx) + n11 * tx) * ty;
    float factor_borde = 1.0f - 0.5f * fminf(1.0f, 2.0f * e);
    float papel = 1.0f + 0.16f * (ruido - 0.5f);
    unsigned char *q = salida + 3 * (y * ancho + x);
    const unsigned char *p = suave + 3 * (y * ancho + x);
    for (int c = 0; c < 3; c++) {
        float v = p[c] / 255.0f;
        v *= factor_borde;
        v = 1.0f - (1.0f - v) * 0.85f;
        v *= papel;
        q[c] = a_byte(v * 255.0f);
    }
}

// Un hilo compone el tono cálido, confeti, bokeh y birretes del píxel.
__global__ void graduacion_ups(const unsigned char *entrada, unsigned char *salida,
                               int ancho, int alto, float densidad, int escala,
                               unsigned int semilla) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    const float azul[3] = {0.0f, 32.0f, 91.0f};
    const float dorado[3] = {242.0f, 169.0f, 0.0f};
    const unsigned char *p = entrada + 3 * (y * ancho + x);
    float t = luminancia(entrada, x, y, ancho) / 255.0f;
    float res[3];
    for (int c = 0; c < 3; c++)
        res[c] = 0.8f * p[c] + 0.2f * (azul[c] * (1.0f - t) + dorado[c] * t);

    const float pi = 3.14159265358979323846f;
    for (int capa = 0; capa < 3; capa++) {
        float tam = fmaxf(3.0f, (float)escala / (capa == 0 ? 40.0f : (capa == 1 ? 16.0f : 7.0f)));
        float suav = capa == 0 ? 1.0f : (capa == 1 ? 2.0f : tam * 0.35f);
        float prob = fminf(0.9f, (capa == 0 ? 0.40f : (capa == 1 ? 0.30f : 0.14f)) * densidad);
        float celda = tam * 3.0f;
        int cx = (int)floorf((float)x / celda), cy = (int)floorf((float)y / celda);
        unsigned int s = semilla + 101u * (unsigned int)capa;
        for (int oy = -1; oy <= 1; oy++) {
            for (int ox = -1; ox <= 1; ox++) {
                int i = cx + ox, j = cy + oy;
                if (hash01(i, j, s) >= prob) continue;
                float centro_x = (i + 0.2f + 0.6f * hash01(i, j, s + 1u)) * celda;
                float centro_y = (j + 0.2f + 0.6f * hash01(i, j, s + 2u)) * celda;
                float k = hash01(i, j, s + 4u);
                bool birrete = capa < 2 && k >= 0.80f;
                // Los birretes casi no giran (±25°) para que se reconozcan; el resto gira libre.
                float h_ang = hash01(i, j, s + 3u);
                float angulo = birrete ? (h_ang - 0.5f) * 0.8727f : h_ang * pi;
                float dx = x - centro_x, dy = y - centro_y;
                float u = dx * cosf(angulo) + dy * sinf(angulo);
                float v = -dx * sinf(angulo) + dy * cosf(angulo);
                float sdf;
                float color[3];
                bool borla = false;
                if (capa == 2) {
                    sdf = sqrtf(u * u + v * v) - tam * 0.45f;
                } else if (k < 0.45f) {
                    float qx = fabsf(u) - tam * 0.5f, qy = fabsf(v) - tam * 0.2f;
                    sdf = sqrtf(fmaxf(qx, 0.0f) * fmaxf(qx, 0.0f)
                              + fmaxf(qy, 0.0f) * fmaxf(qy, 0.0f))
                         + fminf(fmaxf(qx, qy), 0.0f);
                } else if (k < 0.80f) {
                    sdf = sqrtf(u * u + v * v) - tam * 0.32f;
                } else {
                    // Birrete visto de frente: tapa en perspectiva (rombo aplanado) + copa debajo.
                    float tb = tam * 1.8f;
                    float tapa = (fabsf(u) + 2.0f * fabsf(v) - tb * 0.6f) * 0.4472136f;
                    float qx = fabsf(u) - tb * 0.28f;
                    float qy = fabsf(v - tb * 0.22f) - tb * 0.14f;
                    float base = sqrtf(fmaxf(qx, 0.0f) * fmaxf(qx, 0.0f)
                                     + fmaxf(qy, 0.0f) * fmaxf(qy, 0.0f))
                                  + fminf(fmaxf(qx, qy), 0.0f);
                    sdf = fminf(tapa, base);
                    float bu = u - tb * 0.5f, bv = v - tb * 0.45f;
                    borla = (fabsf(bu) <= tb * 0.04f && v >= 0.0f && v <= tb * 0.45f)
                          || (bu * bu + bv * bv <= tb * tb * 0.0049f);
                }
                float a = fminf(1.0f, fmaxf(0.0f, 0.5f - sdf / suav));
                if (capa == 2) a *= 0.45f;
                if (birrete) {
                    color[0] = azul[0] + 30.0f;
                    color[1] = azul[1] + 30.0f;
                    color[2] = azul[2] + 30.0f;
                } else {
                    float c = hash01(i, j, s + 5u);
                    if (c < 0.55f) {
                        color[0] = dorado[0] * 1.05f;
                        color[1] = dorado[1] * 1.05f;
                        color[2] = dorado[2] * 1.05f;
                    } else if (c < 0.80f) {
                        color[0] = azul[0] + 40.0f;
                        color[1] = azul[1] + 40.0f;
                        color[2] = azul[2] + 40.0f;
                    } else {
                        color[0] = 255.0f; color[1] = 255.0f; color[2] = 255.0f;
                    }
                    float brillo = 0.85f + 0.3f * hash01(i, j, s + 6u);
                    for (int ccanal = 0; ccanal < 3; ccanal++) color[ccanal] *= brillo;
                }
                if (borla) {
                    color[0] = dorado[0]; color[1] = dorado[1]; color[2] = dorado[2];
                    a = fmaxf(a, 1.0f);
                }
                for (int c = 0; c < 3; c++) res[c] = res[c] * (1.0f - a) + color[c] * a;
            }
        }
    }
    unsigned char *q = salida + 3 * (y * ancho + x);
    q[0] = a_byte(res[0]); q[1] = a_byte(res[1]); q[2] = a_byte(res[2]);
}

// Cada hilo transforma el gradiente de su píxel a un color HSV según su dirección.
__global__ void neon_bordes(const unsigned char *entrada, float *col, int ancho, int alto,
                            float ganancia) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    float gx, gy;
    gradiente_sobel(entrada, x, y, ancho, alto, &gx, &gy);
    float mag = fminf(1.0f, sqrtf(gx * gx + gy * gy) / 255.0f * ganancia);
    float h = (atan2f(gy, gx) + 3.14159265358979323846f) / 6.28318530717958647692f;
    float z = h * 6.0f, f = z - floorf(z);
    float p = 0.0f, q = mag * (1.0f - f), t = mag * f;
    float r, g, b;
    int sector = ((int)floorf(z)) % 6;
    if (sector == 0) { r = mag; g = t; b = p; }
    else if (sector == 1) { r = q; g = mag; b = p; }
    else if (sector == 2) { r = p; g = mag; b = t; }
    else if (sector == 3) { r = p; g = q; b = mag; }
    else if (sector == 4) { r = t; g = p; b = mag; }
    else { r = mag; g = p; b = q; }
    float *o = col + 3 * (y * ancho + x);
    o[0] = r * 255.0f; o[1] = g * 255.0f; o[2] = b * 255.0f;
}

// Cada hilo suma color original y halo difuso en su píxel de salida.
__global__ void neon_compone(const float *col, const float *glow, unsigned char *salida,
                             int ancho, int alto) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= ancho || y >= alto) return;
    const float *c = col + 3 * (y * ancho + x);
    const float *g = glow + 3 * (y * ancho + x);
    unsigned char *q = salida + 3 * (y * ancho + x);
    for (int i = 0; i < 3; i++) q[i] = a_byte(c[i] + 1.8f * g[i]);
}
